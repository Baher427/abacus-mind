import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/engine/soroban_problem_generator.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/l10n_helpers.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/rule_config_section.dart';
import '../../shared/widgets/unified_controls.dart';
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
    final rm = ResponsiveMetrics.of(context);
    final ruleCfg = controller.challengeRuleConfig;
    final md = controller.challengeMultDivConfig;
    final isRules = _mode == SorobanOperation.verticalChain;
    final isDiv = _mode == SorobanOperation.division;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.challengeMode)),
      body: AdaptivePageContainer(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            rm.horizontalPadding,
            12,
            rm.horizontalPadding,
            28,
          ),
          children: [
            Padding(
              padding: EdgeInsets.only(bottom: rm.sectionGap),
              child: UnifiedOperationSelector(
                selected: _mode,
                rulesKey: const Key('challenge_mode_rules'),
                multKey: const Key('challenge_mode_mult'),
                divKey: const Key('challenge_mode_div'),
                onChanged: (op) => setState(() => _mode = op),
              ),
            ),
            UnifiedSettingsCard(
              margin: EdgeInsets.only(bottom: rm.sectionGap),
              child: isRules
                  ? RuleConfigSection(
                      config: ruleCfg,
                      onChanged: controller.updateChallengeRuleConfig,
                    )
                  : UnifiedMultDivSection(
                      isDivision: isDiv,
                      config: md,
                      keyPrefix: isDiv ? 'challenge_div' : 'challenge_mult',
                      decimalsSwitchKey:
                          const Key('challenge_div_decimals_switch'),
                      onChanged: controller.updateChallengeMultDivConfig,
                    ),
            ),
            UnifiedSettingsCard(
              margin: EdgeInsets.only(bottom: rm.sectionGap + 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isRules) ...[
                    UnifiedStepperSlider(
                      minusKey: const Key('challenge_rows_minus'),
                      plusKey: const Key('challenge_rows_plus'),
                      sliderKey: const Key('challenge_rows_slider'),
                      icon: LucideIcons.listOrdered,
                      label: l10n.verticalRows,
                      valueLabel: '${ruleCfg.rowCount.clamp(2, 15)}',
                      value: ruleCfg.rowCount.clamp(2, 15),
                      min: 2,
                      max: 15,
                      onChanged: (r) => controller.updateChallengeRuleConfig(
                        ruleCfg.copyWith(rowCount: r),
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],
                  UnifiedStepperSlider(
                    minusKey: const Key('challenge_questions_minus'),
                    plusKey: const Key('challenge_questions_plus'),
                    sliderKey: const Key('challenge_questions_slider'),
                    icon: LucideIcons.hash,
                    label: l10n.numQuestions,
                    valueLabel: '${ruleCfg.questionCount.clamp(10, 100)}',
                    value: ruleCfg.questionCount.clamp(10, 100),
                    min: 10,
                    max: 100,
                    onChanged: (c) => controller.updateChallengeRuleConfig(
                      ruleCfg.copyWith(questionCount: c),
                    ),
                  ),
                  if (ruleCfg.questionCount >= 50) ...[
                    const SizedBox(height: 8),
                    Container(
                      key: const Key('challenge_big_reward_badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFD9A942).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFD9A942).withValues(alpha: 0.65),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            LucideIcons.sparkles,
                            size: 16,
                            color: Color(0xFFD9A942),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              Localizations.localeOf(context).languageCode ==
                                      'ar'
                                  ? 'مكافأة كبرى! إكمال 50+ مسألة يمنحك 2 إلى 4 ملصقات عشوائية دفعة واحدة!'
                                  : 'Big Reward! Finish 50+ questions for 2–4 random stickers!',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFFD9A942),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Text(
                    l10n.timerModeLabel,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  UnifiedSegmentedControl<bool>(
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
                      runSpacing: 6,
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
            UnifiedPrimaryButton(
              buttonKey: const Key('start_rule_challenge_button'),
              onPressed: () => _startChallenge(l10n),
              icon: LucideIcons.play,
              label: l10n.startCustomChallenge,
            ),
          ],
        ),
      ),
    );
  }
}
