import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/engine/soroban_problem_generator.dart';
import '../../core/engine/soroban_rule_engine.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/numeric_bottom_keyboard.dart';
import '../../shared/widgets/orientation_guard.dart';
import '../../shared/widgets/quick_clear_button.dart';
import '../../shared/widgets/soroban_walkthrough_view.dart';
import '../board/soroban_widget.dart';
import '../rewards/gift_box_dialog.dart';

enum _FlashPhase {
  countdown,
  flashing,
  revealPrompt,
  revealAnswer,
  input,
  correctFlash,
  result,
  walkthrough,
}

class _FlashFrameState {
  const _FlashFrameState({
    required this.termIndex,
    required this.visible,
    required this.phase,
  });

  final int termIndex;
  final bool visible;
  final double phase;
}

class _HoldProgressRingPainter extends CustomPainter {
  const _HoldProgressRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  final double progress;
  final Color color;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = math.min(size.width, size.height) * 0.34;
    final radius = baseRadius + progress * (math.min(size.width, size.height) * 0.14);

    if (progress > 0.0) {
      final glowPaint = Paint()
        ..color = color.withValues(alpha: 0.10 + progress * 0.14)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(center, radius, glowPaint);
    }

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0;
    canvas.drawCircle(center, radius, trackPaint);

    if (progress > 0.0) {
      final sweepPaint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 6.5
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        -math.pi / 2,
        2 * math.pi * progress.clamp(0.0, 1.0),
        false,
        sweepPaint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _HoldProgressRingPainter old) =>
      old.progress != progress || old.color != color;
}

/// High-contrast Flash Anzan stage supporting both dedicated modes:
/// - **Training Mode**: flash -> `?` prompt -> tap to reveal answer -> press & hold
///   2.0s with growing circular progress ring to advance to next problem.
/// - **Challenge Mode**: flash -> bottom-docked keyboard or Soroban -> instant
///   auto-advance on correct answer; wrong answer displays answer breakdown +
///   step-by-step Soroban walkthrough + immediate Skip button.
class FlashPlayScreen extends StatefulWidget {
  const FlashPlayScreen({
    super.key,
    required this.initialConfig,
    this.initialProblem,
    this.previewResultMode = false,
  });

  final FlashSessionConfig initialConfig;
  final SorobanProblem? initialProblem;
  final bool previewResultMode;

  @override
  State<FlashPlayScreen> createState() => _FlashPlayScreenState();
}

/// Canonicalizes a decimal or integer string so `"12.5"`, `"012.50"`, and
/// `"12."` compare reliably against formatted answers.
String canonicalDecimalString(String raw) {
  var s = raw.trim().replaceAll(',', '').replaceAll('٫', '.');
  if (s.isEmpty) return '0';
  final negative = s.startsWith('-') || s.startsWith('−');
  if (negative) s = s.substring(1);
  final dotIdx = s.indexOf('.');
  var intPart = dotIdx == -1 ? s : s.substring(0, dotIdx);
  var fracPart = dotIdx == -1 ? '' : s.substring(dotIdx + 1);
  intPart = intPart.replaceFirst(RegExp(r'^0+'), '');
  if (intPart.isEmpty) intPart = '0';
  fracPart = fracPart.replaceFirst(RegExp(r'0+$'), '');
  final sign = (negative && (intPart != '0' || fracPart.isNotEmpty)) ? '−' : '';
  return fracPart.isEmpty ? '$sign$intPart' : '$sign$intPart.$fracPart';
}

String _formatScaledBigInt(BigInt value, int decimalPlaces) {
  if (decimalPlaces <= 0) return SorobanBoard.formatBigInt(value);
  final raw = value.abs().toString().padLeft(decimalPlaces + 1, '0');
  final split = raw.length - decimalPlaces;
  final intPart = raw.substring(0, split);
  final fracPart = raw.substring(split);
  final sign = value.isNegative ? '−' : '';
  return '$sign$intPart.$fracPart';
}

class _FlashPlayScreenState extends State<FlashPlayScreen>
    with TickerProviderStateMixin {
  final _ruleEngine = SorobanRuleEngine();
  final _generator = SorobanProblemGenerator();
  final ValueNotifier<_FlashFrameState> _frameNotifier =
      ValueNotifier<_FlashFrameState>(
    const _FlashFrameState(termIndex: -1, visible: false, phase: 0.0),
  );
  Ticker? _ticker;
  late final AnimationController _holdController;
  Timer? _advanceTimer;
  int _phaseStartMs = 0;
  bool _pendingPhaseReset = false;

  late FlashSessionConfig _config;
  late SorobanProblem _problem;
  late SorobanBoard _board;

  _FlashPhase _phase = _FlashPhase.countdown;
  int _countdownVal = 3;
  int _lastCountdownShown = -1;
  int _flashIndex = -1;
  int _activeSpeedMs = 1000;
  bool _isReplay = false;

  String _keypadBuffer = '';
  String _lastSubmittedDisplay = '';
  int _questionsPlayed = 0;
  int _correctTotal = 0;
  int _streak = 0;
  bool _showReview = false;
  bool _initialized = false;

  bool get _isTraining => _config.playMode == FlashPlayMode.training;

  @override
  void initState() {
    super.initState();
    _config = widget.initialConfig;
    _activeSpeedMs = _config.speedMs;
    _ticker = createTicker(_onTick);
    _holdController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed &&
            mounted &&
            _phase == _FlashPhase.revealAnswer) {
          AppScope.of(context).feedback.playSuccess();
          _questionsPlayed++;
          _handleNextOrFinish();
        }
      });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      if (widget.initialProblem != null) {
        _problem = widget.initialProblem!;
        _board = SorobanBoard.empty(rodCount: _problem.requiredRods);
        _activeSpeedMs = _config.speedMs;
        if (widget.previewResultMode) {
          _lastSubmittedDisplay = '0';
          _questionsPlayed = 1;
          _phase = _FlashPhase.result;
          return;
        }
      }
      _startNewProblem(isReplay: false);
    }
  }

  @override
  void dispose() {
    _advanceTimer?.cancel();
    _holdController.dispose();
    _ticker?.stop();
    _ticker?.dispose();
    _frameNotifier.dispose();
    super.dispose();
  }

  void _startNewProblem({required bool isReplay, int? speedOverrideMs}) {
    _advanceTimer?.cancel();
    _holdController.reset();
    _ticker?.stop();
    if (!isReplay && widget.initialProblem != null && _questionsPlayed == 0 && _phase == _FlashPhase.countdown) {
      _problem = widget.initialProblem!;
      _activeSpeedMs = _config.speedMs;
    } else if (!isReplay) {
      if (_config.operation == SorobanOperation.multiplication1Digit) {
        _problem = _generator.generateCustomMultiplication(
          firstDigits: _config.multDivConfig.multFirstDigits,
          secondDigits: _config.multDivConfig.multSecondDigits,
          rodCount: kMaxSorobanRods,
        );
      } else if (_config.operation == SorobanOperation.division) {
        _problem = _generator.generateCustomDivision(
          dividendDigits: _config.multDivConfig.divDividendDigits,
          divisorDigits: _config.multDivConfig.divDivisorDigits,
          allowDecimals: _config.multDivConfig.divAllowDecimals,
          rodCount: kMaxSorobanRods,
        );
      } else {
        final rc = _config.ruleConfig;
        _problem = _ruleEngine.generateRuleProblem(
          rc,
          maxRods: kMaxSorobanRods,
          requireTargetRuleHit: rc.ruleMode != SorobanRuleMode.allRules &&
              rc.ruleMode != SorobanRuleMode.directOnly,
        );
      }
      _activeSpeedMs = _config.speedMs;
    } else {
      _activeSpeedMs = (speedOverrideMs ?? _activeSpeedMs).clamp(150, 3500);
    }
    _isReplay = isReplay;
    _board = SorobanBoard.empty(rodCount: _problem.requiredRods);
    _keypadBuffer = '';
    _showReview = false;
    _flashIndex = -1;
    _frameNotifier.value =
        const _FlashFrameState(termIndex: -1, visible: false, phase: 0.0);
    _countdownVal = 3;
    _lastCountdownShown = -1;
    _phaseStartMs = 0;
    _pendingPhaseReset = true;
    _phase = _FlashPhase.countdown;

    setState(() {});
    _ticker?.start();
  }

  void _onTick(Duration elapsed) {
    if (!mounted) return;
    final nowMs = elapsed.inMilliseconds;
    if (_pendingPhaseReset) {
      _phaseStartMs = nowMs;
      _pendingPhaseReset = false;
    }
    final elapsedMs = nowMs - _phaseStartMs;

    if (_phase == _FlashPhase.countdown) {
      const stepMs = 550;
      final idx = elapsedMs ~/ stepMs;
      if (idx >= 3) {
        _phaseStartMs = nowMs;
        if (_config.cueSoundsEnabled) {
          AppScope.of(context).feedback.playFlashGo();
        }
        _frameNotifier.value =
            const _FlashFrameState(termIndex: 0, visible: true, phase: 0.0);
        setState(() {
          _phase = _FlashPhase.flashing;
          _flashIndex = 0;
        });
        _emitFlashFeedback();
        return;
      }
      final nextVal = 3 - idx;
      if (nextVal != _lastCountdownShown) {
        _lastCountdownShown = nextVal;
        setState(() => _countdownVal = nextVal);
      }
      return;
    }

    if (_phase == _FlashPhase.flashing) {
      final totalTerms = _problem.verticalTerms.length;
      final intervalMs = _activeSpeedMs;
      final termIdx = elapsedMs ~/ intervalMs;
      if (termIdx >= totalTerms) {
        _ticker?.stop();
        _frameNotifier.value =
            const _FlashFrameState(termIndex: -1, visible: false, phase: 0.0);
        if (_config.cueSoundsEnabled) {
          AppScope.of(context).feedback.playFlashComplete();
        }
        setState(() {
          _phase =
              _isTraining ? _FlashPhase.revealPrompt : _FlashPhase.input;
        });
        return;
      }

      final withinMs = elapsedMs % intervalMs;
      final gapMs = (intervalMs * 0.16).round().clamp(45, 180);
      final visibleMs = (intervalMs - gapMs).clamp(1, intervalMs);
      final nextBlank = withinMs >= visibleMs;
      final phase = nextBlank ? 1.0 : (withinMs / visibleMs).clamp(0.0, 1.0);

      _frameNotifier.value = _FlashFrameState(
        termIndex: termIdx,
        visible: !nextBlank,
        phase: phase,
      );

      if (termIdx != _flashIndex) {
        _flashIndex = termIdx;
        _emitFlashFeedback();
      }
    }
  }

  void _emitFlashFeedback() {
    final controller = AppScope.of(context);
    if (_config.soundProfile != FlashSoundProfile.silent) {
      controller.feedback.playFlashProfile(_config.soundProfile.name);
    }
  }

  void _submitResult({
    required bool isCorrect,
    required String submittedDisplay,
  }) {
    final controller = AppScope.of(context);
    _lastSubmittedDisplay = submittedDisplay;

    if (!_isReplay) {
      _questionsPlayed++;
      if (isCorrect) {
        _correctTotal++;
        _streak++;
        controller.feedback.playSuccess();
        final fixedDone = !_config.endlessSession &&
            _questionsPlayed >= _config.ruleConfig.questionCount;
        controller.recordFlashSolved(
          currentStreak: _streak,
          speedMs: _activeSpeedMs,
          ruleMode: _config.ruleConfig.ruleMode,
          sessionCompleted: fixedDone,
        );
      } else {
        _streak = 0;
        controller.feedback.playError();
        if (!_config.endlessSession &&
            _questionsPlayed >= _config.ruleConfig.questionCount) {
          controller.recordFlashSessionCompleted();
        }
      }
    } else {
      isCorrect
          ? controller.feedback.playSuccess()
          : controller.feedback.playError();
    }

    if (isCorrect) {
      // Instant green confirmation then auto-advance immediately!
      setState(() => _phase = _FlashPhase.correctFlash);
      _advanceTimer?.cancel();
      _advanceTimer = Timer(const Duration(milliseconds: 420), () {
        if (!mounted) return;
        _handleNextOrFinish();
      });
    } else {
      setState(() => _phase = _FlashPhase.result);
    }
  }

  void _onKeypadKey(String key) {
    if (key == 'del') {
      if (_keypadBuffer.isNotEmpty) {
        setState(() {
          _keypadBuffer = _keypadBuffer.substring(0, _keypadBuffer.length - 1);
        });
      }
      return;
    }
    if (key == 'clear') {
      setState(() => _keypadBuffer = '');
      return;
    }
    if (key == '.') {
      if (_problem.decimalPlaces <= 0 || _keypadBuffer.contains('.')) return;
      setState(() {
        _keypadBuffer = _keypadBuffer.isEmpty ? '0.' : '$_keypadBuffer.';
      });
      return;
    }
    if (key == 'submit') {
      if (_keypadBuffer.isEmpty) return;
      final enteredNorm = canonicalDecimalString(_keypadBuffer);
      final targetNorm = canonicalDecimalString(_problem.formattedAnswer);
      _submitResult(
        isCorrect: enteredNorm == targetNorm,
        submittedDisplay: enteredNorm,
      );
      return;
    }
    if (_keypadBuffer.length >= 14) return;
    setState(() => _keypadBuffer += key);
  }

  void _handleNextOrFinish() {
    if (!_config.endlessSession &&
        _questionsPlayed >= _config.ruleConfig.questionCount) {
      _showSessionSummary();
      return;
    }
    _startNewProblem(isReplay: false);
  }

  Future<void> _showSessionSummary() async {
    final l10n = AppLocalizations.of(context)!;
    final controller = AppScope.of(context);
    if (!_isTraining) {
      final reward = await controller.evaluateFlashRoundReward(
        correctCount: _correctTotal,
        totalQuestions: _questionsPlayed,
      );
      if (!mounted) return;
      if (reward != null && reward.hasRewards) {
        await showStickerGiftDialog(context, reward);
        if (!mounted) return;
      }
    }
    final accuracy = _questionsPlayed == 0
        ? 0
        : ((_correctTotal / _questionsPlayed) * 100).round();
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(LucideIcons.trophy, color: Color(0xFFB8860B)),
            const SizedBox(width: 8),
            Text(l10n.flashSessionSummary),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!_isTraining) ...[
              Text('${l10n.score}: $_correctTotal / $_questionsPlayed'),
              const SizedBox(height: 4),
              Text('${l10n.accuracy}: $accuracy%'),
              const SizedBox(height: 4),
              Text(l10n.streakCount(_streak)),
            ] else
              Text('${l10n.flashTabTraining}: $_questionsPlayed'),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: Text(l10n.done),
          ),
        ],
      ),
    );
  }

  FlashPaletteTokens get _palette =>
      FlashPaletteTokens.forPreset(_config.colorPreset);

  Color _numberColor() => Color(_palette.numberArgb);

  @override
  Widget build(BuildContext context) {
    final needsLandscape = (!_isTraining &&
            _config.inputMode == FlashInputMode.soroban) ||
        _phase == _FlashPhase.walkthrough;
    final content = _buildStage(context);
    if (needsLandscape) {
      return LandscapeGuard(child: content);
    }
    return content;
  }

  Widget _buildUnifiedTopBar({
    required BuildContext context,
    required AppLocalizations l10n,
    required Color hudFg,
    required Color surface,
    required bool isLandscape,
    required double availW,
    required double textScale,
  }) {
    final p = _palette;
    final accent = _numberColor();
    final isPaper = p.stageBgArgb == 0xFFF4F1EA;
    final barBg = isPaper
        ? Color.alphaBlend(Colors.black.withValues(alpha: 0.04), surface)
        : Color.alphaBlend(Colors.white.withValues(alpha: 0.06), Color(p.stageBgArgb));
    final borderColor = hudFg.withValues(alpha: isPaper ? 0.16 : 0.18);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final backIcon = isArabic ? LucideIcons.arrowRight : LucideIcons.arrowLeft;
    final singleRow = isLandscape && availW >= 580 && textScale <= 1.30;
    final compact = singleRow || isLandscape;
    final btnMin = compact ? const Size(34, 34) : const Size(44, 44);
    final slowerMs = (_activeSpeedMs * 1.4).round().clamp(150, 3500);

    final controller = AppScope.of(context);
    final theme = controller.activeTheme;

    final progressLabel = _config.endlessSession
        ? (_isTraining ? l10n.flashTabTraining : l10n.flashTabChallenge)
        : '${_questionsPlayed + (_phase == _FlashPhase.result || _phase == _FlashPhase.correctFlash || _phase == _FlashPhase.walkthrough ? 0 : 1)} / ${_config.ruleConfig.questionCount}';

    final actionWidgets = <Widget>[
      if (_phase == _FlashPhase.flashing)
        ValueListenableBuilder<_FlashFrameState>(
          valueListenable: _frameNotifier,
          builder: (context, frame, _) => Directionality(
            textDirection: TextDirection.ltr,
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 8 : 10,
                vertical: compact ? 3 : 4,
              ),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${(frame.termIndex + 1).clamp(1, _problem.verticalTerms.length)}/${_problem.verticalTerms.length}',
                key: const Key('flash_step_counter'),
                style: TextStyle(
                  color: hudFg,
                  fontSize: compact ? 12 : 12.8,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      if (_phase == _FlashPhase.revealPrompt ||
          _phase == _FlashPhase.revealAnswer)
        IconButton.filledTonal(
          key: const Key('flash_replay_top_button'),
          tooltip: l10n.replaySlower,
          style: IconButton.styleFrom(
            minimumSize: btnMin,
            padding: EdgeInsets.zero,
            foregroundColor: hudFg,
            backgroundColor: hudFg.withValues(alpha: 0.12),
            tapTargetSize:
                compact ? MaterialTapTargetSize.shrinkWrap : MaterialTapTargetSize.padded,
            visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
          ),
          onPressed: () => _startNewProblem(
            isReplay: true,
            speedOverrideMs: slowerMs,
          ),
          icon: Icon(LucideIcons.rotateCcw, size: compact ? 16 : 18),
        ),
      if (_phase == _FlashPhase.input &&
          _config.inputMode == FlashInputMode.soroban) ...[
        QuickClearButton(
          visible: _board.value > BigInt.zero,
          theme: theme,
          tooltip: l10n.clear,
          onPressed: () {
            controller.feedback.playSweep();
            setState(() => _board = _board.reset());
          },
        ),
        FilledButton.icon(
          key: const Key('flash_submit_button'),
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Color(p.buttonFgArgb),
            minimumSize: compact ? const Size(52, 34) : const Size(64, 44),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 14,
              vertical: compact ? 5 : 9,
            ),
            tapTargetSize:
                compact ? MaterialTapTargetSize.shrinkWrap : MaterialTapTargetSize.padded,
            visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
          ),
          onPressed: () => _submitResult(
            isCorrect: _board.value == _problem.answer,
            submittedDisplay: _formatScaledBigInt(
              _board.value,
              _problem.decimalPlaces,
            ),
          ),
          icon: const Icon(LucideIcons.check, size: 16),
          label: Text(
            l10n.checkAnswer,
            style: TextStyle(
              fontSize: compact ? 12.0 : 13.0,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
      if (_phase == _FlashPhase.result) ...[
        FilledButton.tonalIcon(
          key: const Key('flash_watch_walkthrough_button'),
          style: FilledButton.styleFrom(
            minimumSize: compact ? const Size(44, 34) : const Size(48, 44),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 9 : 12,
              vertical: compact ? 5 : 8,
            ),
            tapTargetSize:
                compact ? MaterialTapTargetSize.shrinkWrap : MaterialTapTargetSize.padded,
            visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
          ),
          onPressed: () => setState(() => _phase = _FlashPhase.walkthrough),
          icon: Icon(LucideIcons.playCircle, size: compact ? 15 : 17),
          label: Text(
            compact && isArabic ? 'الشرح' : l10n.watchWalkthrough,
            style: TextStyle(
              fontSize: compact ? 11.8 : 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        IconButton.filledTonal(
          key: const Key('flash_review_toggle'),
          tooltip: l10n.sequenceReview,
          style: IconButton.styleFrom(
            minimumSize: btnMin,
            padding: EdgeInsets.zero,
            foregroundColor: _showReview ? Color(p.buttonFgArgb) : hudFg,
            backgroundColor: _showReview
                ? accent
                : hudFg.withValues(alpha: 0.12),
            tapTargetSize:
                compact ? MaterialTapTargetSize.shrinkWrap : MaterialTapTargetSize.padded,
            visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
          ),
          onPressed: () => setState(() => _showReview = !_showReview),
          icon: Icon(
            _showReview ? LucideIcons.chevronUp : LucideIcons.list,
            size: compact ? 16 : 18,
          ),
        ),
        IconButton.filledTonal(
          tooltip: l10n.replaySlower,
          style: IconButton.styleFrom(
            minimumSize: btnMin,
            padding: EdgeInsets.zero,
            foregroundColor: hudFg,
            backgroundColor: hudFg.withValues(alpha: 0.12),
            tapTargetSize:
                compact ? MaterialTapTargetSize.shrinkWrap : MaterialTapTargetSize.padded,
            visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
          ),
          onPressed: () => _startNewProblem(
            isReplay: true,
            speedOverrideMs: slowerMs,
          ),
          icon: Icon(LucideIcons.rotateCcw, size: compact ? 15.5 : 18),
        ),
        FilledButton.icon(
          key: const Key('flash_next_button'),
          style: FilledButton.styleFrom(
            backgroundColor: accent,
            foregroundColor: Color(p.buttonFgArgb),
            minimumSize: compact ? const Size(48, 34) : const Size(52, 44),
            padding: EdgeInsets.symmetric(
              horizontal: compact ? 10 : 12,
              vertical: compact ? 5 : 8,
            ),
            tapTargetSize:
                compact ? MaterialTapTargetSize.shrinkWrap : MaterialTapTargetSize.padded,
            visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
          ),
          onPressed: _handleNextOrFinish,
          icon: Icon(
            isArabic ? LucideIcons.arrowLeft : LucideIcons.arrowRight,
            size: compact ? 15 : 16,
          ),
          label: Text(
            !_config.endlessSession &&
                    _questionsPlayed >= _config.ruleConfig.questionCount
                ? l10n.done
                : (!singleRow && isArabic ? 'التالي' : l10n.nextFlash),
            style: TextStyle(
              fontSize: compact ? 12.0 : 12.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ),
      ],
    ];

    final nextAction = (!singleRow && _phase == _FlashPhase.result)
        ? actionWidgets.removeLast()
        : null;

    final streakBadge = (!_isTraining && _streak > 0)
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                LucideIcons.flame,
                size: 14,
                color: isPaper
                    ? const Color(0xFFD97706)
                    : const Color(0xFFFACC15),
              ),
              const SizedBox(width: 2),
              Text(
                '$_streak',
                style: TextStyle(
                  color: isPaper
                      ? const Color(0xFFD97706)
                      : const Color(0xFFFACC15),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          )
        : null;

    final headerRow = Row(
      children: [
        IconButton(
          key: const Key('flash_back_button'),
          tooltip: isArabic ? 'رجوع' : 'Back',
          style: IconButton.styleFrom(
            minimumSize: compact ? const Size(36, 36) : const Size(44, 44),
            padding: EdgeInsets.zero,
            tapTargetSize:
                compact ? MaterialTapTargetSize.shrinkWrap : MaterialTapTargetSize.padded,
            visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
          ),
          color: hudFg,
          icon: Icon(backIcon, size: 20),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              progressLabel,
              style: TextStyle(
                color: hudFg,
                fontSize: compact ? 13.5 : 14.5,
                fontWeight: FontWeight.w800,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ),
        if (streakBadge != null) ...[
          streakBadge,
          const SizedBox(width: 6),
        ],
        if (singleRow)
          for (final w in actionWidgets) ...[
            w,
            const SizedBox(width: 4),
          ]
        else if (nextAction != null) ...[
          nextAction,
          const SizedBox(width: 2),
        ],
      ],
    );

    return Container(
      key: const Key('flash_top_bar'),
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 6 : 8,
        vertical: compact ? 4 : 6,
      ),
      decoration: BoxDecoration(
        color: barBg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: 0.85),
      ),
      child: (singleRow || actionWidgets.isEmpty)
          ? headerRow
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                headerRow,
                const SizedBox(height: 6),
                Wrap(
                  key: const Key('flash_top_controls_row2'),
                  spacing: 6,
                  runSpacing: 6,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: actionWidgets,
                ),
              ],
            ),
    );
  }

  Widget _buildStage(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final p = _palette;
    final bg = Color(p.stageBgArgb);
    final hudFg = Color(p.hudFgArgb);
    final surface = Color(p.surfaceArgb);
    final isWalkthrough = _phase == _FlashPhase.walkthrough;
    final isKeypadInput = _phase == _FlashPhase.input &&
        _config.inputMode == FlashInputMode.keypad;
    final isLongChain = _problem.verticalTerms.length > 2 &&
        !_problem.verticalTerms.any((t) => t.operatorSymbol != null);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        bottom: !isKeypadInput,
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            isKeypadInput ? 0 : 10,
            6,
            isKeypadInput ? 0 : 10,
            isKeypadInput ? 0 : 8,
          ),
          child: isWalkthrough
              ? SorobanWalkthroughView(
                  headerTitle: isLongChain
                      ? l10n.rowsShort(_problem.verticalTerms.length)
                      : _problem.displayExpression,
                  onBack: () => setState(() => _phase = _FlashPhase.result),
                  problem: _problem,
                  accentColor: _numberColor(),
                  foregroundColor: hudFg,
                  skipLabel: l10n.walkthroughSkipNext,
                  onSkip: _handleNextOrFinish,
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final availW = constraints.maxWidth.isFinite
                        ? constraints.maxWidth
                        : MediaQuery.sizeOf(context).width;
                    final availH = constraints.maxHeight.isFinite
                        ? constraints.maxHeight
                        : MediaQuery.sizeOf(context).height;
                    final isLandscape = availW > availH;
                    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

                    return Column(
                      children: [
                        Padding(
                          padding: EdgeInsets.symmetric(
                            horizontal: isKeypadInput ? 10 : 0,
                          ),
                          child: _buildUnifiedTopBar(
                            context: context,
                            l10n: l10n,
                            hudFg: hudFg,
                            surface: surface,
                            isLandscape: isLandscape,
                            availW: availW,
                            textScale: textScale,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Expanded(
                          child: switch (_phase) {
                            _FlashPhase.countdown => _buildCountdown(l10n),
                            _FlashPhase.flashing => _buildFlashing(),
                            _FlashPhase.revealPrompt =>
                              _buildRevealPrompt(l10n),
                            _FlashPhase.revealAnswer =>
                              _buildRevealAnswer(l10n),
                            _FlashPhase.input =>
                              _config.inputMode == FlashInputMode.soroban
                                  ? _buildSorobanInput(l10n)
                                  : _buildKeypadInput(l10n),
                            _FlashPhase.correctFlash => _buildCorrectFlash(l10n),
                            _FlashPhase.result => _buildResult(l10n),
                            _FlashPhase.walkthrough => const SizedBox.shrink(),
                          },
                        ),
                      ],
                    );
                  },
                ),
        ),
      ),
    );
  }

  Widget _buildCountdown(AppLocalizations l10n) {
    final hudFg = Color(_palette.hudFgArgb);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.startReady,
            style: TextStyle(
              color: hudFg.withValues(alpha: 0.65),
              fontSize: 16,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            '$_countdownVal',
            style: TextStyle(
              color: _numberColor(),
              fontSize: 96,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFlashing() {
    final baseColor = _numberColor();
    final totalTerms = _problem.verticalTerms.length;
    final hudFg = Color(_palette.hudFgArgb);

    return RepaintBoundary(
      child: ValueListenableBuilder<_FlashFrameState>(
        valueListenable: _frameNotifier,
        builder: (context, frame, _) {
          final currentIdx = frame.termIndex;
          final showDots = totalTerms <= 15;
          final barFraction = totalTerms == 0
              ? 0.0
              : ((currentIdx + 1).clamp(0, totalTerms) / totalTerms);

          Widget numberStage = const SizedBox.expand();
          if (frame.visible && currentIdx >= 0 && currentIdx < totalTerms) {
            final term = _problem.verticalTerms[currentIdx];
            final displayText = term.operatorSymbol != null
                ? '${term.operatorSymbol} ${SorobanBoard.formatBigInt(term.value)}'
                : (term.isSubtract
                    ? '−${SorobanBoard.formatBigInt(term.value)}'
                    : SorobanBoard.formatBigInt(term.value));
            final digits = displayText.length;

            final t = frame.phase.clamp(0.0, 1.0);
            const fadeEdge = 0.14;
            double opacity = 1.0;
            double scale = 1.0;
            double translateY = 0.0;

            if (_config.animationStyle != FlashAnimationStyle.instant) {
              if (t < fadeEdge) {
                final e = Curves.easeOutQuart.transform(t / fadeEdge);
                opacity = e;
                if (_config.animationStyle == FlashAnimationStyle.fadeScale) {
                  scale = 0.88 + (0.12 * e);
                } else if (_config.animationStyle ==
                    FlashAnimationStyle.fadeSlide) {
                  translateY = (1.0 - e) * 14.0;
                }
              } else if (t > 1.0 - fadeEdge) {
                final e = Curves.easeInQuad
                    .transform((t - (1.0 - fadeEdge)) / fadeEdge);
                opacity = 1.0 - e;
                if (_config.animationStyle == FlashAnimationStyle.fadeScale) {
                  scale = 1.0 - (0.05 * e);
                } else if (_config.animationStyle ==
                    FlashAnimationStyle.fadeSlide) {
                  translateY = -e * 10.0;
                }
              }
            }

            final fadedColor = baseColor.withValues(
              alpha: opacity.clamp(0.0, 1.0),
            );
            Widget number = Text(
              displayText,
              key: const Key('flash_active_number'),
              style: TextStyle(
                color: fadedColor,
                fontSize: digits <= 2 ? 128 : (digits <= 4 ? 92 : 70),
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            );
            if (_config.animationStyle == FlashAnimationStyle.fadeScale) {
              number = Transform.scale(scale: scale, child: number);
            } else if (_config.animationStyle ==
                FlashAnimationStyle.fadeSlide) {
              number = Transform.translate(
                offset: Offset(0, translateY),
                child: number,
              );
            }

            numberStage = Directionality(
              textDirection: TextDirection.ltr,
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: number,
                  ),
                ),
              ),
            );
          }

          return Column(
            children: [
              Padding(
                key: const Key('flash_step_indicator'),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: SizedBox(
                        height: 4,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ColoredBox(color: hudFg.withValues(alpha: 0.14)),
                            FractionallySizedBox(
                              alignment: AlignmentDirectional.centerStart,
                              widthFactor: barFraction,
                              child: ColoredBox(
                                color: baseColor.withValues(
                                  alpha: frame.visible ? 0.90 : 0.32,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (showDots) ...[
                      const SizedBox(height: 7),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(totalTerms, (i) {
                          final active = i == currentIdx && frame.visible;
                          final past = i < currentIdx;
                          return Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: active
                                    ? baseColor
                                    : (past
                                        ? baseColor.withValues(alpha: 0.45)
                                        : hudFg.withValues(alpha: 0.16)),
                              ),
                              child: SizedBox(
                                width: active ? 9 : 6,
                                height: active ? 9 : 6,
                              ),
                            ),
                          );
                        }),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(child: numberStage),
            ],
          );
        },
      ),
    );
  }

  Widget _buildRevealPrompt(AppLocalizations l10n) {
    final accent = _numberColor();
    final hudFg = Color(_palette.hudFgArgb);

    return GestureDetector(
      key: const Key('flash_training_tap_reveal'),
      behavior: HitTestBehavior.opaque,
      onTap: () {
        AppScope.of(context).feedback.playBeadUp();
        setState(() => _phase = _FlashPhase.revealAnswer);
      },
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '?',
              key: const Key('flash_training_question_mark'),
              style: TextStyle(
                color: accent,
                fontSize: 138,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              l10n.flashTapToReveal,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: hudFg.withValues(alpha: 0.78),
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRevealAnswer(AppLocalizations l10n) {
    final accent = _numberColor();
    final hudFg = Color(_palette.hudFgArgb);
    final answerText = _problem.formattedAnswer;

    return Listener(
      key: const Key('flash_training_hold_area'),
      behavior: HitTestBehavior.opaque,
      onPointerDown: (_) => _holdController.forward(),
      onPointerUp: (_) {
        if (!_holdController.isCompleted) {
          _holdController.reverse();
        }
      },
      onPointerCancel: (_) {
        if (!_holdController.isCompleted) {
          _holdController.reverse();
        }
      },
      child: LayoutBuilder(
        builder: (context, constraints) {
          final ringSize = (math.min(constraints.maxWidth, constraints.maxHeight) *
                  0.62)
              .clamp(170.0, 280.0);
          return Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: ringSize,
                    height: ringSize,
                    child: AnimatedBuilder(
                      animation: _holdController,
                      builder: (_, child) => CustomPaint(
                        key: const Key('flash_hold_ring'),
                        painter: _HoldProgressRingPainter(
                          progress: _holdController.value,
                          color: accent,
                          trackColor: hudFg.withValues(alpha: 0.16),
                        ),
                        child: child,
                      ),
                      child: Center(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              answerText,
                              key: const Key('flash_training_revealed_answer'),
                              style: TextStyle(
                                color: accent,
                                fontSize: answerText.length <= 3 ? 96 : 64,
                                fontWeight: FontWeight.w900,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    l10n.flashHoldTwoSecondsNext,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: hudFg.withValues(alpha: 0.80),
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildKeypadInput(AppLocalizations l10n) {
    final p = _palette;
    final utilBg = p.stageBgArgb == 0xFFF4F1EA
        ? const Color(0xFFDCD5C7)
        : const Color(0xFF1F2633);
    return NumericBottomKeyboard(
      value: _keypadBuffer,
      promptLabel: l10n.enterYourAnswer,
      submitLabel: l10n.checkAnswer,
      accentColor: _numberColor(),
      surfaceColor: Color(p.surfaceArgb),
      foregroundColor: Color(p.hudFgArgb),
      buttonForegroundColor: Color(p.buttonFgArgb),
      utilityBackgroundColor: utilBg,
      allowDecimal: _problem.decimalPlaces > 0,
      onKeyPressed: _onKeypadKey,
    );
  }

  Widget _buildSorobanInput(AppLocalizations l10n) {
    final controller = AppScope.of(context);
    final theme = controller.activeTheme;
    final hudFg = Color(_palette.hudFgArgb);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Text(
            l10n.enterYourAnswer,
            style: TextStyle(
              color: hudFg.withValues(alpha: 0.78),
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        Expanded(
          child: LayoutBuilder(
            builder: (context, boardBox) => Center(
              child: SorobanWidget(
                board: _board,
                theme: theme,
                beadShape: controller.settings.beadShape,
                showPlaceValues: controller.settings.showPlaceValues,
                showRodDigits: controller.settings.showNumericReadout,
                decimalPlaces: _problem.decimalPlaces,
                onBeadMovedDirection: (towardBeam) => towardBeam
                    ? controller.feedback.playBeadUp()
                    : controller.feedback.playBeadDown(),
                onQuickClear: controller.feedback.playSweep,
                onBoardChanged: (next) => setState(() => _board = next),
                maxHeight: boardBox.maxHeight.clamp(120.0, 560.0),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCorrectFlash(AppLocalizations l10n) {
    final isPaper = _palette.stageBgArgb == 0xFFF4F1EA;
    final okColor =
        isPaper ? const Color(0xFF15803D) : const Color(0xFF4ADE80);
    return Center(
      key: const Key('flash_correct_auto_advance'),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(LucideIcons.circleCheck, size: 84, color: okColor),
          const SizedBox(height: 12),
          Text(
            l10n.correctWellDone,
            style: TextStyle(
              color: okColor,
              fontSize: 24,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResult(AppLocalizations l10n) {
    final p = _palette;
    final hudFg = Color(p.hudFgArgb);
    final surface = Color(p.surfaceArgb);
    final isPaper = p.stageBgArgb == 0xFFF4F1EA;
    final resultColor =
        isPaper ? const Color(0xFFB91C1C) : const Color(0xFFF87171);
    final totals = _problem.runningTotals;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.circleX, size: 52, color: resultColor),
              const SizedBox(height: 6),
              Text(
                l10n.tryAgain,
                style: TextStyle(
                  color: resultColor,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: resultColor.withValues(alpha: 0.4),
                  ),
                ),
                child: Column(
                  children: [
                    Text(
                      l10n.correctAnswerIs(_problem.formattedAnswer),
                      style: TextStyle(
                        color: hudFg,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.yourAnswerIs(_lastSubmittedDisplay),
                      style: TextStyle(
                        color: resultColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (_showReview) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: _problem.verticalTerms
                          .any((t) => t.operatorSymbol != null)
                      ? Directionality(
                          textDirection: TextDirection.ltr,
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                '${_problem.displayExpression} = ${_problem.formattedAnswer}',
                                key: const Key('flash_review_expression'),
                                style: TextStyle(
                                  color: hudFg,
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        )
                      : Column(
                          children: [
                            for (var i = 0;
                                i < _problem.verticalTerms.length;
                                i++)
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 3),
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      '${i + 1}. ${_problem.verticalTerms[i].signLabel}${SorobanBoard.formatBigInt(_problem.verticalTerms[i].value)}',
                                      style: TextStyle(
                                        color: hudFg,
                                        fontWeight: FontWeight.w700,
                                        fontFeatures: const [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                    if (i < totals.length)
                                      Text(
                                        '= ${SorobanBoard.formatBigInt(totals[i])}',
                                        style: TextStyle(
                                          color: hudFg.withValues(alpha: 0.65),
                                          fontWeight: FontWeight.w600,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
