import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/rule_config_section.dart';
import '../../shared/widgets/unified_controls.dart';
import 'relax_mode_screen.dart';

/// Dedicated untimed setup screen shown BEFORE entering [RelaxModeScreen] so
/// learners can pick Rules (with strict per-rule enforcement), Custom Multiply
/// (`1..5 × 1..5`), or Custom Divide (`1..6 ÷ 1..5` + optional decimals) first.
class RelaxSetupScreen extends StatefulWidget {
  const RelaxSetupScreen({super.key});

  @override
  State<RelaxSetupScreen> createState() => _RelaxSetupScreenState();
}

class _RelaxSetupScreenState extends State<RelaxSetupScreen> {
  static const _rowOptions = [2, 3, 5, 7, 10, 12, 15];

  SorobanOperation _mode = SorobanOperation.verticalChain;

  void _start() {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => RelaxModeScreen(initialOperation: _mode),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final rm = ResponsiveMetrics.of(context);
    final relaxCfg = controller.relaxConfig;
    final md = controller.relaxMultDivConfig;
    final isRules = _mode == SorobanOperation.verticalChain;
    final isDiv = _mode == SorobanOperation.division;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.relaxMode)),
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
                rulesKey: const Key('relax_setup_mode_rules'),
                multKey: const Key('relax_setup_mode_mult'),
                divKey: const Key('relax_setup_mode_div'),
                onChanged: (op) => setState(() => _mode = op),
              ),
            ),
            if (isRules) ...[
              UnifiedSettingsCard(
                margin: EdgeInsets.only(bottom: rm.sectionGap),
                child: RuleConfigSection(
                  config: relaxCfg,
                  onChanged: controller.updateRelaxConfig,
                ),
              ),
              UnifiedSettingsCard(
                margin: EdgeInsets.only(bottom: rm.sectionGap + 4),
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
                          selected: relaxCfg.rowCount == r,
                          onSelected: (_) => controller.updateRelaxConfig(
                            relaxCfg.copyWith(rowCount: r),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ] else
              UnifiedSettingsCard(
                margin: EdgeInsets.only(bottom: rm.sectionGap + 4),
                child: UnifiedMultDivSection(
                  isDivision: isDiv,
                  config: md,
                  keyPrefix: isDiv ? 'relax_setup_div' : 'relax_setup_mult',
                  decimalsSwitchKey:
                      const Key('relax_setup_div_decimals_switch'),
                  onChanged: controller.updateRelaxMultDivConfig,
                ),
              ),
            UnifiedPrimaryButton(
              buttonKey: const Key('start_relax_button'),
              onPressed: _start,
              icon: LucideIcons.play,
              label: l10n.startCustomChallenge,
            ),
          ],
        ),
      ),
    );
  }
}
