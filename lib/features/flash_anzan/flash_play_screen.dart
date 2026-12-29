import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/engine/soroban_problem_generator.dart';
import '../../core/engine/soroban_rule_engine.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/orientation_guard.dart';
import '../../shared/widgets/quick_clear_button.dart';
import '../board/soroban_widget.dart';

enum _FlashPhase { countdown, flashing, input, result }

/// Lightweight immutable frame state emitted at display refresh rate into a
/// [ValueNotifier] so 60/120 Hz Flash animations never rebuild the full tree.
class _FlashFrameState {
  const _FlashFrameState({
    required this.termIndex,
    required this.visible,
    required this.phase,
  });

  final int termIndex;
  final bool visible;

  /// Normalized progress inside the visible portion of the current term `[0..1]`.
  final double phase;
}

/// High-contrast Flash Anzan stage engineered with frame-accurate [Ticker]
/// elapsed-duration timing (zero Timer drift, zero overlapping controllers),
/// smooth Fade/Scale/Slide animations, 7 WCAG-verified palettes, `20%` blank
/// anti-confusion gaps, synced `SoundPool` profiles & cues, and Dual Input.
class FlashPlayScreen extends StatefulWidget {
  const FlashPlayScreen({
    super.key,
    required this.initialConfig,
  });

  final FlashSessionConfig initialConfig;

  @override
  State<FlashPlayScreen> createState() => _FlashPlayScreenState();
}

class _FlashPlayScreenState extends State<FlashPlayScreen>
    with SingleTickerProviderStateMixin {
  final _ruleEngine = SorobanRuleEngine();
  final ValueNotifier<_FlashFrameState> _frameNotifier =
      ValueNotifier<_FlashFrameState>(
    const _FlashFrameState(termIndex: -1, visible: false, phase: 0.0),
  );
  Ticker? _ticker;
  int _phaseStartMs = 0;
  bool _pendingPhaseReset = false;

  late FlashSessionConfig _config;
  late SorobanProblem _problem;
  late SorobanBoard _board;

  _FlashPhase _phase = _FlashPhase.countdown;
  int _countdownVal = 3;
  int _lastCountdownShown = -1;
  int _flashIndex = -1;
  bool _inBlankGap = false;
  int _activeSpeedMs = 1000;
  bool _isReplay = false;

  String _keypadBuffer = '';
  bool _lastCorrect = false;
  BigInt _lastSubmitted = BigInt.zero;
  int _questionsPlayed = 0;
  int _correctTotal = 0;
  int _streak = 0;
  bool _showReview = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _config = widget.initialConfig;
    _activeSpeedMs = _config.speedMs;
    _ticker = createTicker(_onTick);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _startNewProblem(isReplay: false);
    }
  }

  @override
  void dispose() {
    _ticker?.stop();
    _ticker?.dispose();
    _frameNotifier.dispose();
    super.dispose();
  }

  void _startNewProblem({required bool isReplay, int? speedOverrideMs}) {
    _ticker?.stop();
    if (!isReplay) {
      _problem = _ruleEngine.generateRuleProblem(
        _config.ruleConfig,
        maxRods: kMaxSorobanRods,
      );
      _activeSpeedMs = _config.speedMs;
    } else {
      _activeSpeedMs = (speedOverrideMs ?? _activeSpeedMs).clamp(150, 3500);
    }
    _isReplay = isReplay;
    _board = SorobanBoard.empty(rodCount: _problem.requiredRods);
    _keypadBuffer = '';
    _showReview = false;
    _flashIndex = -1;
    _inBlankGap = false;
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
      // 3 ticks of 550ms each (1.65s total lead-in)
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
          _inBlankGap = false;
        });
        _emitFlashFeedback(0);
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
          _phase = _FlashPhase.input;
          _inBlankGap = false;
        });
        return;
      }

      final withinMs = elapsedMs % intervalMs;
      final gapMs = _config.antiConfusion ? (intervalMs * 0.20).round() : 0;
      final visibleMs = (intervalMs - gapMs).clamp(1, intervalMs);
      final nextBlank = gapMs > 0 && withinMs >= visibleMs;
      final phase = nextBlank ? 1.0 : (withinMs / visibleMs).clamp(0.0, 1.0);

      // Update animation frame via ValueNotifier (zero full-tree setState!).
      _frameNotifier.value = _FlashFrameState(
        termIndex: termIdx,
        visible: !nextBlank,
        phase: phase,
      );

      // Only call setState when term index changes (for top counter text).
      if (termIdx != _flashIndex || nextBlank != _inBlankGap) {
        final enteredNewTerm = termIdx != _flashIndex;
        if (enteredNewTerm) {
          setState(() {
            _flashIndex = termIdx;
            _inBlankGap = nextBlank;
          });
          _emitFlashFeedback(termIdx);
        } else {
          _inBlankGap = nextBlank;
        }
      }
    }
  }

  void _emitFlashFeedback(int termIdx) {
    final controller = AppScope.of(context);
    if (_config.soundProfile != FlashSoundProfile.silent) {
      controller.feedback.playFlashProfile(_config.soundProfile.name);
    }
  }

  void _submitAnswer(BigInt entered) {
    final controller = AppScope.of(context);
    final isCorrect = entered == _problem.answer;
    _lastSubmitted = entered;
    _lastCorrect = isCorrect;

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

    setState(() => _phase = _FlashPhase.result);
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
    if (key == 'submit') {
      if (_keypadBuffer.isEmpty) return;
      _submitAnswer(BigInt.parse(_keypadBuffer));
      return;
    }
    if (_keypadBuffer.length >= 10) return;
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
            Text('${l10n.score}: $_correctTotal / $_questionsPlayed'),
            const SizedBox(height: 4),
            Text('${l10n.accuracy}: $accuracy%'),
            const SizedBox(height: 4),
            Text(l10n.streakCount(_streak)),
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

  Color _numberColor({required bool isRepeat}) {
    final p = _palette;
    final base = Color(p.numberArgb);
    if (!isRepeat || !_config.antiConfusion) return base;
    return Color(p.repeatArgb);
  }

  @override
  Widget build(BuildContext context) {
    final isSoroban = _config.inputMode == FlashInputMode.soroban;
    final content = _buildStage(context);
    if (isSoroban) {
      return LandscapeGuard(child: content);
    }
    return content;
  }

  Widget _buildStage(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final p = _palette;
    final bg = Color(p.stageBgArgb);
    final hudFg = Color(p.hudFgArgb);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: Column(
            children: [
              // Ultra-slim palette-adapted top bar
              SizedBox(
                height: 36,
                child: Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      color: hudFg,
                      icon: const BackButtonIcon(),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    Expanded(
                      child: Text(
                        _config.endlessSession
                            ? l10n.flashTitle
                            : '${_questionsPlayed + (_phase == _FlashPhase.result ? 0 : 1)} / ${_config.ruleConfig.questionCount}',
                        style: TextStyle(
                          color: hudFg,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (_phase == _FlashPhase.flashing)
                      Text(
                        '${(_flashIndex + 1).clamp(1, _problem.verticalTerms.length)}/${_problem.verticalTerms.length}',
                        style: TextStyle(
                          color: hudFg.withValues(alpha: 0.72),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    if (_streak > 0) ...[
                      const SizedBox(width: 8),
                      Icon(
                        LucideIcons.flame,
                        size: 14,
                        color: p.stageBgArgb == 0xFFF4F1EA
                            ? const Color(0xFFD97706)
                            : const Color(0xFFFACC15),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '$_streak',
                        style: TextStyle(
                          color: p.stageBgArgb == 0xFFF4F1EA
                              ? const Color(0xFFD97706)
                              : const Color(0xFFFACC15),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              Expanded(
                child: switch (_phase) {
                  _FlashPhase.countdown => _buildCountdown(l10n),
                  _FlashPhase.flashing => _buildFlashing(),
                  _FlashPhase.input => _config.inputMode == FlashInputMode.soroban
                      ? _buildSorobanInput(l10n)
                      : _buildKeypadInput(l10n),
                  _FlashPhase.result => _buildResult(l10n),
                },
              ),
            ],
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
              color: _numberColor(isRepeat: false),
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
    return ValueListenableBuilder<_FlashFrameState>(
      valueListenable: _frameNotifier,
      builder: (context, frame, _) {
        if (!frame.visible ||
            frame.termIndex < 0 ||
            frame.termIndex >= _problem.verticalTerms.length) {
          return const SizedBox.expand();
        }
        final term = _problem.verticalTerms[frame.termIndex];
        final prev = frame.termIndex > 0
            ? _problem.verticalTerms[frame.termIndex - 1]
            : null;
        final isRepeat = prev != null &&
            prev.value == term.value &&
            prev.isSubtract == term.isSubtract;
        final displayText = term.isSubtract
            ? '−${SorobanBoard.formatBigInt(term.value)}'
            : SorobanBoard.formatBigInt(term.value);
        final digits = displayText.length;

        final t = frame.phase.clamp(0.0, 1.0);
        const fadeEdge = 0.18;
        double opacity = 1.0;
        double scale = 1.0;
        double translateY = 0.0;

        if (_config.animationStyle != FlashAnimationStyle.instant) {
          if (t < fadeEdge) {
            final e = Curves.easeOutCubic.transform(t / fadeEdge);
            opacity = e;
            if (_config.animationStyle == FlashAnimationStyle.fadeScale) {
              scale = 0.86 + (0.14 * e);
            } else if (_config.animationStyle == FlashAnimationStyle.fadeSlide) {
              translateY = (1.0 - e) * 16.0;
            }
          } else if (t > 1.0 - fadeEdge) {
            final e =
                Curves.easeInCubic.transform((t - (1.0 - fadeEdge)) / fadeEdge);
            opacity = 1.0 - e;
            if (_config.animationStyle == FlashAnimationStyle.fadeScale) {
              scale = 1.0 - (0.06 * e);
            } else if (_config.animationStyle == FlashAnimationStyle.fadeSlide) {
              translateY = -e * 12.0;
            }
          }
        }

        Widget number = Text(
          displayText,
          key: const Key('flash_active_number'),
          style: TextStyle(
            color: _numberColor(isRepeat: isRepeat),
            fontSize: digits <= 2 ? 128 : (digits <= 4 ? 92 : 70),
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        );
        if (_config.animationStyle == FlashAnimationStyle.fadeScale) {
          number = Transform.scale(scale: scale, child: number);
        } else if (_config.animationStyle == FlashAnimationStyle.fadeSlide) {
          number = Transform.translate(
            offset: Offset(0, translateY),
            child: number,
          );
        }

        return Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Opacity(
                  key: const Key('flash_active_opacity'),
                  opacity: opacity.clamp(0.0, 1.0),
                  child: number,
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildKeypadInput(AppLocalizations l10n) {
    final p = _palette;
    final accent = _numberColor(isRepeat: false);
    final hudFg = Color(p.hudFgArgb);
    final surface = Color(p.surfaceArgb);
    final utilBg = p.stageBgArgb == 0xFFF4F1EA
        ? const Color(0xFFDCD5C7)
        : const Color(0xFF1F2633);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          l10n.enterYourAnswer,
          style: TextStyle(
            color: hudFg.withValues(alpha: 0.72),
            fontSize: 14,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          constraints: const BoxConstraints(maxWidth: 340),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: BoxDecoration(
            color: surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: accent.withValues(alpha: 0.5)),
          ),
          child: Text(
            _keypadBuffer.isEmpty ? '—' : _keypadBuffer,
            key: const Key('flash_keypad_display'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _keypadBuffer.isEmpty
                  ? hudFg.withValues(alpha: 0.25)
                  : accent,
              fontSize: 34,
              fontWeight: FontWeight.w900,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ),
        const SizedBox(height: 16),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Column(
            children: [
              for (final row in const [
                ['7', '8', '9'],
                ['4', '5', '6'],
                ['1', '2', '3'],
                ['clear', '0', 'del'],
              ])
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: row.map((k) {
                      final isUtil = k == 'clear' || k == 'del';
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: SizedBox(
                            height: 54,
                            child: ElevatedButton(
                              key: Key('flash_key_$k'),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isUtil ? utilBg : surface,
                                foregroundColor: hudFg,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: () => _onKeypadKey(k),
                              child: k == 'del'
                                  ? const Icon(LucideIcons.delete, size: 20)
                                  : (k == 'clear'
                                      ? const Text(
                                          'C',
                                          style: TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        )
                                      : Text(
                                          k,
                                          style: const TextStyle(
                                            fontSize: 22,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        )),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              const SizedBox(height: 4),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton.icon(
                  key: const Key('flash_submit_button'),
                  style: FilledButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: Color(p.buttonFgArgb),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed:
                      _keypadBuffer.isEmpty ? null : () => _onKeypadKey('submit'),
                  icon: const Icon(LucideIcons.check, size: 20),
                  label: Text(
                    l10n.checkAnswer,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSorobanInput(AppLocalizations l10n) {
    final controller = AppScope.of(context);
    final theme = controller.activeTheme;
    final p = _palette;
    final accent = _numberColor(isRepeat: false);
    final hudFg = Color(p.hudFgArgb);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: [
              Text(
                l10n.enterYourAnswer,
                style: TextStyle(
                  color: hudFg.withValues(alpha: 0.78),
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              QuickClearButton(
                visible: _board.value > BigInt.zero,
                theme: theme,
                tooltip: l10n.clear,
                onPressed: () {
                  controller.feedback.playSweep();
                  setState(() => _board = _board.reset());
                },
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                key: const Key('flash_submit_button'),
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: Color(p.buttonFgArgb),
                  visualDensity: VisualDensity.compact,
                ),
                onPressed: () => _submitAnswer(_board.value),
                icon: const Icon(LucideIcons.check, size: 16),
                label: Text(
                  l10n.checkAnswer,
                  style: const TextStyle(fontWeight: FontWeight.w900),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: Center(
            child: SorobanWidget(
              board: _board,
              theme: theme,
              beadShape: controller.settings.beadShape,
              showPlaceValues: controller.settings.showPlaceValues,
              showRodDigits: controller.settings.showNumericReadout,
              onBeadMovedDirection: (towardBeam) => towardBeam
                  ? controller.feedback.playBeadUp()
                  : controller.feedback.playBeadDown(),
              onQuickClear: controller.feedback.playSweep,
              onBoardChanged: (next) => setState(() => _board = next),
              maxHeight: 420,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResult(AppLocalizations l10n) {
    final p = _palette;
    final hudFg = Color(p.hudFgArgb);
    final surface = Color(p.surfaceArgb);
    final isPaper = p.stageBgArgb == 0xFFF4F1EA;
    final resultColor = _lastCorrect
        ? (isPaper ? const Color(0xFF15803D) : const Color(0xFF4ADE80))
        : (isPaper ? const Color(0xFFB91C1C) : const Color(0xFFF87171));
    final totals = _problem.runningTotals;
    final slowerMs = (_activeSpeedMs * 1.4).round().clamp(150, 3500);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                _lastCorrect ? LucideIcons.circleCheck : LucideIcons.circleX,
                size: 56,
                color: resultColor,
              ),
              const SizedBox(height: 8),
              Text(
                _lastCorrect ? l10n.correctWellDone : l10n.tryAgain,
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
                      l10n.correctAnswerIs(
                        SorobanBoard.formatBigInt(_problem.answer),
                      ),
                      style: TextStyle(
                        color: hudFg,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (!_lastCorrect) ...[
                      const SizedBox(height: 4),
                      Text(
                        l10n.yourAnswerIs(
                          SorobanBoard.formatBigInt(_lastSubmitted),
                        ),
                        style: TextStyle(
                          color: resultColor,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  OutlinedButton.icon(
                    key: const Key('flash_review_toggle'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: hudFg,
                      side: BorderSide(color: hudFg.withValues(alpha: 0.28)),
                    ),
                    onPressed: () => setState(() => _showReview = !_showReview),
                    icon: Icon(
                      _showReview ? LucideIcons.chevronUp : LucideIcons.list,
                      size: 16,
                    ),
                    label: Text(l10n.sequenceReview),
                  ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: hudFg,
                      side: BorderSide(color: hudFg.withValues(alpha: 0.28)),
                    ),
                    onPressed: () => _startNewProblem(
                      isReplay: true,
                      speedOverrideMs: slowerMs,
                    ),
                    icon: const Icon(LucideIcons.rotateCcw, size: 16),
                    label: Text(l10n.replaySlower),
                  ),
                  FilledButton.icon(
                    key: const Key('flash_next_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _numberColor(isRepeat: false),
                      foregroundColor: Color(p.buttonFgArgb),
                    ),
                    onPressed: _handleNextOrFinish,
                    icon: const Icon(LucideIcons.arrowRight, size: 16),
                    label: Text(
                      !_config.endlessSession &&
                              _questionsPlayed >=
                                  _config.ruleConfig.questionCount
                          ? l10n.done
                          : l10n.nextFlash,
                      style: const TextStyle(fontWeight: FontWeight.w900),
                    ),
                  ),
                ],
              ),
              if (_showReview) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: hudFg.withValues(alpha: 0.14)),
                  ),
                  child: Column(
                    children: [
                      for (var i = 0; i < _problem.verticalTerms.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 3),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '#${i + 1}   ${i == 0 ? '' : (_problem.verticalTerms[i].isSubtract ? '− ' : '+ ')}${SorobanBoard.formatBigInt(_problem.verticalTerms[i].value)}',
                                style: TextStyle(
                                  color: _problem.verticalTerms[i].isSubtract
                                      ? (isPaper
                                          ? const Color(0xFFB91C1C)
                                          : const Color(0xFFF87171))
                                      : hudFg,
                                  fontWeight: FontWeight.w800,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              if (i < totals.length)
                                Text(
                                  l10n.flashRunningTotal(
                                    SorobanBoard.formatBigInt(totals[i]),
                                  ),
                                  style: TextStyle(
                                    color: hudFg.withValues(alpha: 0.65),
                                    fontSize: 12,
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
