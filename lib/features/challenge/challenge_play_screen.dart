import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/engine/soroban_problem_generator.dart';
import '../../core/engine/soroban_rule_engine.dart';
import '../../core/theme/bead_shape.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/orientation_guard.dart';
import '../../shared/widgets/quick_clear_button.dart';
import '../../shared/widgets/soroban_walkthrough_view.dart';
import '../board/soroban_widget.dart';
import '../rewards/gift_box_dialog.dart';
import 'vertical_question_rail.dart';

/// Timed Challenge gameplay screen (Landscape) engineered for zero jank:
/// - Timer ticks via [ValueNotifier] around ONLY the clock digits (zero board rebuilds).
/// - **No accidental mid-problem auto-skip**: multi-row drills require pressing `✓`
///   (or reaching the final highlighted row + settling for `550ms`).
/// - Supports optional [SorobanRuleConfig] and per-question countdown timer.
/// - Smart Undo (`↶`) and completed-row checkpoint rewind.
class ChallengePlayScreen extends StatefulWidget {
  const ChallengePlayScreen({
    super.key,
    required this.title,
    required this.operations,
    required this.standardOperation,
    required this.difficulty,
    required this.questionCount,
    this.rowCount = 2,
    this.ruleConfig,
    this.multDivConfig,
    this.perQuestionSeconds,
    this.initialProblems,
  });

  final String title;
  final List<SorobanOperation> operations;
  final SorobanOperation? standardOperation;
  final Difficulty difficulty;
  final int questionCount;
  final int rowCount;
  final SorobanRuleConfig? ruleConfig;
  final MultDivConfig? multDivConfig;
  final int? perQuestionSeconds;
  final List<SorobanProblem>? initialProblems;

  @override
  State<ChallengePlayScreen> createState() => _ChallengePlayScreenState();
}

class _ChallengePlayScreenState extends State<ChallengePlayScreen> {
  static const int _maxHistory = 40;

  final _generator = SorobanProblemGenerator();
  final _ruleEngine = SorobanRuleEngine();
  final ValueNotifier<int> _elapsedNotifier = ValueNotifier<int>(0);
  final ValueNotifier<int> _remainingNotifier = ValueNotifier<int>(0);
  late List<SorobanProblem> _problems;
  late int _fixedRodCount;
  late SorobanBoard _board;
  final List<({SorobanBoard board, int activeRow})> _history = [];
  final Map<int, SorobanBoard> _rowCheckpoints = {};
  bool _initialized = false;

  int _index = 0;
  int _activeRowIndex = 0;
  int _correct = 0;
  int _skipped = 0;
  int _multSolved = 0;
  int _divSolved = 0;
  int _wrongTick = 0;
  bool _transitioning = false;
  bool _finished = false;
  Timer? _timer;
  Timer? _autoCheckTimer;

  SorobanProblem get _current => _problems[_index];

  void _loadFreshSession() {
    _timer?.cancel();
    _autoCheckTimer?.cancel();
    if (widget.initialProblems != null && widget.initialProblems!.isNotEmpty) {
      _problems = List<SorobanProblem>.from(widget.initialProblems!);
    } else if (widget.ruleConfig != null) {
      final rc = widget.ruleConfig!;
      _problems = _ruleEngine.generateDrillBatch(
        rc,
        count: widget.questionCount,
        maxRods: kMaxSorobanRods,
        requireTargetRuleHit: rc.ruleMode != SorobanRuleMode.allRules &&
            rc.ruleMode != SorobanRuleMode.directOnly,
      );
    } else if (widget.multDivConfig != null) {
      final md = widget.multDivConfig!;
      final isDiv = widget.operations.contains(SorobanOperation.division);
      _problems = List<SorobanProblem>.generate(
        widget.questionCount,
        (_) => isDiv
            ? _generator.generateCustomDivision(
                dividendDigits: md.divDividendDigits,
                divisorDigits: md.divDivisorDigits,
                allowDecimals: md.divAllowDecimals,
                rodCount: kMaxSorobanRods,
              )
            : _generator.generateCustomMultiplication(
                firstDigits: md.multFirstDigits,
                secondDigits: md.multSecondDigits,
                rodCount: kMaxSorobanRods,
              ),
      );
    } else {
      _problems = _generator.generateBatch(
        operations: widget.operations,
        difficulty: widget.difficulty,
        count: widget.questionCount,
        rowCount: widget.rowCount,
        rodCount: kMaxSorobanRods,
      );
    }
    _fixedRodCount = _problems
        .map((p) => p.requiredRods)
        .fold<int>(7, (a, b) => a > b ? a : b);
    _board = SorobanBoard.empty(rodCount: _fixedRodCount);
    _history.clear();
    _rowCheckpoints
      ..clear()
      ..[0] = _board;
    _index = 0;
    _activeRowIndex = 0;
    _correct = 0;
    _skipped = 0;
    _multSolved = 0;
    _divSolved = 0;
    _wrongTick = 0;
    _transitioning = false;
    _finished = false;
    _elapsedNotifier.value = 0;
    if (widget.perQuestionSeconds != null) {
      _remainingNotifier.value = widget.perQuestionSeconds!;
    }
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _finished || _transitioning) return;
      _elapsedNotifier.value++;
      if (widget.perQuestionSeconds != null) {
        if (_remainingNotifier.value > 1) {
          _remainingNotifier.value--;
        } else {
          _remainingNotifier.value = 0;
          _skipQuestion();
        }
      }
    });
  }

  void _restartChallenge() {
    setState(_loadFreshSession);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _loadFreshSession();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _autoCheckTimer?.cancel();
    _elapsedNotifier.dispose();
    _remainingNotifier.dispose();
    super.dispose();
  }

  void _pushHistory(SorobanBoard board, int activeRow) {
    _history.add((board: board, activeRow: activeRow));
    if (_history.length > _maxHistory) {
      _history.removeAt(0);
    }
  }

  void _undo() {
    if (_history.isEmpty || _transitioning || _finished) return;
    _autoCheckTimer?.cancel();
    final prev = _history.removeLast();
    AppScope.of(context).feedback.playBeadDown();
    setState(() {
      _board = prev.board;
      _activeRowIndex = prev.activeRow;
    });
  }

  void _handleRowSelected(int idx) {
    if (_transitioning || _finished) return;
    _autoCheckTimer?.cancel();
    if (idx < _activeRowIndex && _rowCheckpoints.containsKey(idx)) {
      _pushHistory(_board, _activeRowIndex);
      AppScope.of(context).feedback.playBeadDown();
      setState(() {
        _board = _rowCheckpoints[idx]!;
        _activeRowIndex = idx;
      });
      return;
    }
    setState(() => _activeRowIndex = idx);
  }

  void _markSolved() {
    if (_transitioning || _finished || !mounted) return;
    _autoCheckTimer?.cancel();
    final controller = AppScope.of(context);
    controller.feedback.playSuccess();
    setState(() => _transitioning = true);
    _correct++;
    if (_current.operation == SorobanOperation.multiplication1Digit ||
        _current.operation == SorobanOperation.multiplication2Digit) {
      _multSolved++;
    } else if (_current.operation == SorobanOperation.division) {
      _divSolved++;
    }
    Future<void>.delayed(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      _advance();
    });
  }

  void _submitAnswer() {
    if (_transitioning || _finished) return;
    _autoCheckTimer?.cancel();
    if (_board.value == _current.answer) {
      _markSolved();
    } else {
      AppScope.of(context).feedback.playError();
      setState(() => _wrongTick++);
    }
  }

  void _onBoardChanged(SorobanBoard next) {
    if (_transitioning || _finished) return;
    _autoCheckTimer?.cancel();
    final controller = AppScope.of(context);
    final highlightOn = controller.settings.rowHighlightEnabled;
    final confirmBtn = controller.settings.confirmAnswerWithButton;
    final totals = _current.runningTotals;

    _pushHistory(_board, _activeRowIndex);

    // Advance silently through runningTotals (drives auto-center scrolling even
    // when visual focus highlight is OFF).
    if (totals.isNotEmpty && _activeRowIndex < totals.length) {
      if (next.value == totals[_activeRowIndex]) {
        if (_activeRowIndex < totals.length - 1) {
          setState(() {
            _board = next;
            _activeRowIndex++;
            _rowCheckpoints[_activeRowIndex] = next;
          });
          return;
        }
        // Final row matched — settle briefly then auto-advance unless manual confirm is ON.
        setState(() => _board = next);
        if (!confirmBtn) {
          _autoCheckTimer = Timer(const Duration(milliseconds: 420), () {
            if (mounted && _board.value == _current.answer) {
              _markSolved();
            }
          });
        }
        return;
      }
      if (highlightOn) {
        setState(() => _board = next);
        return;
      }
    }

    setState(() => _board = next);

    // If user explicitly turned on manual confirm button, wait for ✓ press.
    if (confirmBtn) return;

    // Non-guided / Mult / Div: auto-advance once the exact final answer is reached.
    if (next.value == _current.answer) {
      _autoCheckTimer = Timer(const Duration(milliseconds: 420), () {
        if (mounted && _board.value == _current.answer) {
          _markSolved();
        }
      });
    }
  }

  void _skipQuestion() {
    if (_transitioning || _finished) return;
    _autoCheckTimer?.cancel();
    AppScope.of(context).feedback.playSweep();
    _skipped++;
    _advance();
  }

  Future<void> _advance() async {
    _autoCheckTimer?.cancel();
    if (_index < _problems.length - 1) {
      setState(() {
        _index++;
        _activeRowIndex = 0;
        _wrongTick = 0;
        _board = _board.reset();
        _history.clear();
        _rowCheckpoints
          ..clear()
          ..[0] = _board;
        if (widget.perQuestionSeconds != null) {
          _remainingNotifier.value = widget.perQuestionSeconds!;
        }
        _transitioning = false;
      });
      return;
    }

    _timer?.cancel();
    setState(() {
      _finished = true;
      _transitioning = false;
    });

    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final elapsedSeconds = _elapsedNotifier.value;
    if (widget.ruleConfig != null && _correct > 0) {
      await controller.recordRuleSolved(
        widget.ruleConfig!.ruleMode,
        count: _correct,
      );
    }
    final isNewBest = await controller.recordChallengeCompleted(
      standardOperation: widget.standardOperation,
      difficulty: widget.difficulty,
      correctCount: _correct,
      totalQuestions: _problems.length,
      elapsedSeconds: elapsedSeconds,
      multSolved: _multSolved,
      divSolved: _divSolved,
    );
    final reward = await controller.evaluateChallengeRoundReward(
      correctCount: _correct,
      totalQuestions: _problems.length,
    );

    if (!mounted) return;
    if (reward != null && reward.hasRewards) {
      await showStickerGiftDialog(context, reward);
      if (!mounted) return;
    }
    final accuracy = _problems.isEmpty
        ? 0
        : ((_correct / _problems.length) * 100).round();

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(
              isNewBest ? LucideIcons.trophy : LucideIcons.flag,
              color: isNewBest ? const Color(0xFFB8860B) : null,
            ),
            const SizedBox(width: 8),
            Text(isNewBest ? l10n.newBestRecord : l10n.challengeComplete),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _ResultRow(
              label: l10n.score,
              value: '$_correct / ${_problems.length}',
            ),
            _ResultRow(label: l10n.accuracy, value: '$accuracy%'),
            _ResultRow(label: l10n.skipped, value: '$_skipped'),
            _ResultRow(
              label: l10n.time,
              value: _formatDuration(elapsedSeconds),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: Text(l10n.done),
          ),
          FilledButton(
            key: const Key('challenge_play_again_button'),
            onPressed: () {
              Navigator.of(ctx).pop();
              _restartChallenge();
            },
            child: Text(l10n.playAgain),
          ),
        ],
      ),
    );
  }

  String _formatDuration(int totalSeconds) {
    final m = totalSeconds ~/ 60;
    final s = totalSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final theme = controller.activeTheme;
    final cs = Theme.of(context).colorScheme;
    final questionOnRight =
        controller.settings.questionSide == QuestionSide.right;
    final showSubmit = _current.verticalTerms.length >= 3 ||
        controller.settings.confirmAnswerWithButton ||
        controller.settings.rowHighlightEnabled;

    return LandscapeGuard(
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 2, 6, 4),
            child: Column(
              children: [
                // Ultra-slim top HUD (`30dp`).
                SizedBox(
                  height: 30,
                  child: Row(
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        iconSize: 18,
                        icon: const BackButtonIcon(),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      Expanded(
                        child: Text(
                          widget.title,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      QuickUndoButton(
                        visible: _history.isNotEmpty,
                        theme: theme,
                        tooltip: l10n.prev,
                        onPressed: _undo,
                      ),
                      QuickClearButton(
                        visible: _board.value > BigInt.zero,
                        theme: theme,
                        tooltip: l10n.clear,
                        onPressed: () {
                          _autoCheckTimer?.cancel();
                          controller.feedback.playSweep();
                          setState(() {
                            _pushHistory(_board, _activeRowIndex);
                            _board = _board.reset();
                            _activeRowIndex = 0;
                          });
                        },
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        LucideIcons.timer,
                        size: 13,
                        color: cs.onSurfaceVariant,
                      ),
                      const SizedBox(width: 2),
                      ValueListenableBuilder<int>(
                        valueListenable: widget.perQuestionSeconds != null
                            ? _remainingNotifier
                            : _elapsedNotifier,
                        builder: (_, seconds, _) => Text(
                          _formatDuration(seconds),
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                            fontFeatures: const [FontFeature.tabularFigures()],
                            color: widget.perQuestionSeconds != null &&
                                    seconds <= 5
                                ? cs.error
                                : cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        '${_index + 1}/${_problems.length}',
                        key: const Key('challenge_progress_text'),
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 11.5,
                          color: cs.primary,
                        ),
                      ),
                      IconButton(
                        key: const Key('flip_question_side'),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        iconSize: 17,
                        tooltip: l10n.flipSide,
                        icon: const Icon(LucideIcons.arrowLeftRight),
                        onPressed: controller.toggleQuestionSide,
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        iconSize: 17,
                        key: const Key('skip_question_button'),
                        tooltip: l10n.skip,
                        icon: const Icon(LucideIcons.skipForward),
                        onPressed: _skipQuestion,
                      ),
                    ],
                  ),
                ),
                LinearProgressIndicator(
                  value: (_index + (_finished ? 1 : 0)) / _problems.length,
                  minHeight: 2.5,
                  borderRadius: BorderRadius.circular(999),
                ),
                if (_wrongTick > 0 && !_transitioning) ...[
                  const SizedBox(height: 3),
                  Container(
                    key: const Key('challenge_wrong_banner'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: cs.errorContainer.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          LucideIcons.circleAlert,
                          size: 16,
                          color: cs.onErrorContainer,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            Localizations.localeOf(context).languageCode == 'ar'
                                ? 'إجابتك: ${_board.formattedValue}  •  الإجابة الصحيحة: ${_current.formattedAnswer}'
                                : 'Your answer: ${_board.formattedValue}  •  Correct: ${_current.formattedAnswer}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: cs.onErrorContainer,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        TextButton.icon(
                          key: const Key('challenge_watch_walkthrough_button'),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => SorobanWalkthroughScreen(
                                title: _current.verticalTerms.length > 2 &&
                                        !_current.verticalTerms
                                            .any((t) => t.operatorSymbol != null)
                                    ? l10n.rowsShort(
                                        _current.verticalTerms.length,
                                      )
                                    : _current.displayExpression,
                                problem: _current,
                              ),
                            ),
                          ),
                          icon: const Icon(LucideIcons.playCircle, size: 15),
                          label: Text(
                            l10n.watchWalkthrough,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 3),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final availW = constraints.maxWidth;
                      final availH = constraints.maxHeight;
                      final isNarrowSplit = availW < 520;
                      final isTablet =
                          MediaQuery.sizeOf(context).shortestSide >= 600 ||
                              availW >= 900;
                      final railW = VerticalQuestionRail.idealRailWidth(
                        _current.verticalTerms,
                        rowHighlightEnabled:
                            controller.settings.rowHighlightEnabled,
                        availableWidth: availW,
                        availableHeight: availH,
                        isTablet: isTablet,
                      );
                      final portraitRailH =
                          (availH * 0.25).clamp(112.0, 176.0);
                      final abacusMaxH = isNarrowSplit
                          ? (availH - portraitRailH - 6).clamp(96.0, 560.0)
                          : availH.clamp(96.0, 620.0);

                      final sorobanPane = SorobanWidget(
                        board: _board,
                        theme: theme,
                        beadShape: controller.settings.beadShape,
                        showPlaceValues: controller.settings.showPlaceValues,
                        showRodDigits: controller.settings.showNumericReadout,
                        decimalPlaces: _current.decimalPlaces,
                        onBeadMovedDirection: (towardBeam) => towardBeam
                            ? controller.feedback.playBeadUp()
                            : controller.feedback.playBeadDown(),
                        onQuickClear: controller.feedback.playSweep,
                        onBoardChanged: _onBoardChanged,
                        maxHeight: abacusMaxH,
                      );

                      final railPane = VerticalQuestionRail(
                        terms: _current.verticalTerms,
                        theme: theme,
                        rowHighlightEnabled:
                            controller.settings.rowHighlightEnabled,
                        activeRowIndex: _activeRowIndex,
                        onActiveRowChanged: _handleRowSelected,
                        onToggleRowHighlight: () => controller.setRowHighlight(
                          !controller.settings.rowHighlightEnabled,
                        ),
                        onSubmitAnswer: showSubmit ? _submitAnswer : null,
                        submitLabel: l10n.checkAnswer,
                        wrongFeedbackTick: _wrongTick,
                        isSolved: _transitioning,
                        subtitle: l10n.rowsShort(_current.verticalTerms.length),
                        compactHorizontal: isNarrowSplit,
                        portraitHeight: portraitRailH,
                      );

                      if (isNarrowSplit) {
                        return Column(
                          children: [
                            railPane,
                            const SizedBox(height: 6),
                            Expanded(child: Center(child: sorobanPane)),
                          ],
                        );
                      }

                      return Directionality(
                        textDirection: TextDirection.ltr,
                        child: Row(
                          children: questionOnRight
                              ? [
                                  Expanded(child: Center(child: sorobanPane)),
                                  const SizedBox(width: 8),
                                  SizedBox(width: railW, child: railPane),
                                ]
                              : [
                                  SizedBox(width: railW, child: railPane),
                                  const SizedBox(width: 8),
                                  Expanded(child: Center(child: sorobanPane)),
                                ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ResultRow extends StatelessWidget {
  const _ResultRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }
}
