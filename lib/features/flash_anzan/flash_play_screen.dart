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

/// High-contrast Flash Anzan stage engineered with frame-accurate [Ticker]
/// elapsed-duration timing (zero Timer drift & deterministic in tests),
/// `20%` blank anti-confusion gaps, repeat-number tint pulses, synced
/// `SoundPool` ticks, and Dual Input (Keypad OR Soroban Board).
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
        setState(() {
          _phase = _FlashPhase.input;
          _inBlankGap = false;
        });
        return;
      }

      final withinMs = elapsedMs % intervalMs;
      final gapMs = _config.antiConfusion ? (intervalMs * 0.20).round() : 0;
      final nextBlank = gapMs > 0 && withinMs >= (intervalMs - gapMs);

      if (termIdx != _flashIndex || nextBlank != _inBlankGap) {
        final enteredNewTerm = termIdx != _flashIndex;
        setState(() {
          _flashIndex = termIdx;
          _inBlankGap = nextBlank;
        });
        if (enteredNewTerm) {
          _emitFlashFeedback(termIdx);
        }
      }
    }
  }

  void _emitFlashFeedback(int termIdx) {
    final controller = AppScope.of(context);
    if (_config.tickSound) {
      controller.feedback.playFlashTick();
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
            Text('${l10n.streakCount(_streak)}'),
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

  Color _numberColor({required bool isRepeat}) {
    final base = switch (_config.colorPreset) {
      FlashColorPreset.neonGreen => const Color(0xFF4ADE80),
      FlashColorPreset.crispWhite => const Color(0xFFF8FAFC),
      FlashColorPreset.warmGold => const Color(0xFFFACC15),
    };
    if (!isRepeat || !_config.antiConfusion) return base;
    // Subtle tint shift so consecutive identical numbers never blend together.
    return Color.lerp(base, const Color(0xFF38BDF8), 0.35) ?? base;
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
    const bg = Color(0xFF090C10);

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
          child: Column(
            children: [
              // Ultra-slim dark top bar
              SizedBox(
                height: 36,
                child: Row(
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      color: Colors.white,
                      icon: const BackButtonIcon(),
                      onPressed: () => Navigator.of(context).maybePop(),
                    ),
                    Expanded(
                      child: Text(
                        _config.endlessSession
                            ? l10n.flashTitle
                            : '${_questionsPlayed + (_phase == _FlashPhase.result ? 0 : 1)} / ${_config.ruleConfig.questionCount}',
                        style: const TextStyle(
                          color: Colors.white,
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
                          color: Colors.white.withValues(alpha: 0.72),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    if (_streak > 0) ...[
                      const SizedBox(width: 8),
                      const Icon(
                        LucideIcons.flame,
                        size: 14,
                        color: Color(0xFFFACC15),
                      ),
                      const SizedBox(width: 2),
                      Text(
                        '$_streak',
                        style: const TextStyle(
                          color: Color(0xFFFACC15),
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
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.startReady,
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.65),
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
    if (_inBlankGap || _flashIndex < 0 || _flashIndex >= _problem.verticalTerms.length) {
      return const SizedBox.expand();
    }
    final term = _problem.verticalTerms[_flashIndex];
    final prev = _flashIndex > 0 ? _problem.verticalTerms[_flashIndex - 1] : null;
    final isRepeat = prev != null &&
        prev.value == term.value &&
        prev.isSubtract == term.isSubtract;
    final displayText = term.isSubtract
        ? '−${SorobanBoard.formatBigInt(term.value)}'
        : SorobanBoard.formatBigInt(term.value);
    final digits = displayText.length;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              displayText,
              key: const Key('flash_active_number'),
              style: TextStyle(
                color: _numberColor(isRepeat: isRepeat),
                fontSize: digits <= 2 ? 128 : (digits <= 4 ? 92 : 70),
                fontWeight: FontWeight.w900,
                letterSpacing: 1.5,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadInput(AppLocalizations l10n) {
    final accent = _numberColor(isRepeat: false);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          l10n.enterYourAnswer,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.72),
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
            color: const Color(0xFF151A22),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: accent.withValues(alpha: 0.5)),
          ),
          child: Text(
            _keypadBuffer.isEmpty ? '—' : _keypadBuffer,
            key: const Key('flash_keypad_display'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _keypadBuffer.isEmpty
                  ? Colors.white.withValues(alpha: 0.25)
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
                                backgroundColor: isUtil
                                    ? const Color(0xFF1F2633)
                                    : const Color(0xFF151A22),
                                foregroundColor: Colors.white,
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
                    foregroundColor: Colors.black,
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
    final accent = _numberColor(isRepeat: false);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: [
              Text(
                l10n.enterYourAnswer,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.78),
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
                  foregroundColor: Colors.black,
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
    final resultColor =
        _lastCorrect ? const Color(0xFF4ADE80) : const Color(0xFFF87171);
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
                  color: const Color(0xFF151A22),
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
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (!_lastCorrect) ...[
                      const SizedBox(height: 4),
                      Text(
                        l10n.yourAnswerIs(
                          SorobanBoard.formatBigInt(_lastSubmitted),
                        ),
                        style: const TextStyle(
                          color: Color(0xFFF87171),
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
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white24),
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
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Colors.white24),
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
                      foregroundColor: Colors.black,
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
                    color: const Color(0xFF151A22),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white12),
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
                                      ? const Color(0xFFF87171)
                                      : Colors.white,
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
                                    color: Colors.white.withValues(alpha: 0.6),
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
