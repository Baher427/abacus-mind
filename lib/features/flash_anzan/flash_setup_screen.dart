import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_rule_engine.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/l10n_helpers.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/rule_config_section.dart';
import 'flash_play_screen.dart';

/// Persisted Flash Anzan setup screen with clean M3 controls for:
/// - Digits (`1..7` Millions) & Calculation Rules (`+`/`−` friends)
/// - Numbers per Flash (`3..30`), Speed (`0.15s..3.0s`), Session Type
/// - Animation style (`Fade`, `Fade + Scale`, `Fade + Slide`, `Instant`)
/// - 7 WCAG-verified Number Color Palettes with live miniature stage preview
/// - 5 Sound profiles with instant preview & independent Flash volume slider
class FlashSetupScreen extends StatefulWidget {
  const FlashSetupScreen({super.key, this.isTab = false});

  final bool isTab;

  @override
  State<FlashSetupScreen> createState() => _FlashSetupScreenState();
}

class _FlashSetupScreenState extends State<FlashSetupScreen> {
  static const _countOptions = [3, 5, 7, 10, 12, 15, 20, 25, 30];
  static const _sessionSizeOptions = [5, 10, 15, 20, 30, 50];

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
    final palette = FlashPaletteTokens.forPreset(cfg.colorPreset);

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
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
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
                        Expanded(
                          child: Text(
                            l10n.flashSpeedLabel,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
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
                          child: Text(
                            l10n.sessionEndless,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        for (final c in _sessionSizeOptions)
                          DropdownMenuItem(
                            value: c,
                            child: Text(
                              '${l10n.sessionFixed}: $c',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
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
                    // 7-Palette Color Picker + Live Stage Preview
                    Text(
                      l10n.flashColorLabel,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      key: const Key('flash_color_preview_box'),
                      width: double.infinity,
                      height: 68,
                      decoration: BoxDecoration(
                        color: Color(palette.stageBgArgb),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Color(palette.numberArgb).withValues(alpha: 0.45),
                          width: 1.5,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          '482',
                          style: TextStyle(
                            color: Color(palette.numberArgb),
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: FlashColorPreset.values.map((preset) {
                        final pTokens = FlashPaletteTokens.forPreset(preset);
                        final selected = cfg.colorPreset == preset;
                        return ChoiceChip(
                          key: Key('flash_palette_${preset.name}'),
                          selected: selected,
                          avatar: CircleAvatar(
                            radius: 7,
                            backgroundColor: Color(pTokens.numberArgb),
                          ),
                          label: Text(
                            localizedFlashColorName(l10n, preset),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          onSelected: (_) =>
                              update(cfg.copyWith(colorPreset: preset)),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14),
                    // Animation Style Dropdown
                    DropdownButtonFormField<FlashAnimationStyle>(
                      key: const Key('flash_animation_dropdown'),
                      initialValue: cfg.animationStyle,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: l10n.flashAnimationLabel,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                      ),
                      items: FlashAnimationStyle.values
                          .map(
                            (style) => DropdownMenuItem(
                              value: style,
                              child: Text(
                                localizedFlashAnimationName(l10n, style),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          update(cfg.copyWith(animationStyle: v));
                        }
                      },
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(LucideIcons.sparkles, size: 19),
                      title: Text(l10n.antiConfusionTitle),
                      subtitle: Text(l10n.antiConfusionSubtitle),
                      value: cfg.antiConfusion,
                      onChanged: (v) => update(cfg.copyWith(antiConfusion: v)),
                    ),
                    const Divider(height: 1),
                    const SizedBox(height: 12),
                    // Flash Sound Profile + Preview Button
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<FlashSoundProfile>(
                            key: const Key('flash_sound_profile_dropdown'),
                            initialValue: cfg.soundProfile,
                            isExpanded: true,
                            decoration: InputDecoration(
                              labelText: l10n.flashSoundProfileLabel,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                            ),
                            items: FlashSoundProfile.values
                                .map(
                                  (p) => DropdownMenuItem(
                                    value: p,
                                    child: Text(
                                      localizedFlashSoundName(l10n, p),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                )
                                .toList(),
                            onChanged: (v) {
                              if (v == null) return;
                              update(
                                cfg.copyWith(
                                  soundProfile: v,
                                  tickSound: v != FlashSoundProfile.silent,
                                ),
                              );
                              controller.feedback.previewFlashSound(v.name);
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        IconButton.filledTonal(
                          key: const Key('flash_preview_sound_button'),
                          tooltip: l10n.previewAction,
                          onPressed: () => controller.feedback
                              .previewFlashSound(cfg.soundProfile.name),
                          icon: const Icon(LucideIcons.play, size: 18),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${l10n.flashVolumeLabel} ${(controller.settings.flashVolume * 100).round()}%',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Slider(
                                key: const Key('flash_volume_slider'),
                                value: controller.settings.flashVolume,
                                min: 0.0,
                                max: 1.0,
                                divisions: 20,
                                onChanged: controller.settings.soundEnabled
                                    ? (v) => controller.setFlashVolume(v)
                                    : null,
                                onChangeEnd: controller.settings.soundEnabled
                                    ? (_) => controller.feedback
                                        .previewFlashSound(
                                          cfg.soundProfile.name,
                                        )
                                    : null,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    SwitchListTile(
                      key: const Key('flash_cue_sounds_toggle'),
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(LucideIcons.bell, size: 19),
                      title: Text(l10n.flashCueSoundsTitle),
                      subtitle: Text(l10n.flashCueSoundsSubtitle),
                      value: cfg.cueSoundsEnabled,
                      onChanged: (v) =>
                          update(cfg.copyWith(cueSoundsEnabled: v)),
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
                key: const Key('start_flash_button'),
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
}
