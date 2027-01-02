import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/engine/soroban_problem_generator.dart';
import '../../core/engine/soroban_rule_engine.dart';
import '../../core/theme/bead_shape.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/l10n_helpers.dart';
import '../../shared/widgets/orientation_guard.dart';
import '../../shared/widgets/quick_clear_button.dart';
import '../../shared/widgets/rule_config_section.dart';
import '../../shared/widgets/soroban_walkthrough_view.dart';
import '../../core/rewards/sticker_rewards_state.dart';
import '../../shared/widgets/unified_controls.dart';
import '../board/soroban_widget.dart';
import '../challenge/vertical_question_rail.dart';
import '../rewards/gift_box_dialog.dart';

/// Relax Mode (Landscape): calm untimed practice with persisted [RuleConfigSection]
/// bottom sheet (`digits 1–6`, Fixed/Mixed, rule modes + subsets, rows `2–15`),
/// smart `✓` answer check, Undo (`↶`), and completed-row checkpoint rewind.
class RelaxModeScreen extends StatefulWidget {
  const RelaxModeScreen({
    super.key,
    this.initialOperation = SorobanOperation.verticalChain,
  });

  final SorobanOperation initialOperation;

  @override
  State<RelaxModeScreen> createState() => _RelaxModeScreenState();
}

class _RelaxModeScreenState extends State<RelaxModeScreen> {
  static const int _maxHistory = 40;
  static const _rowOptions = [2, 3, 5, 7, 10, 12, 15];

  final _generator = SorobanProblemGenerator();
  final _ruleEngine = SorobanRuleEngine();
  late SorobanOperation _operation;
  int _activeRowIndex = 0;

  @override
  void initState() {
    super.initState();
    _operation = widget.initialOperation;
  }
  late SorobanProblem _problem;
  late SorobanBoard _board;
  final List<({SorobanBoard board, int activeRow})> _history = [];
  final Map<int, SorobanBoard> _rowCheckpoints = {};
  int _streak = 0;
  int _wrongTick = 0;
  bool _showHint = false;
  bool _solvedFlash = false;
  bool _initialized = false;
  Timer? _autoCheckTimer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _generateNew();
      _initialized = true;
    }
  }

  @override
  void dispose() {
    _autoCheckTimer?.cancel();
    super.dispose();
  }

  void _generateNew() {
    _autoCheckTimer?.cancel();
    final controller = AppScope.of(context);
    final cfg = controller.relaxConfig;
    final md = controller.relaxMultDivConfig;
    if (_operation == SorobanOperation.verticalChain) {
      _problem = _ruleEngine.generateRuleProblem(
        cfg,
        maxRods: kMaxSorobanRods,
        requireTargetRuleHit: cfg.ruleMode != SorobanRuleMode.allRules &&
            cfg.ruleMode != SorobanRuleMode.directOnly,
      );
    } else if (_operation == SorobanOperation.multiplication1Digit ||
        _operation == SorobanOperation.multiplication2Digit) {
      _problem = _generator.generateCustomMultiplication(
        firstDigits: md.multFirstDigits,
        secondDigits: md.multSecondDigits,
        rodCount: kMaxSorobanRods,
      );
    } else if (_operation == SorobanOperation.division) {
      _problem = _generator.generateCustomDivision(
        dividendDigits: md.divDividendDigits,
        divisorDigits: md.divDivisorDigits,
        allowDecimals: md.divAllowDecimals,
        rodCount: kMaxSorobanRods,
      );
    } else {
      _problem = _generator.generate(
        operation: _operation,
        difficulty: cfg.approximateDifficulty,
        rowCount: cfg.rowCount.clamp(2, 15),
        rodCount: kMaxSorobanRods,
      );
    }
    _board = SorobanBoard.empty(rodCount: _problem.requiredRods);
    _activeRowIndex = 0;
    _history.clear();
    _rowCheckpoints
      ..clear()
      ..[0] = _board;
    _showHint = false;
    _solvedFlash = false;
  }

  void _pushHistory(SorobanBoard board, int activeRow) {
    _history.add((board: board, activeRow: activeRow));
    if (_history.length > _maxHistory) {
      _history.removeAt(0);
    }
  }

  void _undo() {
    if (_history.isEmpty || _solvedFlash) return;
    _autoCheckTimer?.cancel();
    final prev = _history.removeLast();
    AppScope.of(context).feedback.playBeadDown();
    setState(() {
      _board = prev.board;
      _activeRowIndex = prev.activeRow;
    });
  }

  void _handleRowSelected(int idx) {
    if (_solvedFlash) return;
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

  void _nextProblem({bool keepStreak = true}) {
    setState(() {
      if (!keepStreak) _streak = 0;
      _wrongTick = 0;
      _generateNew();
    });
  }

  Future<void> _markSolved() async {
    if (_solvedFlash || !mounted) return;
    _autoCheckTimer?.cancel();
    final controller = AppScope.of(context);
    controller.feedback.playSuccess();
    setState(() {
      _solvedFlash = true;
      _streak++;
    });
    await controller.recordRelaxSolved(
      operation: _problem.operation,
      currentStreak: _streak,
    );
    if (_operation == SorobanOperation.verticalChain) {
      await controller.recordRuleSolved(controller.relaxConfig.ruleMode);
    }
    final reward = await controller.recordZenProblemReward();
    if (!mounted) return;
    if (reward != null && reward.hasRewards) {
      await showStickerGiftDialog(context, reward);
      if (!mounted) return;
      _nextProblem(keepStreak: true);
      return;
    }
    Future<void>.delayed(const Duration(milliseconds: 650), () {
      if (!mounted) return;
      _nextProblem(keepStreak: true);
    });
  }

  void _submitAnswer() {
    if (_solvedFlash) return;
    _autoCheckTimer?.cancel();
    if (_board.value == _problem.answer) {
      _markSolved();
    } else {
      AppScope.of(context).feedback.playError();
      setState(() => _wrongTick++);
    }
  }

  void _onBoardChanged(SorobanBoard next) {
    if (_solvedFlash) return;
    _autoCheckTimer?.cancel();
    final controller = AppScope.of(context);
    final highlightOn = controller.settings.rowHighlightEnabled;
    final confirmBtn = controller.settings.confirmAnswerWithButton;
    final totals = _problem.runningTotals;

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
        setState(() => _board = next);
        if (!confirmBtn) {
          _autoCheckTimer = Timer(const Duration(milliseconds: 420), () {
            if (mounted && _board.value == _problem.answer) {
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

    if (confirmBtn) return;

    if (next.value == _problem.answer) {
      _autoCheckTimer = Timer(const Duration(milliseconds: 420), () {
        if (mounted && _board.value == _problem.answer) {
          _markSolved();
        }
      });
    }
  }

  Future<void> _openConfigSheet() async {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    var draft = controller.relaxConfig;
    var draftMd = controller.relaxMultDivConfig;
    var draftOp = _operation;

    final applied = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final isMult = draftOp == SorobanOperation.multiplication1Digit ||
              draftOp == SorobanOperation.multiplication2Digit;
          final isDiv = draftOp == SorobanOperation.division;
          return DraggableScrollableSheet(
            expand: false,
            initialChildSize: 0.85,
            minChildSize: 0.5,
            maxChildSize: 0.95,
            builder: (ctx, scrollCtrl) {
              return ListView(
                controller: scrollCtrl,
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                children: [
                  Row(
                    children: [
                      const Icon(LucideIcons.slidersHorizontal, size: 19),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          l10n.relaxConfigTitle,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(ctx).pop(true),
                        child: Text(l10n.apply),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    l10n.operations,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  UnifiedOperationSelector(
                    selected: isMult
                        ? SorobanOperation.multiplication1Digit
                        : (isDiv
                            ? SorobanOperation.division
                            : SorobanOperation.verticalChain),
                    onChanged: (op) => setSheetState(() => draftOp = op),
                  ),
                  if (draftOp == SorobanOperation.verticalChain) ...[
                    const SizedBox(height: 14),
                    RuleConfigSection(
                      config: draft,
                      onChanged: (next) => setSheetState(() => draft = next),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      l10n.verticalRows,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _rowOptions.map((r) {
                        return ChoiceChip(
                          label: Text('$r'),
                          selected: draft.rowCount == r,
                          onSelected: (_) => setSheetState(
                            () => draft = draft.copyWith(rowCount: r),
                          ),
                        );
                      }).toList(),
                    ),
                  ] else if (isMult || isDiv) ...[
                    const SizedBox(height: 14),
                    UnifiedMultDivSection(
                      isDivision: isDiv,
                      config: draftMd,
                      decimalsSwitchKey:
                          const Key('relax_div_decimals_switch'),
                      onChanged: (next) =>
                          setSheetState(() => draftMd = next),
                    ),
                  ],
                ],
              );
            },
          );
        },
      ),
    );

    if (applied == true && mounted) {
      await controller.updateRelaxConfig(draft);
      await controller.updateRelaxMultDivConfig(draftMd);
      setState(() => _operation = draftOp);
      _nextProblem(keepStreak: true);
    }
  }

  Widget _miniPill({
    required String label,
    required bool selected,
    required Color primary,
    required ColorScheme cs,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: Material(
        color: selected ? primary.withValues(alpha: 0.16) : cs.surface,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Container(
            height: 24,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: selected ? primary : cs.outlineVariant,
                width: selected ? 1.2 : 0.9,
              ),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                color: selected ? primary : cs.onSurface,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final theme = controller.activeTheme;
    final cs = Theme.of(context).colorScheme;
    final relaxCfg = controller.relaxConfig;
    final questionOnRight =
        controller.settings.questionSide == QuestionSide.right;
    final showSubmit = _problem.verticalTerms.length >= 3 ||
        controller.settings.confirmAnswerWithButton ||
        controller.settings.rowHighlightEnabled;

    return LandscapeGuard(
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 2, 6, 4),
            child: Column(
              children: [
                SizedBox(
                  height: 32,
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
                      const SizedBox(width: 2),
                      Expanded(
                        child: ClipRect(
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.only(right: 4),
                            child: Row(
                              children: [
                                _miniPill(
                                  label:
                                      '${localizedOperationName(l10n, _operation)} • ${relaxCfg.digits}D',
                                  selected: true,
                                  primary: theme.primary,
                                  cs: cs,
                                  onTap: _openConfigSheet,
                                ),
                                if (_operation ==
                                    SorobanOperation.verticalChain)
                                  _miniPill(
                                    label: localizedRuleModeName(
                                      l10n,
                                      relaxCfg.ruleMode,
                                    ),
                                    selected: false,
                                    primary: theme.primary,
                                    cs: cs,
                                    onTap: _openConfigSheet,
                                  ),
                              ],
                            ),
                          ),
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
                      Tooltip(
                        message: Localizations.localeOf(context).languageCode == 'ar'
                            ? 'متبقي ${controller.rewards.zenRemainingForGift} مسائل للهدية القادمة'
                            : '${controller.rewards.zenRemainingForGift} more to next gift',
                        child: Container(
                          key: const Key('zen_gift_progress_pill'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.primary.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: theme.primary.withValues(alpha: 0.35),
                              width: 0.8,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.gift,
                                size: 11.5,
                                color: theme.primary,
                              ),
                              const SizedBox(width: 3),
                              Directionality(
                                textDirection: TextDirection.ltr,
                                child: Text(
                                  '${controller.rewards.zenCorrectProgress}/${StickerRewardsState.zenGiftInterval}',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 10.5,
                                    color: theme.primary,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures(),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        LucideIcons.flame,
                        size: 13,
                        color: theme.primary,
                      ),
                      const SizedBox(width: 1),
                      Text(
                        '$_streak',
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 11.5,
                        ),
                      ),
                      IconButton(
                        key: const Key('relax_config_button'),
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        iconSize: 17,
                        tooltip: l10n.configRulesLabel,
                        icon: const Icon(LucideIcons.slidersHorizontal),
                        onPressed: _openConfigSheet,
                      ),
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        iconSize: 17,
                        tooltip: l10n.hint,
                        icon: Icon(
                          LucideIcons.lightbulb,
                          color: _showHint ? theme.primary : null,
                        ),
                        onPressed: () => setState(() => _showHint = !_showHint),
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
                        tooltip: l10n.skip,
                        icon: const Icon(LucideIcons.skipForward),
                        onPressed: () => _nextProblem(keepStreak: false),
                      ),
                    ],
                  ),
                ),
                if (_wrongTick > 0 && !_solvedFlash) ...[
                  const SizedBox(height: 3),
                  Container(
                    key: const Key('relax_wrong_banner'),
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
                                ? 'إجابتك: ${_board.formattedValue}  •  الإجابة الصحيحة: ${_problem.formattedAnswer}'
                                : 'Your answer: ${_board.formattedValue}  •  Correct: ${_problem.formattedAnswer}',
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
                          key: const Key('relax_watch_walkthrough_button'),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          onPressed: () => Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => SorobanWalkthroughScreen(
                                title: _problem.verticalTerms.length > 2 &&
                                        !_problem.verticalTerms
                                            .any((t) => t.operatorSymbol != null)
                                    ? l10n.rowsShort(
                                        _problem.verticalTerms.length,
                                      )
                                    : _problem.displayExpression,
                                problem: _problem,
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
                        _problem.verticalTerms,
                        rowHighlightEnabled:
                            controller.settings.rowHighlightEnabled,
                        hintText: _showHint ? _problem.hintText : null,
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
                        decimalPlaces: _problem.decimalPlaces,
                        onBeadMovedDirection: (towardBeam) => towardBeam
                            ? controller.feedback.playBeadUp()
                            : controller.feedback.playBeadDown(),
                        onQuickClear: controller.feedback.playSweep,
                        onBoardChanged: _onBoardChanged,
                        maxHeight: abacusMaxH,
                      );

                      final railPane = VerticalQuestionRail(
                        terms: _problem.verticalTerms,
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
                        isSolved: _solvedFlash,
                        subtitle:
                            l10n.rowsShort(_problem.verticalTerms.length),
                        hintText: _showHint ? _problem.hintText : null,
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
