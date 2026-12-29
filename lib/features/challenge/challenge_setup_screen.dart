import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/engine/soroban_problem_generator.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/l10n_helpers.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/rule_config_section.dart';
import 'challenge_play_screen.dart';

/// Challenge Mode hub:
/// - **Custom** tab (powered by shared [RuleConfigSection]: digits `1–6`
///   Fixed/Mixed, rule modes + subsets, rows `2–15`, questions `5–50`,
///   and Open vs Per-Question Countdown Timer).
/// - **Standard** tab (10-question preset sprints with saved records,
///   including `×1`, `×2`, and `÷`).
class ChallengeSetupScreen extends StatefulWidget {
  const ChallengeSetupScreen({super.key});

  @override
  State<ChallengeSetupScreen> createState() => _ChallengeSetupScreenState();
}

class _ChallengeSetupScreenState extends State<ChallengeSetupScreen> {
  static const _rowOptions = [2, 3, 5, 7, 10, 12, 15];
  static const _countOptions = [5, 10, 15, 20, 30, 50];
  static const _timerOptions = [10, 20, 30, 45, 60];

  bool _perQuestionTimer = false;
  int _secondsPerQuestion = 30;

  static const _standardOps = [
    SorobanOperation.verticalChain,
    SorobanOperation.addition,
    SorobanOperation.subtraction,
    SorobanOperation.multiplication1Digit,
    SorobanOperation.multiplication2Digit,
    SorobanOperation.division,
  ];

  void _startStandard(
    AppLocalizations l10n,
    SorobanOperation op,
    Difficulty diff,
  ) {
    final rows = op == SorobanOperation.verticalChain
        ? (diff == Difficulty.easy ? 5 : (diff == Difficulty.medium ? 10 : 15))
        : 2;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChallengePlayScreen(
          title:
              '${localizedOperationName(l10n, op)} • ${localizedDifficultyName(l10n, diff)}',
          operations: [op],
          standardOperation: op,
          difficulty: diff,
          questionCount: 10,
          rowCount: rows,
        ),
      ),
    );
  }

  void _startRuleChallenge(AppLocalizations l10n) {
    final cfg = AppScope.of(context).challengeRuleConfig;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ChallengePlayScreen(
          title:
              '${localizedRuleModeName(l10n, cfg.ruleMode)} • ${cfg.digits}D',
          operations: const [SorobanOperation.verticalChain],
          standardOperation: null,
          difficulty: cfg.approximateDifficulty,
          questionCount: cfg.questionCount,
          rowCount: cfg.rowCount.clamp(2, 15),
          ruleConfig: cfg,
          perQuestionSeconds: _perQuestionTimer ? _secondsPerQuestion : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final ruleCfg = controller.challengeRuleConfig;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(l10n.challengeMode),
          bottom: TabBar(
            tabs: [
              Tab(text: l10n.customTab),
              Tab(text: l10n.standardTab),
            ],
          ),
        ),
        body: AdaptivePageContainer(
          child: TabBarView(
            children: [
              // Tab 1: Unified Rule-Driven Challenge Builder
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: RuleConfigSection(
                        config: ruleCfg,
                        onChanged: controller.updateChallengeRuleConfig,
                      ),
                    ),
                  ),
                  Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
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
                                selected: ruleCfg.rowCount == r,
                                onSelected: (_) => controller
                                    .updateChallengeRuleConfig(
                                      ruleCfg.copyWith(rowCount: r),
                                    ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            l10n.numQuestions,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: _countOptions.map((c) {
                              return ChoiceChip(
                                label: Text('$c'),
                                selected: ruleCfg.questionCount == c,
                                onSelected: (_) => controller
                                    .updateChallengeRuleConfig(
                                      ruleCfg.copyWith(questionCount: c),
                                    ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            l10n.timerModeLabel,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 8),
                          SegmentedButton<bool>(
                            segments: [
                              ButtonSegment(
                                value: false,
                                label: Text(l10n.timerOpen),
                              ),
                              ButtonSegment(
                                value: true,
                                label: Text(l10n.timerPerQuestion),
                              ),
                            ],
                            selected: {_perQuestionTimer},
                            onSelectionChanged: (sel) =>
                                setState(() => _perQuestionTimer = sel.first),
                          ),
                          if (_perQuestionTimer) ...[
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              children: _timerOptions.map((sec) {
                                return ChoiceChip(
                                  label: Text(l10n.secondsShort(sec)),
                                  selected: _secondsPerQuestion == sec,
                                  onSelected: (_) => setState(
                                    () => _secondsPerQuestion = sec,
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      key: const Key('start_rule_challenge_button'),
                      onPressed: () => _startRuleChallenge(l10n),
                      icon: const Icon(LucideIcons.play, size: 18),
                      label: Text(
                        l10n.startCustomChallenge,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
              // Tab 2: Standard Sprints (with ×1, ×2, ÷)
              ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  for (final op in _standardOps)
                    Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: cs.primaryContainer,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Center(
                                    child: Text(
                                      op.symbol,
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w800,
                                        color: cs.onPrimaryContainer,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    localizedOperationName(l10n, op),
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                if (op == SorobanOperation.verticalChain)
                                  Text(
                                    '5 / 10 / 15',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w700,
                                      color: cs.primary,
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: Difficulty.values.map((diff) {
                                final record =
                                    controller.bestRecordFor(op, diff);
                                return Expanded(
                                  child: Padding(
                                    padding: EdgeInsets.only(
                                      right: diff == Difficulty.hard ? 0 : 8,
                                    ),
                                    child: OutlinedButton(
                                      onPressed: () =>
                                          _startStandard(l10n, op, diff),
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 10,
                                          horizontal: 4,
                                        ),
                                      ),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            localizedDifficultyName(l10n, diff),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                              fontSize: 12.5,
                                            ),
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            record != null
                                                ? '${record.bestCorrect}/${record.totalQuestions} • ${record.bestTimeSeconds}s'
                                                : l10n.bestNone,
                                            style: TextStyle(
                                              fontSize: 10,
                                              color: cs.onSurfaceVariant,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
