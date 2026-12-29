import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/l10n_helpers.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/rule_config_section.dart';
import 'challenge_play_screen.dart';

/// Rule-driven Challenge Mode setup screen (single focused view powered by
/// shared [RuleConfigSection]: digits `1–7` Fixed/Mixed, rule modes + subsets,
/// rows `2–15`, questions `5–50`, and Open vs Per-Question Countdown Timer).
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
    final ruleCfg = controller.challengeRuleConfig;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.challengeMode),
      ),
      body: AdaptivePageContainer(
        child: ListView(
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
                          onSelected: (_) => controller.updateChallengeRuleConfig(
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
                          onSelected: (_) => controller.updateChallengeRuleConfig(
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
      ),
    );
  }
}
