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

/// Challenge Mode setup screen supporting:
/// - **Add/Sub Rules** (`RuleConfigSection`, 100% enforced per selected rule)
/// - **Custom Multiplication** (`1..5` × `1..5` digits)
/// - **Custom Division** (`1..6` ÷ `1..5` digits + optional terminating decimals)
class ChallengeSetupScreen extends StatefulWidget {
  const ChallengeSetupScreen({super.key});

  @override
  State<ChallengeSetupScreen> createState() => _ChallengeSetupScreenState();
}

class _ChallengeSetupScreenState extends State<ChallengeSetupScreen> {
  static const _rowOptions = [2, 3, 5, 7, 10, 12, 15];
  static const _countOptions = [5, 10, 15, 20, 30, 50];
  static const _timerOptions = [10, 20, 30, 45, 60];

  SorobanOperation _mode = SorobanOperation.verticalChain;
  bool _perQuestionTimer = false;
  int _secondsPerQuestion = 30;

  void _startChallenge(AppLocalizations l10n) {
    final controller = AppScope.of(context);
    final cfg = controller.challengeRuleConfig;
    final md = controller.challengeMultDivConfig;

    if (_mode == SorobanOperation.multiplication1Digit) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChallengePlayScreen(
            title:
                '${l10n.opGroupMultiply} • ${md.multFirstDigits}D × ${md.multSecondDigits}D',
            operations: const [SorobanOperation.multiplication1Digit],
            standardOperation: null,
            difficulty: Difficulty.medium,
            questionCount: cfg.questionCount,
            multDivConfig: md,
            perQuestionSeconds: _perQuestionTimer ? _secondsPerQuestion : null,
          ),
        ),
      );
      return;
    }

    if (_mode == SorobanOperation.division) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => ChallengePlayScreen(
            title:
                '${l10n.opGroupDivide} • ${md.divDividendDigits}D ÷ ${md.divDivisorDigits}D',
            operations: const [SorobanOperation.division],
            standardOperation: null,
            difficulty: Difficulty.medium,
            questionCount: cfg.questionCount,
            multDivConfig: md,
            perQuestionSeconds: _perQuestionTimer ? _secondsPerQuestion : null,
          ),
        ),
      );
      return;
    }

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
    final md = controller.challengeMultDivConfig;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.challengeMode),
      ),
      body: AdaptivePageContainer(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            // Clean 3-mode operation selector
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: SegmentedButton<SorobanOperation>(
                segments: [
                  ButtonSegment(
                    value: SorobanOperation.verticalChain,
                    label: Text(
                      l10n.opGroupAddSubRules,
                      key: const Key('challenge_mode_rules'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment(
                    value: SorobanOperation.multiplication1Digit,
                    label: Text(
                      l10n.opGroupMultiply,
                      key: const Key('challenge_mode_mult'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  ButtonSegment(
                    value: SorobanOperation.division,
                    label: Text(
                      l10n.opGroupDivide,
                      key: const Key('challenge_mode_div'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
                selected: {_mode},
                onSelectionChanged: (sel) =>
                    setState(() => _mode = sel.first),
              ),
            ),

            if (_mode == SorobanOperation.verticalChain)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: RuleConfigSection(
                    config: ruleCfg,
                    onChanged: controller.updateChallengeRuleConfig,
                  ),
                ),
              )
            else if (_mode == SorobanOperation.multiplication1Digit)
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.multFirstDigitsLabel,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (var d = 1; d <= 5; d++)
                            ChoiceChip(
                              key: Key('challenge_mult_d1_$d'),
                              label: Text('$d'),
                              selected: md.multFirstDigits == d,
                              onSelected: (_) =>
                                  controller.updateChallengeMultDivConfig(
                                md.copyWith(multFirstDigits: d),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.multSecondDigitsLabel,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (var d = 1; d <= 5; d++)
                            ChoiceChip(
                              key: Key('challenge_mult_d2_$d'),
                              label: Text('$d'),
                              selected: md.multSecondDigits == d,
                              onSelected: (_) =>
                                  controller.updateChallengeMultDivConfig(
                                md.copyWith(multSecondDigits: d),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              )
            else
              Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.divDividendDigitsLabel,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (var d = 1; d <= 6; d++)
                            ChoiceChip(
                              key: Key('challenge_div_d1_$d'),
                              label: Text('$d'),
                              selected: md.divDividendDigits == d,
                              onSelected: (_) =>
                                  controller.updateChallengeMultDivConfig(
                                md.copyWith(divDividendDigits: d),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        l10n.divDivisorDigitsLabel,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 6,
                        children: [
                          for (var d = 1; d <= 5; d++)
                            ChoiceChip(
                              key: Key('challenge_div_d2_$d'),
                              label: Text('$d'),
                              selected: md.divDivisorDigits == d,
                              onSelected: (_) =>
                                  controller.updateChallengeMultDivConfig(
                                md.copyWith(divDivisorDigits: d),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      SwitchListTile(
                        key: const Key('challenge_div_decimals_switch'),
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.divAllowDecimalsTitle),
                        subtitle: Text(l10n.divAllowDecimalsSubtitle),
                        value: md.divAllowDecimals,
                        onChanged: (v) =>
                            controller.updateChallengeMultDivConfig(
                          md.copyWith(divAllowDecimals: v),
                        ),
                      ),
                    ],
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
                    if (_mode == SorobanOperation.verticalChain) ...[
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
                            onSelected: (_) =>
                                controller.updateChallengeRuleConfig(
                              ruleCfg.copyWith(rowCount: r),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 14),
                    ],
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
                          onSelected: (_) =>
                              controller.updateChallengeRuleConfig(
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
                onPressed: () => _startChallenge(l10n),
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
