import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_rule_engine.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/l10n_helpers.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/rule_config_section.dart';
import 'flash_play_screen.dart';

/// Persisted Flash Anzan setup screen with clean M3 Dropdown menus for:
/// - Digits (`1..7` Millions) & Calculation Rules (`+`/`−` friends)
/// - Numbers per Flash (`3..30`)
/// - Session Type (`Endless` / `Fixed: 5, 10, 15, 20, 30, 50`)
/// - Number Color (`Neon Green`, `Crisp White`, `Warm Gold`)
class FlashSetupScreen extends StatefulWidget {
  const FlashSetupScreen({super.key, this.isTab = false});

  final bool isTab;

  @override
  State<FlashSetupScreen> createState() => _FlashSetupScreenState();
}

class _FlashSetupScreenState extends State<FlashSetupScreen> {
  static const _countOptions = [3, 5, 7, 10, 12, 15, 20, 25, 30];
  static const _sessionSizeOptions = [5, 10, 15, 20, 30, 50];

  void _applyPreset(BuildContext context, FlashSessionConfig next) {
    AppScope.of(context).updateFlashConfig(next);
  }

  void _start(BuildContext context) {
    final config = AppScope.of(context).flashConfig;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FlashPlayScreen(initialConfig: config),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final cfg = controller.flashConfig;
    final rule = cfg.ruleConfig;
    final cs = Theme.of(context).colorScheme;
    final theme = controller.activeTheme;

    void update(FlashSessionConfig next) => controller.updateFlashConfig(next);

    // Session dropdown value: 0 = endless, else fixed count.
    final sessionDropdownValue = cfg.endlessSession ? 0 : rule.questionCount;
    final safeSessionValue =
        (sessionDropdownValue == 0 ||
                _sessionSizeOptions.contains(sessionDropdownValue))
            ? sessionDropdownValue
            : 10;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.isTab,
        title: Text(l10n.flashTitle),
      ),
      body: AdaptivePageContainer(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            // Hero summary card with quick launch
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF090C10),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: _previewColor(cfg.colorPreset).withValues(alpha: 0.45),
                ),
              ),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxWidth < 330;
                  final info = Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _previewColor(cfg.colorPreset)
                              .withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(
                          LucideIcons.zap,
                          color: _previewColor(cfg.colorPreset),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${rule.rowCount} × ${localizedPlaceDigitsLabel(l10n, rule.digits)}',
                              style: TextStyle(
                                color: _previewColor(cfg.colorPreset),
                                fontSize: 15.5,
                                fontWeight: FontWeight.w900,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              '${(cfg.speedMs / 1000).toStringAsFixed(2)}s • ${localizedRuleModeName(l10n, rule.ruleMode)}',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.78),
                                fontSize: 12,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                  final btn = FilledButton.icon(
                    key: const Key('start_flash_button'),
                    style: FilledButton.styleFrom(
                      backgroundColor: _previewColor(cfg.colorPreset),
                      foregroundColor: Colors.black,
                    ),
                    onPressed: () => _start(context),
                    icon: const Icon(LucideIcons.play, size: 16),
                    label: Text(
                      l10n.startFlash.split(' ').first,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  );
                  if (compact) {
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [info, const SizedBox(height: 10), btn],
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: info),
                      const SizedBox(width: 8),
                      btn,
                    ],
                  );
                },
              ),
            ),

            const SizedBox(height: 14),
            Text(
              l10n.flashPresets,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: cs.primary,
              ),
            ),
            const SizedBox(height: 8),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _PresetChip(
                    label: l10n.presetBeginner,
                    sub: '1D • 5 • 1.2s',
                    color: const Color(0xFF2E7D32),
                    onTap: () => _applyPreset(
                      context,
                      cfg.copyWith(
                        speedMs: 1200,
                        ruleConfig: rule.copyWith(
                          digits: 1,
                          mixedDigits: false,
                          rowCount: 5,
                          allowSubtraction: false,
                          ruleMode: SorobanRuleMode.directOnly,
                        ),
                      ),
                    ),
                  ),
                  _PresetChip(
                    label: l10n.presetIntermediate,
                    sub: '1D • 8 • 0.8s',
                    color: theme.primary,
                    onTap: () => _applyPreset(
                      context,
                      cfg.copyWith(
                        speedMs: 800,
                        ruleConfig: rule.copyWith(
                          digits: 1,
                          mixedDigits: false,
                          rowCount: 8,
                          allowSubtraction: true,
                          ruleMode: SorobanRuleMode.smallFriends5,
                        ),
                      ),
                    ),
                  ),
                  _PresetChip(
                    label: l10n.presetPro,
                    sub: '2D • 10 • 0.6s',
                    color: const Color(0xFFC65D1B),
                    onTap: () => _applyPreset(
                      context,
                      cfg.copyWith(
                        speedMs: 600,
                        ruleConfig: rule.copyWith(
                          digits: 2,
                          mixedDigits: false,
                          rowCount: 10,
                          allowSubtraction: true,
                          ruleMode: SorobanRuleMode.bigFriends10,
                        ),
                      ),
                    ),
                  ),
                  _PresetChip(
                    label: l10n.presetMaster,
                    sub: '3D • 15 • 0.35s',
                    color: const Color(0xFF6A1B9A),
                    onTap: () => _applyPreset(
                      context,
                      cfg.copyWith(
                        speedMs: 350,
                        ruleConfig: rule.copyWith(
                          digits: 3,
                          mixedDigits: false,
                          rowCount: 15,
                          allowSubtraction: true,
                          ruleMode: SorobanRuleMode.allRules,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: RuleConfigSection(
                  config: rule,
                  onChanged: (nextRule) =>
                      update(cfg.copyWith(ruleConfig: nextRule)),
                ),
              ),
            ),

            const SizedBox(height: 12),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Count per flash dropdown
                    DropdownButtonFormField<int>(
                      key: const Key('flash_count_dropdown'),
                      initialValue: _countOptions.contains(rule.rowCount)
                          ? rule.rowCount
                          : 5,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.flashCountLabel,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      items: _countOptions
                          .map(
                            (c) => DropdownMenuItem(
                              value: c,
                              child: Text('$c'),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          update(
                            cfg.copyWith(ruleConfig: rule.copyWith(rowCount: v)),
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 14),
                    // Speed slider (0.15s .. 3.0s)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          l10n.flashSpeedLabel,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          l10n.flashSpeedValue(
                            (cfg.speedMs / 1000).toStringAsFixed(2),
                          ),
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w900,
                            color: cs.primary,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ],
                    ),
                    Slider(
                      min: 150,
                      max: 3000,
                      divisions: 57,
                      value: cfg.speedMs.toDouble().clamp(150, 3000),
                      label: '${(cfg.speedMs / 1000).toStringAsFixed(2)}s',
                      onChanged: (v) => update(
                        cfg.copyWith(speedMs: (v / 50).round() * 50),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Session Type Dropdown (Endless / Fixed set)
                    DropdownButtonFormField<int>(
                      key: const Key('flash_session_dropdown'),
                      initialValue: safeSessionValue,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.sessionTypeLabel,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      items: [
                        DropdownMenuItem(
                          value: 0,
                          child: Text(l10n.sessionEndless),
                        ),
                        for (final c in _sessionSizeOptions)
                          DropdownMenuItem(
                            value: c,
                            child: Text('${l10n.sessionFixed}: $c'),
                          ),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        if (v == 0) {
                          update(cfg.copyWith(endlessSession: true));
                        } else {
                          update(
                            cfg.copyWith(
                              endlessSession: false,
                              ruleConfig: rule.copyWith(questionCount: v),
                            ),
                          );
                        }
                      },
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.flashInputLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<FlashInputMode>(
                      segments: [
                        ButtonSegment(
                          value: FlashInputMode.keypad,
                          icon: const Icon(LucideIcons.keyboard, size: 16),
                          label: Text(
                            l10n.inputKeypad,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ButtonSegment(
                          value: FlashInputMode.soroban,
                          icon: const Icon(LucideIcons.grid3x3, size: 16),
                          label: Text(
                            l10n.inputSoroban,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      selected: {cfg.inputMode},
                      onSelectionChanged: (sel) =>
                          update(cfg.copyWith(inputMode: sel.first)),
                    ),
                    const SizedBox(height: 14),
                    // Number Color Dropdown
                    DropdownButtonFormField<FlashColorPreset>(
                      key: const Key('flash_color_dropdown'),
                      initialValue: cfg.colorPreset,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.flashColorLabel,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      items: FlashColorPreset.values.map((preset) {
                        return DropdownMenuItem(
                          value: preset,
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 7,
                                backgroundColor: _previewColor(preset),
                              ),
                              const SizedBox(width: 10),
                              Text(localizedFlashColorName(l10n, preset)),
                            ],
                          ),
                        );
                      }).toList(),
                      onChanged: (v) {
                        if (v != null) update(cfg.copyWith(colorPreset: v));
                      },
                    ),
                    const SizedBox(height: 8),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(LucideIcons.sparkles, size: 19),
                      title: Text(l10n.antiConfusionTitle),
                      subtitle: Text(l10n.antiConfusionSubtitle),
                      value: cfg.antiConfusion,
                      onChanged: (v) => update(cfg.copyWith(antiConfusion: v)),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(LucideIcons.volume2, size: 19),
                      title: Text(l10n.flashTickTitle),
                      subtitle: Text(l10n.flashTickSubtitle),
                      value: cfg.tickSound,
                      onChanged: (v) => update(cfg.copyWith(tickSound: v)),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: FilledButton.icon(
                onPressed: () => _start(context),
                icon: const Icon(LucideIcons.zap, size: 18),
                label: Text(
                  l10n.startFlash,
                  style: const TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static Color _previewColor(FlashColorPreset preset) {
    switch (preset) {
      case FlashColorPreset.neonGreen:
        return const Color(0xFF4ADE80);
      case FlashColorPreset.crispWhite:
        return const Color(0xFFF8FAFC);
      case FlashColorPreset.warmGold:
        return const Color(0xFFFACC15);
    }
  }
}

class _PresetChip extends StatelessWidget {
  const _PresetChip({
    required this.label,
    required this.sub,
    required this.color,
    required this.onTap,
  });

  final String label;
  final String sub;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ActionChip(
        avatar: CircleAvatar(radius: 5, backgroundColor: color),
        label: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
            Text(
              sub,
              style: TextStyle(
                fontSize: 10,
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
        onPressed: onTap,
      ),
    );
  }
}
