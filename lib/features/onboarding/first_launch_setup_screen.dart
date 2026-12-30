import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/persistence/app_storage.dart';
import '../../core/theme/soroban_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/l10n_helpers.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/soroban_logo.dart';
import '../../shared/widgets/unified_controls.dart';
import '../board/soroban_widget.dart';
import '../themes/abacus_studio_screen.dart';

/// Clean 2-step first-launch setup wizard shown once before entering Home:
/// 1. Pick language, app theme, bead shape & Abacus color/material with a live board.
/// 2. Optional stickers step: open Studio directly on Stickers (`openStickersTabOnStart: true`)
///    or skip and enter Home immediately.
class FirstLaunchSetupScreen extends StatefulWidget {
  const FirstLaunchSetupScreen({super.key});

  @override
  State<FirstLaunchSetupScreen> createState() => _FirstLaunchSetupScreenState();
}

class _FirstLaunchSetupScreenState extends State<FirstLaunchSetupScreen> {
  static final SorobanBoard _previewBoard =
      SorobanBoard.fromInt(2026, rodCount: 7);

  int _step = 0; // 0 = Abacus style & colors, 1 = Stickers & Save/Start
  bool _stepInitialized = false;
  MaterialCategory _materialFilter = MaterialCategory.wood;

  static const _locales = [
    ('ar', 'العربية'),
    ('en', 'English'),
    ('fr', 'Français'),
    ('de', 'Deutsch'),
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_stepInitialized) {
      _stepInitialized = true;
      _step = AppScope.of(context).settings.onboardingStep.clamp(0, 1);
    }
  }

  void _setStep(int next) {
    final safe = next.clamp(0, 1);
    setState(() => _step = safe);
    AppScope.of(context).setOnboardingStep(safe);
  }

  Future<void> _openStudioForStickers() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const AbacusStudioScreen(
          openStickersTabOnStart: true,
        ),
      ),
    );
    // Explicitly stay on Step 2 after returning so user previews their setup
    // and confirms via the "Save & Start" button before entering Home.
    if (!mounted) return;
    setState(() {});
  }

  Future<void> _finishOnboarding() async {
    await AppScope.of(context).completeOnboarding();
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final rm = ResponsiveMetrics.of(context);
    final theme = controller.activeTheme;

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _step > 0) {
          _setStep(0);
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: AdaptivePageContainer(
            maxWidth: rm.contentMaxWidth,
            child: _step == 0
                ? _buildStep1(context, controller, l10n, cs, rm, theme)
                : _buildStep2(context, controller, l10n, cs, rm, theme),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader({
    required AppLocalizations l10n,
    required ColorScheme cs,
    required int stepNumber,
    VoidCallback? onBack,
  }) {
    return Row(
      children: [
        if (onBack != null)
          IconButton(
            onPressed: onBack,
            icon: const BackButtonIcon(),
            tooltip: l10n.prev,
          )
        else
          AbacusMindLogo(
            size: ResponsiveMetrics.of(context).isVeryCompact ? 38 : 46,
          ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                stepNumber == 1
                    ? l10n.onboardingWelcomeTitle
                    : l10n.onboardingStickersTitle,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                stepNumber == 1
                    ? l10n.onboardingStep1Subtitle
                    : l10n.onboardingStickersBody,
                style: TextStyle(
                  fontSize: 12.5,
                  color: cs.onSurfaceVariant,
                  height: 1.35,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: cs.primaryContainer,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '$stepNumber / 2',
            style: TextStyle(
              color: cs.onPrimaryContainer,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStep1(
    BuildContext context,
    dynamic controller,
    AppLocalizations l10n,
    ColorScheme cs,
    ResponsiveMetrics rm,
    SorobanThemeData theme,
  ) {
    final settings = controller.settings as AppSettings;
    final themes = themesForCategory(_materialFilter);

    return Column(
      key: const Key('onboarding_step_abacus'),
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              rm.horizontalPadding,
              14,
              rm.horizontalPadding,
              16,
            ),
            children: [
              _buildHeader(l10n: l10n, cs: cs, stepNumber: 1),
              const SizedBox(height: 14),
              // Live Abacus preview
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: theme.effectiveBoardSurfaceColor,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: 0.6),
                  ),
                ),
                child: SorobanWidget(
                  board: _previewBoard,
                  theme: theme,
                  beadShape: settings.beadShape,
                  showPlaceValues: true,
                  showRodDigits: true,
                  onBeadMovedDirection: (towardBeam) => towardBeam
                      ? controller.feedback.playBeadUp()
                      : controller.feedback.playBeadDown(),
                  maxHeight:
                      rm.isTablet ? 260 : (rm.isShortHeight ? 155 : 195),
                ),
              ),
              SizedBox(height: rm.sectionGap),
              // Language quick selector
              UnifiedSettingsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.settingsSectionLanguage,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _locales.map((entry) {
                        final (code, label) = entry;
                        return ChoiceChip(
                          key: Key('onboarding_lang_$code'),
                          label: Text(label),
                          selected: settings.localeCode == code,
                          onSelected: (_) => controller.setLocale(code),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      l10n.appThemeModeTitle,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final mode in AppThemeMode.values)
                          ChoiceChip(
                            key: Key('onboarding_theme_${mode.name}'),
                            label: Text(
                              switch (mode) {
                                AppThemeMode.light => l10n.themeModeLight,
                                AppThemeMode.dark => l10n.themeModeDark,
                                AppThemeMode.system => l10n.themeModeSystem,
                              },
                            ),
                            selected: settings.appThemeMode == mode,
                            onSelected: (_) =>
                                controller.setAppThemeMode(mode),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: rm.sectionGap),
              // Bead shape & Abacus themes
              UnifiedSettingsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.onboardingChooseAbacus,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: BeadShape.values.map((shape) {
                        return ChoiceChip(
                          key: Key('onboarding_bead_${shape.name}'),
                          label: Text(localizedBeadShapeName(l10n, shape)),
                          selected: settings.beadShape == shape,
                          onSelected: (_) => controller.setBeadShape(shape),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 12),
                    UnifiedSegmentedControl<MaterialCategory>(
                      segments: [
                        ButtonSegment(
                          value: MaterialCategory.wood,
                          label: Text(
                            l10n.sectionWood,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ButtonSegment(
                          value: MaterialCategory.glass,
                          label: Text(
                            l10n.sectionGlass,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        ButtonSegment(
                          value: MaterialCategory.ceramic,
                          label: Text(
                            l10n.sectionCeramic,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      selected: {_materialFilter},
                      onSelectionChanged: (sel) =>
                          setState(() => _materialFilter = sel.first),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: (82 * rm.textScale).clamp(82, 102),
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: themes.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, idx) {
                          final t = themes[idx];
                          final selected = settings.themeId == t.id;
                          return InkWell(
                            key: Key('onboarding_abacus_theme_${t.id}'),
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => controller.setTheme(t.id),
                            child: Container(
                              width: rm.isVeryCompact ? 114 : 126,
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(14),
                                gradient: LinearGradient(
                                  colors: [t.frameInner, t.frameOuter],
                                ),
                                border: Border.all(
                                  color: selected
                                      ? cs.primary
                                      : Colors.white.withValues(alpha: 0.25),
                                  width: selected ? 2.5 : 1.0,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      CircleAvatar(
                                        radius: 7,
                                        backgroundColor: t.activeHeavenBead,
                                      ),
                                      const SizedBox(width: 4),
                                      CircleAvatar(
                                        radius: 7,
                                        backgroundColor: t.activeEarthBead,
                                      ),
                                      const Spacer(),
                                      if (selected)
                                        const Icon(
                                          LucideIcons.circleCheck,
                                          size: 16,
                                          color: Colors.white,
                                        ),
                                    ],
                                  ),
                                  Text(
                                    t.name,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            rm.horizontalPadding,
            8,
            rm.horizontalPadding,
            14,
          ),
          child: UnifiedPrimaryButton(
            buttonKey: const Key('onboarding_next_button'),
            onPressed: () => _setStep(1),
            icon: LucideIcons.arrowLeft,
            label: l10n.onboardingNext,
          ),
        ),
      ],
    );
  }

  Widget _buildStep2(
    BuildContext context,
    dynamic controller,
    AppLocalizations l10n,
    ColorScheme cs,
    ResponsiveMetrics rm,
    SorobanThemeData theme,
  ) {
    final settings = controller.settings as AppSettings;

    return Padding(
      key: const Key('onboarding_step_stickers'),
      padding: EdgeInsets.fromLTRB(
        rm.horizontalPadding,
        14,
        rm.horizontalPadding,
        18,
      ),
      child: Column(
        children: [
          _buildHeader(
            l10n: l10n,
            cs: cs,
            stepNumber: 2,
            onBack: () => _setStep(0),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: theme.effectiveBoardSurfaceColor,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: cs.outlineVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  child: SorobanWidget(
                    board: _previewBoard,
                    theme: theme,
                    beadShape: settings.beadShape,
                    showPlaceValues: true,
                    showRodDigits: true,
                    interactive: false,
                    maxHeight:
                        rm.isTablet ? 300 : (rm.isShortHeight ? 165 : 220),
                  ),
                ),
              ),
            ),
          ),
          ConstrainedBox(
            constraints: BoxConstraints(
              minWidth: double.infinity,
              minHeight: rm.primaryButtonHeight - 2,
            ),
            child: OutlinedButton.icon(
              key: const Key('onboarding_add_stickers_button'),
              onPressed: _openStudioForStickers,
              icon: const Icon(LucideIcons.sparkles, size: 18),
              label: Text(
                l10n.onboardingOpenStudioStickers,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          UnifiedPrimaryButton(
            buttonKey: const Key('onboarding_skip_stickers_button'),
            onPressed: _finishOnboarding,
            icon: LucideIcons.check,
            label: l10n.onboardingSkipAndStart,
          ),
        ],
      ),
    );
  }
}
