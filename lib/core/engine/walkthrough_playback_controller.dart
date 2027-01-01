import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'bead_motion_plan.dart';
import 'soroban_board.dart';

enum WalkthroughPlaybackStatus { idle, playing, paused, completed }

enum WalkthroughPlaybackSpeed { fast, normal, slow }

/// Ordered playback speed multipliers (`+` = faster, `−` = slower).
const List<double> kWalkthroughSpeedSteps = [0.5, 0.75, 1.0, 1.25, 1.5];

/// Snaps any arbitrary multiplier to the nearest supported step in
/// [kWalkthroughSpeedSteps].
double snapWalkthroughSpeed(double raw) {
  var best = 1.0;
  var bestDist = double.infinity;
  for (final step in kWalkthroughSpeedSteps) {
    final dist = (raw - step).abs();
    if (dist < bestDist) {
      bestDist = dist;
      best = step;
    }
  }
  return best;
}

/// Formats a speed multiplier concisely in LTR style (e.g. `1.0x`, `0.75x`).
String formatWalkthroughSpeed(double multiplier) {
  final snapped = snapWalkthroughSpeed(multiplier);
  if (snapped == 0.75 || snapped == 1.25) return '${snapped.toStringAsFixed(2)}x';
  return '${snapped.toStringAsFixed(1)}x';
}

/// Single unified playback timeline controller driving sequential bead motion,
/// geometry-bound arrows, active column highlights, and word-by-word Arabic
/// text reveal from ONE [AnimationController].
///
/// Safety guarantees:
/// - Zero nested `Timer` races — monotonic [_generation] guard drops any stale
///   completion callback after rapid Next/Prev/Replay/Jump/Pause/Speed taps.
/// - Exposes [stepProgress] and [motionSnapshot] as [ValueListenable]s so
///   frame ticks repaint ONLY `CustomPainter` layers without full widget rebuilds.
class WalkthroughPlaybackController extends ChangeNotifier {
  WalkthroughPlaybackController({
    required TickerProvider vsync,
    required List<SorobanStep> steps,
    WalkthroughPlaybackSpeed? initialSpeed,
    double initialSpeedMultiplier = 1.0,
    int initialStepIndex = 0,
    double? initialStepProgress,
    this.onSubActionStarted,
  })  : assert(steps.isNotEmpty),
        _steps = List<SorobanStep>.unmodifiable(steps),
        _speedMultiplier = snapWalkthroughSpeed(
          initialSpeed != null
              ? _multiplierForLegacySpeed(initialSpeed)
              : initialSpeedMultiplier,
        ) {
    _anim = AnimationController(vsync: vsync, duration: const Duration(milliseconds: 4570));
    _anim.addListener(_onAnimTick);

    _currentIndex = initialStepIndex.clamp(0, _steps.length - 1);
    _rebuildPlanForCurrentIndex();

    if (initialStepProgress != null) {
      _started = true;
      _status = WalkthroughPlaybackStatus.paused;
      seekToProgress(initialStepProgress);
    } else {
      _setProgress(1.0, emitAudio: false);
    }
  }

  static double _multiplierForLegacySpeed(WalkthroughPlaybackSpeed speed) =>
      switch (speed) {
        WalkthroughPlaybackSpeed.fast => 1.5,
        WalkthroughPlaybackSpeed.normal => 1.0,
        WalkthroughPlaybackSpeed.slow => 0.75,
      };

  /// Base duration at `1.0x`: **30% slower speed** than the Phase 4 baseline
  /// (`3200ms / 0.70 ≈ 4570ms` and `360ms / 0.70 ≈ 515ms`).
  static const int baseStepMsAt1x = 4570;
  static const int extraBeadMsAt1x = 515;

  final List<SorobanStep> _steps;
  final void Function(BeadSubAction action)? onSubActionStarted;
  late final AnimationController _anim;

  WalkthroughPlaybackStatus _status = WalkthroughPlaybackStatus.idle;
  double _speedMultiplier;
  int _currentIndex = 0;
  bool _started = false;
  bool _disposed = false;
  int _generation = 0;
  int _lastTriggeredActionIdx = -1;

  late BeadMotionPlan _currentPlan;
  final ValueNotifier<double> _stepProgress = ValueNotifier<double>(1.0);
  final ValueNotifier<bool> _stepTextRevealedEarly = ValueNotifier<bool>(false);
  final ValueNotifier<BeadMotionSnapshot?> _motionSnapshot =
      ValueNotifier<BeadMotionSnapshot?>(null);

  List<SorobanStep> get steps => _steps;
  int get currentIndex => _currentIndex;
  SorobanStep get currentStep => _steps[_currentIndex];
  WalkthroughPlaybackStatus get status => _status;
  double get speedMultiplier => _speedMultiplier;
  String get speedLabel => formatWalkthroughSpeed(_speedMultiplier);
  bool get canSlowDown => _speedMultiplier > kWalkthroughSpeedSteps.first + 0.001;
  bool get canSpeedUp => _speedMultiplier < kWalkthroughSpeedSteps.last - 0.001;
  WalkthroughPlaybackSpeed get speed => _speedMultiplier >= 1.25
      ? WalkthroughPlaybackSpeed.fast
      : (_speedMultiplier <= 0.75
          ? WalkthroughPlaybackSpeed.slow
          : WalkthroughPlaybackSpeed.normal);
  bool get started => _started;
  bool get isPlaying => _status == WalkthroughPlaybackStatus.playing;
  bool get isUltraSlow => _speedMultiplier <= 0.75;
  BeadMotionPlan get currentPlan => _currentPlan;
  ValueListenable<double> get stepProgress => _stepProgress;
  ValueListenable<bool> get stepTextRevealedEarly => _stepTextRevealedEarly;
  ValueListenable<BeadMotionSnapshot?> get motionSnapshot => _motionSnapshot;

  /// Reveals the full narration text of the current step immediately on tap
  /// without stopping, pausing, or disrupting bead/arrow animations.
  void revealStepTextImmediately() {
    if (_disposed) return;
    _stepTextRevealedEarly.value = true;
  }

  Duration _durationForPlan(BeadMotionPlan plan, double multiplier) {
    final safeMult = snapWalkthroughSpeed(multiplier);
    final extraMoves = math.max(0, plan.moveCount - 2);
    final rawMs = (baseStepMsAt1x + extraMoves * extraBeadMsAt1x) / safeMult;
    return Duration(milliseconds: rawMs.round().clamp(1800, 18000));
  }

  Duration get currentStepDuration =>
      _durationForPlan(_currentPlan, _speedMultiplier);

  void _rebuildPlanForCurrentIndex() {
    final toStep = _steps[_currentIndex];
    final fromBoard = _currentIndex > 0
        ? _steps[_currentIndex - 1].resultBoard
        : toStep.resultBoard;
    _currentPlan = BeadMotionPlan.fromTransition(
      fromBoard: fromBoard,
      toBoard: toStep.resultBoard,
      step: toStep,
    );
    _lastTriggeredActionIdx = -1;
    _stepTextRevealedEarly.value = false;
    _anim.duration = _durationForPlan(_currentPlan, _speedMultiplier);
  }

  void _onAnimTick() {
    if (_disposed) return;
    _setProgress(_anim.value, emitAudio: _status == WalkthroughPlaybackStatus.playing);
  }

  void _setProgress(double value, {required bool emitAudio}) {
    final clamped = value.clamp(0.0, 1.0);
    _stepProgress.value = clamped;
    final snap = _currentPlan.sample(clamped);
    _motionSnapshot.value = snap;

    if (emitAudio && onSubActionStarted != null) {
      final activeIdx = snap.activeActionIndex;
      if (activeIdx != null &&
          activeIdx > _lastTriggeredActionIdx &&
          clamped >= snap.actions[activeIdx].startFraction) {
        _lastTriggeredActionIdx = activeIdx;
        onSubActionStarted!(snap.actions[activeIdx]);
      }
    }
  }

  void _cancelActiveRun() {
    _generation++;
    if (_anim.isAnimating) {
      _anim.stop();
    }
  }

  void _runCurrentStep({
    required double fromValue,
    required bool autoAdvance,
  }) {
    final gen = ++_generation;
    _anim.duration = _durationForPlan(_currentPlan, _speedMultiplier);
    _anim.value = fromValue.clamp(0.0, 1.0);
    _setProgress(_anim.value, emitAudio: false);
    _status = WalkthroughPlaybackStatus.playing;
    _safeNotify();

    _anim.forward(from: _anim.value).whenComplete(() {
      if (_disposed || gen != _generation) return;
      _setProgress(1.0, emitAudio: false);
      if (autoAdvance && _currentIndex < _steps.length - 1) {
        _currentIndex++;
        _rebuildPlanForCurrentIndex();
        _runCurrentStep(fromValue: 0.0, autoAdvance: true);
      } else {
        _status = _currentIndex >= _steps.length - 1
            ? WalkthroughPlaybackStatus.completed
            : WalkthroughPlaybackStatus.paused;
        _safeNotify();
      }
    });
  }

  /// Starts playback from Step 0 (moving into Step 1 if Step 0 has no bead
  /// transitions), or cleanly pauses / resumes mid-step.
  void startOrTogglePlay() {
    if (_disposed) return;
    if (!_started) {
      _started = true;
      if (_currentIndex == 0 && !_currentPlan.hasMoves && _steps.length > 1) {
        _currentIndex = 1;
        _rebuildPlanForCurrentIndex();
      }
      _runCurrentStep(fromValue: 0.0, autoAdvance: true);
      return;
    }

    if (_status == WalkthroughPlaybackStatus.playing) {
      pause();
      return;
    }

    if (_status == WalkthroughPlaybackStatus.completed ||
        (_anim.value >= 0.999 && _currentIndex >= _steps.length - 1)) {
      _currentIndex = _steps.length > 1 ? 1 : 0;
      _rebuildPlanForCurrentIndex();
      _runCurrentStep(fromValue: 0.0, autoAdvance: true);
      return;
    }

    if (_anim.value >= 0.999 && _currentIndex < _steps.length - 1) {
      _currentIndex++;
      _rebuildPlanForCurrentIndex();
      _runCurrentStep(fromValue: 0.0, autoAdvance: true);
      return;
    }

    resume();
  }

  void pause() {
    if (_disposed || _status != WalkthroughPlaybackStatus.playing) return;
    _cancelActiveRun();
    _status = WalkthroughPlaybackStatus.paused;
    _safeNotify();
  }

  void resume() {
    if (_disposed || !_started) return;
    if (_status == WalkthroughPlaybackStatus.playing) return;
    if (_anim.value >= 0.999) {
      if (_currentIndex < _steps.length - 1) {
        _currentIndex++;
        _rebuildPlanForCurrentIndex();
        _runCurrentStep(fromValue: 0.0, autoAdvance: true);
      } else {
        _status = WalkthroughPlaybackStatus.completed;
        _safeNotify();
      }
      return;
    }
    _runCurrentStep(fromValue: _anim.value, autoAdvance: true);
  }

  /// Safely replays the current step's sequential bead animation from `t = 0`.
  void replayCurrentStep() {
    if (_disposed) return;
    _cancelActiveRun();
    _started = true;
    if (_currentIndex == 0 && !_currentPlan.hasMoves && _steps.length > 1) {
      _currentIndex = 1;
    }
    _rebuildPlanForCurrentIndex();
    _runCurrentStep(fromValue: 0.0, autoAdvance: false);
  }

  /// Cancels any active run safely and jumps to the next step, animating ONLY
  /// that step's beads sequentially (`0.0 -> 1.0`).
  void nextStep() {
    if (_disposed || _currentIndex >= _steps.length - 1) return;
    _cancelActiveRun();
    _started = true;
    _currentIndex++;
    _rebuildPlanForCurrentIndex();
    _runCurrentStep(fromValue: 0.0, autoAdvance: false);
  }

  /// Cancels any active run safely and jumps to the previous step, animating
  /// its transition cleanly without hanging or stale callbacks.
  void previousStep() {
    if (_disposed || _currentIndex <= 0) return;
    _cancelActiveRun();
    _started = true;
    _currentIndex--;
    _rebuildPlanForCurrentIndex();
    _runCurrentStep(fromValue: 0.0, autoAdvance: false);
  }

  /// Cancels any active run safely and jumps deterministically to [targetIndex]
  /// (e.g. when tapping a row in the vertical problem column).
  void jumpToStep(int targetIndex, {bool autoPlay = false}) {
    if (_disposed) return;
    final clamped = targetIndex.clamp(0, _steps.length - 1);
    _cancelActiveRun();
    _started = true;
    _currentIndex = clamped;
    _rebuildPlanForCurrentIndex();
    _runCurrentStep(fromValue: 0.0, autoAdvance: autoPlay);
  }

  /// Changes playback speed multiplier in-place without losing current
  /// mid-step progress. Higher multiplier = faster; lower multiplier = slower.
  void setSpeedMultiplier(double nextMultiplier) {
    final snapped = snapWalkthroughSpeed(nextMultiplier);
    if (_disposed || (_speedMultiplier - snapped).abs() < 0.001) return;
    _speedMultiplier = snapped;
    final wasPlaying = _status == WalkthroughPlaybackStatus.playing;
    final savedProgress = _anim.value;
    _anim.duration = _durationForPlan(_currentPlan, _speedMultiplier);
    if (wasPlaying) {
      _cancelActiveRun();
      _runCurrentStep(fromValue: savedProgress, autoAdvance: true);
    } else {
      _safeNotify();
    }
  }

  /// Steps one notch slower toward `0.5x`.
  void stepSlower() {
    final idx = kWalkthroughSpeedSteps.indexOf(snapWalkthroughSpeed(_speedMultiplier));
    if (idx > 0) {
      setSpeedMultiplier(kWalkthroughSpeedSteps[idx - 1]);
    }
  }

  /// Steps one notch faster toward `1.5x`.
  void stepFaster() {
    final idx = kWalkthroughSpeedSteps.indexOf(snapWalkthroughSpeed(_speedMultiplier));
    if (idx >= 0 && idx < kWalkthroughSpeedSteps.length - 1) {
      setSpeedMultiplier(kWalkthroughSpeedSteps[idx + 1]);
    }
  }

  /// Changes playback speed using legacy enum (maps cleanly to multipliers).
  void setSpeed(WalkthroughPlaybackSpeed nextSpeed) =>
      setSpeedMultiplier(_multiplierForLegacySpeed(nextSpeed));

  void toggleSlowSpeed() {
    setSpeedMultiplier(_speedMultiplier <= 0.75 ? 1.0 : 0.75);
  }

  /// Freezes timeline deterministically at normalized progress [t] (`0..1`).
  void seekToProgress(double t) {
    if (_disposed) return;
    _cancelActiveRun();
    final clamped = t.clamp(0.0, 1.0);
    if (clamped < 0.99) {
      _stepTextRevealedEarly.value = false;
    }
    _anim.value = clamped;
    _setProgress(clamped, emitAudio: false);
    if (_status == WalkthroughPlaybackStatus.playing) {
      _status = WalkthroughPlaybackStatus.paused;
    }
    _safeNotify();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _anim.removeListener(_onAnimTick);
    _anim.dispose();
    _stepProgress.dispose();
    _stepTextRevealedEarly.dispose();
    _motionSnapshot.dispose();
    super.dispose();
  }
}
