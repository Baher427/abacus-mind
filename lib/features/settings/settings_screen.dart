import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/constants/app_links.dart';
import '../../core/persistence/app_storage.dart';
import '../../core/theme/bead_shape.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/l10n_helpers.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/unified_controls.dart';
import '../info/about_mission_screen.dart';
import '../info/how_to_use_screen.dart';
import '../info/info_screen.dart';
import '../info/privacy_safety_screen.dart';
import '../info/terms_of_use_screen.dart';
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

  Future<void> _showWebsiteShareSheet(BuildContext context, bool isAr) async {
    await showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isAr
                  ? 'الموقع الرسمي لتطبيق Abacus Mind'
                  : 'Official Abacus Mind Website',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
            const Directionality(
              textDirection: TextDirection.ltr,
              child: Text(
                AppLinks.baseUrl,
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () {
                Navigator.of(ctx).pop();
                AppLinks.openOfficialUrl(context, AppLinks.homeUrl);
              },
              icon: const Icon(LucideIcons.globe, size: 17),
              label: Text(isAr ? 'زيارة الموقع الرسمي' : 'Open Official Website'),
            ),
            const SizedBox(height: 8),
            FilledButton.tonalIcon(
              onPressed: () {
                Navigator.of(ctx).pop();
                AppLinks.shareOfficialAppLink(context);
              },
              icon: const Icon(LucideIcons.share2, size: 17),
              label: Text(isAr ? 'مشاركة رابط التحميل' : 'Share Download Link'),
            ),
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                await Clipboard.setData(
                  const ClipboardData(text: AppLinks.baseUrl),
                );
                if (ctx.mounted) {
                  Navigator.of(ctx).pop();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isAr ? 'تم نسخ رابط الموقع الرسمي' : 'Link copied',
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(LucideIcons.copy, size: 16),
              label: Text(isAr ? 'نسخ الرابط' : 'Copy Link'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final rm = ResponsiveMetrics.of(context);
    final s = controller.settings;
    final theme = controller.activeTheme;
    final cs = Theme.of(context).colorScheme;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !isTab,
        title: Text(l10n.settings),
      ),
      body: AdaptivePageContainer(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            rm.horizontalPadding,
            4,
            rm.horizontalPadding,
            28,
          ),
          children: [
            // Section 1: Global Appearance (independent from Language & Abacus theme)
            UnifiedSectionHeader(
              icon: LucideIcons.palette,
              title: l10n.settingsSectionAppearance,
            ),
            UnifiedSettingsCard(
              key: const Key('settings_appearance_card'),
              raw: true,
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      rm.cardPadding,
                      12,
                      rm.cardPadding,
                      10,
                    ),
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
                        UnifiedSegmentedControl<AppThemeMode>(
                          controlKey:
                              const Key('settings_theme_mode_selector'),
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
                    padding: EdgeInsets.fromLTRB(
                      rm.cardPadding,
                      12,
                      rm.cardPadding,
                      12,
                    ),
                    child: UnifiedDropdownField<double>(
                      fieldKey: const Key('settings_font_dropdown'),
                      value: _nearestScale(s.uiTextScale),
                      label: l10n.uiFontSizeTitle,
                      helperText: l10n.uiFontSizeSubtitle,
                      prefixIcon: LucideIcons.type,
                      items: [
                        UnifiedDropdownField.textItem(0.9, l10n.fontSmall),
                        UnifiedDropdownField.textItem(1.0, l10n.fontNormal),
                        UnifiedDropdownField.textItem(1.12, l10n.fontLarge),
                        UnifiedDropdownField.textItem(1.24, l10n.fontXLarge),
                      ],
                      onChanged: (v) {
                        if (v != null) controller.setUiTextScale(v);
                      },
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    key: const Key('settings_themes_row'),
                    leading: Icon(LucideIcons.palette, color: cs.primary),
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
            UnifiedSectionHeader(
              icon: LucideIcons.languages,
              title: l10n.settingsSectionLanguage,
            ),
            UnifiedSettingsCard(
              key: const Key('settings_language_card'),
              child: UnifiedDropdownField<String>(
                fieldKey: const Key('settings_language_dropdown'),
                value: s.localeCode,
                label: l10n.language,
                helperText: l10n.languageSeparateNote,
                prefixIcon: LucideIcons.languages,
                items: const ['ar', 'en', 'fr', 'de']
                    .map(
                      (code) => UnifiedDropdownField.textItem(
                        code,
                        languageDisplayName(code),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) controller.setLocale(v);
                },
              ),
            ),

            // Section 3: Practice & Soroban
            UnifiedSectionHeader(
              icon: LucideIcons.grid3x3,
              title: l10n.settingsSectionPractice,
            ),
            UnifiedSettingsCard(
              raw: true,
              child: Column(
                children: [
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      rm.cardPadding,
                      12,
                      rm.cardPadding,
                      12,
                    ),
                    child: UnifiedDropdownField<BeadShape>(
                      fieldKey: const Key('settings_bead_shape_dropdown'),
                      value: s.beadShape,
                      label: l10n.beadShape,
                      prefixIcon: LucideIcons.circleDot,
                      items: BeadShape.values
                          .map(
                            (shape) => UnifiedDropdownField.textItem(
                              shape,
                              localizedBeadShapeName(l10n, shape),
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
                    padding: EdgeInsets.fromLTRB(
                      rm.cardPadding,
                      12,
                      rm.cardPadding,
                      12,
                    ),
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
                        UnifiedSegmentedControl<QuestionSide>(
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
                    padding: EdgeInsets.fromLTRB(
                      rm.cardPadding,
                      12,
                      rm.cardPadding,
                      12,
                    ),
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
                        UnifiedSegmentedControl<int>(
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
            UnifiedSectionHeader(
              icon: LucideIcons.volume2,
              title: l10n.settingsSectionAudio,
            ),
            UnifiedSettingsCard(
              raw: true,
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
                    padding: EdgeInsets.fromLTRB(rm.cardPadding, 0, 12, 6),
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
                        const SizedBox(width: 6),
                        IconButton.filledTonal(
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
                    padding: EdgeInsets.fromLTRB(rm.cardPadding, 0, 12, 8),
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
                        const SizedBox(width: 6),
                        IconButton.filledTonal(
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
                    padding: EdgeInsets.fromLTRB(rm.cardPadding, 0, 12, 10),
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
                        const SizedBox(width: 6),
                        IconButton.filledTonal(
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

            // Section 5: About, Usage & Safety (100% offline pages)
            UnifiedSectionHeader(
              icon: LucideIcons.shieldCheck,
              title: isAr
                  ? 'عن التطبيق، الاستخدام، والأمان'
                  : 'About, Usage & Safety',
            ),
            UnifiedSettingsCard(
              raw: true,
              child: Column(
                children: [
                  ListTile(
                    key: const Key('settings_about_mission_row'),
                    leading: Icon(LucideIcons.heartHandshake,
                        color: cs.primary, size: 20),
                    title: Text(
                      isAr
                          ? 'الرسالة التعليمية وعن المطور'
                          : 'Mission & Developer',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      isAr ? AppLinks.developerAr : AppLinks.developerEn,
                    ),
                    trailing: const Icon(LucideIcons.chevronRight, size: 18),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const AboutMissionScreen(),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    key: const Key('settings_how_to_use_row'),
                    leading: const Icon(LucideIcons.compass, size: 20),
                    title: Text(
                      isAr ? 'دليل الاستخدام السريع' : 'Quick Usage Guide',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      isAr
                          ? 'شرح الأوضاع الحرة والتحدي والهادئ والفلاش والألبوم'
                          : 'Learn every mode, solver & sticker reward',
                    ),
                    trailing: const Icon(LucideIcons.chevronRight, size: 18),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const HowToUseScreen(),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    key: const Key('settings_terms_row'),
                    leading: const Icon(LucideIcons.scale, size: 20),
                    title: Text(
                      isAr ? 'شروط الاستخدام' : 'Terms of Use',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      isAr
                          ? 'المواد 1–7 والترخيص التعليمي المجاني وحقوق الملكية'
                          : 'Articles 1–7, free license & IP rights',
                    ),
                    trailing: const Icon(LucideIcons.chevronRight, size: 18),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const TermsOfUseScreen(),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    key: const Key('settings_privacy_row'),
                    leading: const Icon(LucideIcons.shieldCheck, size: 20),
                    title: Text(
                      isAr
                          ? 'سياسة الخصوصية وحماية الأطفال'
                          : 'Privacy & Child Safety',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      isAr
                          ? 'بدون إعلانات أو تتبّع — بياناتك محلية 100%'
                          : 'Zero ads, zero trackers, 100% local data',
                    ),
                    trailing: const Icon(LucideIcons.chevronRight, size: 18),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const PrivacySafetyScreen(),
                      ),
                    ),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    key: const Key('settings_website_share_row'),
                    leading: const Icon(LucideIcons.globe, size: 20),
                    title: Text(
                      isAr
                          ? 'زيارة الموقع الرسمي ومشاركة رابط التحميل'
                          : 'Visit Official Website & Share Link',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: const Directionality(
                      textDirection: TextDirection.ltr,
                      child: Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Text(AppLinks.baseUrl),
                      ),
                    ),
                    trailing: const Icon(LucideIcons.share2, size: 18),
                    onTap: () => _showWebsiteShareSheet(context, isAr),
                  ),
                ],
              ),
            ),

            // Section 6: Guide & Data
            UnifiedSectionHeader(
              icon: LucideIcons.info,
              title: l10n.settingsSectionGuide,
            ),
            UnifiedSettingsCard(
              raw: true,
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
