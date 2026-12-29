import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/persistence/app_storage.dart';
import '../../core/theme/bead_shape.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/l10n_helpers.dart';
import '../../shared/widgets/responsive.dart';
import '../info/info_screen.dart';
import '../themes/themes_screen.dart';

/// Settings screen with cleanly separated **Appearance**, **Language**,
/// **Practice & Soroban**, **Audio & Haptics**, and **Guide & Data** cards.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, this.isTab = false});

  final bool isTab;

  Future<void> _confirmReset(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.resetProgressTitle),
        content: Text(l10n.resetDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(l10n.reset),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      await AppScope.of(context).resetAllProgress();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(l10n.progressResetDone)),
        );
      }
    }
  }

  Widget _sectionHeader(BuildContext context, String title) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 14, 4, 6),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
          color: cs.primary,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final s = controller.settings;
    final theme = controller.activeTheme;
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !isTab,
        title: Text(l10n.settings),
      ),
      body: AdaptivePageContainer(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            // Section 1: Global Appearance (independent from Language & Abacus theme)
            _sectionHeader(context, l10n.settingsSectionAppearance),
            Card(
              key: const Key('settings_appearance_card'),
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.appThemeModeTitle,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<AppThemeMode>(
                          key: const Key('settings_theme_mode_selector'),
                          segments: [
                            ButtonSegment(
                              value: AppThemeMode.light,
                              icon: const Icon(LucideIcons.sun, size: 15),
                              label: Text(l10n.themeModeLight),
                            ),
                            ButtonSegment(
                              value: AppThemeMode.dark,
                              icon: const Icon(LucideIcons.moon, size: 15),
                              label: Text(l10n.themeModeDark),
                            ),
                            ButtonSegment(
                              value: AppThemeMode.system,
                              icon: const Icon(LucideIcons.smartphone, size: 15),
                              label: Text(l10n.themeModeSystem),
                            ),
                          ],
                          selected: {s.appThemeMode},
                          onSelectionChanged: (sel) =>
                              controller.setAppThemeMode(sel.first),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          l10n.appAccentColorTitle,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: kGlobalAppAccentSwatches.map((hex) {
                            final selected = s.appAccentColorValue == hex;
                            final color = Color(hex);
                            return InkWell(
                              key: Key('accent_swatch_${hex.toRadixString(16)}'),
                              borderRadius: BorderRadius.circular(999),
                              onTap: () => controller.setAppAccentColor(hex),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: selected
                                        ? cs.onSurface
                                        : Colors.transparent,
                                    width: 2.5,
                                  ),
                                ),
                                child: selected
                                    ? const Icon(
                                        LucideIcons.check,
                                        color: Colors.white,
                                        size: 16,
                                      )
                                    : null,
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: DropdownButtonFormField<double>(
                      key: const Key('settings_font_dropdown'),
                      initialValue: _nearestScale(s.uiTextScale),
                      isExpanded: true,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(LucideIcons.type, size: 19),
                        labelText: l10n.uiFontSizeTitle,
                        helperText: l10n.uiFontSizeSubtitle,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      items: [
                        DropdownMenuItem(value: 0.9, child: Text(l10n.fontSmall)),
                        DropdownMenuItem(
                          value: 1.0,
                          child: Text(l10n.fontNormal),
                        ),
                        DropdownMenuItem(
                          value: 1.12,
                          child: Text(l10n.fontLarge),
                        ),
                        DropdownMenuItem(
                          value: 1.24,
                          child: Text(l10n.fontXLarge),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) controller.setUiTextScale(v);
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    key: const Key('settings_themes_row'),
                    leading: Icon(LucideIcons.palette, color: theme.primary),
                    title: Text(
                      l10n.themes,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text('${theme.name} • ${l10n.themesSubtitle}'),
                    trailing: const Icon(LucideIcons.chevronRight, size: 18),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const ThemesScreen(),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Section 2: Language (dedicated & completely separate from Appearance)
            _sectionHeader(context, l10n.settingsSectionLanguage),
            Card(
              key: const Key('settings_language_card'),
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: DropdownButtonFormField<String>(
                  key: const Key('settings_language_dropdown'),
                  initialValue: s.localeCode,
                  isExpanded: true,
                  decoration: InputDecoration(
                    prefixIcon: const Icon(LucideIcons.languages, size: 19),
                    labelText: l10n.language,
                    helperText: l10n.languageSeparateNote,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                  ),
                  items: const ['ar', 'en', 'fr', 'de']
                      .map(
                        (code) => DropdownMenuItem(
                          value: code,
                          child: Text(languageDisplayName(code)),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) controller.setLocale(v);
                  },
                ),
              ),
            ),

            // Section 3: Practice & Soroban
            _sectionHeader(context, l10n.settingsSectionPractice),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: DropdownButtonFormField<BeadShape>(
                      key: const Key('settings_bead_shape_dropdown'),
                      initialValue: s.beadShape,
                      isExpanded: true,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(LucideIcons.circleDot, size: 19),
                        labelText: l10n.beadShape,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                      ),
                      items: BeadShape.values
                          .map(
                            (shape) => DropdownMenuItem(
                              value: shape,
                              child: Text(localizedBeadShapeName(l10n, shape)),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) controller.setBeadShape(v);
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.questionSideTitle,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<QuestionSide>(
                          segments: [
                            ButtonSegment(
                              value: QuestionSide.left,
                              icon: const Icon(LucideIcons.alignLeft, size: 16),
                              label: Text(l10n.questionSideLeft),
                            ),
                            ButtonSegment(
                              value: QuestionSide.right,
                              icon: const Icon(LucideIcons.alignRight, size: 16),
                              label: Text(l10n.questionSideRight),
                            ),
                          ],
                          selected: {s.questionSide},
                          onSelectionChanged: (sel) =>
                              controller.setQuestionSide(sel.first),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    key: const Key('confirm_answer_toggle'),
                    secondary: const Icon(LucideIcons.checkCheck, size: 20),
                    title: Text(l10n.confirmAnswerTitle),
                    subtitle: Text(l10n.confirmAnswerSubtitle),
                    value: s.confirmAnswerWithButton,
                    onChanged: controller.setConfirmAnswerWithButton,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(LucideIcons.scanLine, size: 20),
                    title: Text(l10n.rowHighlightTitle),
                    subtitle: Text(l10n.rowHighlightSubtitle),
                    value: s.rowHighlightEnabled,
                    onChanged: controller.setRowHighlight,
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(LucideIcons.hash, size: 20),
                    title: Text(l10n.readoutTitle),
                    subtitle: Text(l10n.readoutSubtitle),
                    value: s.showNumericReadout,
                    onChanged: (v) => controller
                        .updateSettings(s.copyWith(showNumericReadout: v)),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    secondary: const Icon(LucideIcons.tag, size: 20),
                    title: Text(l10n.placeValuesTitle),
                    subtitle: Text(l10n.placeValuesSubtitle),
                    value: s.showPlaceValues,
                    onChanged: (v) => controller
                        .updateSettings(s.copyWith(showPlaceValues: v)),
                  ),
                  const Divider(height: 1),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.defaultRodsTitle,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          l10n.defaultRodsSubtitle,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 8),
                        SegmentedButton<int>(
                          segments: const [
                            ButtonSegment(value: 7, label: Text('7')),
                            ButtonSegment(value: 9, label: Text('9')),
                            ButtonSegment(value: 11, label: Text('11')),
                            ButtonSegment(value: 13, label: Text('13')),
                          ],
                          selected: {
                            const [7, 9, 11, 13].contains(s.rodCount)
                                ? s.rodCount
                                : 9,
                          },
                          onSelectionChanged: (sel) => controller
                              .updateSettings(s.copyWith(rodCount: sel.first)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Section 4: Audio & Haptics (independent volumes & native intensity)
            _sectionHeader(context, l10n.settingsSectionAudio),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  SwitchListTile(
                    key: const Key('settings_sound_toggle'),
                    secondary: const Icon(LucideIcons.volume2, size: 20),
                    title: Text(l10n.soundTitle),
                    subtitle: Text(l10n.soundSubtitle),
                    value: s.soundEnabled,
                    onChanged: (v) =>
                        controller.updateSettings(s.copyWith(soundEnabled: v)),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 10, 6),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${l10n.beadVolumeLabel} ${(s.beadVolume * 100).round()}%',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Slider(
                                key: const Key('settings_bead_volume_slider'),
                                value: s.beadVolume,
                                min: 0.0,
                                max: 1.0,
                                divisions: 20,
                                onChanged: s.soundEnabled
                                    ? (v) => controller.setBeadVolume(v)
                                    : null,
                                onChangeEnd: s.soundEnabled
                                    ? (_) =>
                                        controller.feedback.previewBeadSound()
                                    : null,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          key: const Key('settings_preview_bead_sound'),
                          tooltip: l10n.previewAction,
                          onPressed: s.soundEnabled
                              ? () => controller.feedback.previewBeadSound()
                              : null,
                          icon: const Icon(LucideIcons.play, size: 18),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 10, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${l10n.flashVolumeLabel} ${(s.flashVolume * 100).round()}%',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Slider(
                                key: const Key('settings_flash_volume_slider'),
                                value: s.flashVolume,
                                min: 0.0,
                                max: 1.0,
                                divisions: 20,
                                onChanged: s.soundEnabled
                                    ? (v) => controller.setFlashVolume(v)
                                    : null,
                                onChangeEnd: s.soundEnabled
                                    ? (_) => controller.feedback
                                        .previewFlashSound(
                                          controller
                                              .flashConfig.soundProfile.name,
                                        )
                                    : null,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          key: const Key('settings_preview_flash_sound'),
                          tooltip: l10n.previewAction,
                          onPressed: s.soundEnabled
                              ? () => controller.feedback.previewFlashSound(
                                    controller.flashConfig.soundProfile.name,
                                  )
                              : null,
                          icon: const Icon(LucideIcons.play, size: 18),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    key: const Key('settings_haptics_toggle'),
                    secondary: const Icon(LucideIcons.vibrate, size: 20),
                    title: Text(l10n.hapticsTitle),
                    subtitle: Text(
                      !controller.feedback.hasVibrator
                          ? l10n.hapticsUnsupportedNote
                          : (!controller.feedback.hasAmplitudeControl &&
                                  controller.feedback.capabilitiesLoaded
                              ? l10n.hapticsDurationFallbackNote
                              : l10n.hapticsSubtitle),
                    ),
                    value: s.hapticsEnabled,
                    onChanged: controller.feedback.hasVibrator
                        ? (v) => controller
                            .updateSettings(s.copyWith(hapticsEnabled: v))
                        : null,
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 10, 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${l10n.hapticIntensityLabel} ${(s.hapticIntensity * 100).round()}%',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Slider(
                                key:
                                    const Key('settings_haptic_intensity_slider'),
                                value: s.hapticIntensity.clamp(0.2, 1.0),
                                min: 0.2,
                                max: 1.0,
                                divisions: 8,
                                onChanged: s.hapticsEnabled &&
                                        controller.feedback.hasVibrator
                                    ? (v) => controller.setHapticIntensity(v)
                                    : null,
                                onChangeEnd: s.hapticsEnabled &&
                                        controller.feedback.hasVibrator
                                    ? (_) => controller.feedback.previewHaptic()
                                    : null,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          key: const Key('settings_preview_haptic'),
                          tooltip: l10n.previewAction,
                          onPressed: s.hapticsEnabled &&
                                  controller.feedback.hasVibrator
                              ? () => controller.feedback.previewHaptic()
                              : null,
                          icon: const Icon(LucideIcons.vibrate, size: 18),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            // Section 4: Guide & Data
            _sectionHeader(context, l10n.settingsSectionGuide),
            Card(
              margin: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    key: const Key('settings_info_row'),
                    leading: const Icon(LucideIcons.bookOpen, size: 20),
                    title: Text(
                      l10n.guideAndInfo,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(l10n.guideSubtitle),
                    trailing: const Icon(LucideIcons.chevronRight, size: 18),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const InfoScreen(),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading:
                        Icon(LucideIcons.trash2, color: cs.error, size: 20),
                    title: Text(
                      l10n.resetProgressTitle,
                      style: TextStyle(
                        color: cs.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    subtitle: Text(l10n.resetProgressSubtitle),
                    onTap: () => _confirmReset(context),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static double _nearestScale(double value) {
    const options = [0.9, 1.0, 1.12, 1.24];
    var best = options[1];
    var bestDiff = (value - best).abs();
    for (final opt in options) {
      final diff = (value - opt).abs();
      if (diff < bestDiff) {
        best = opt;
        bestDiff = diff;
      }
    }
    return best;
  }
}
