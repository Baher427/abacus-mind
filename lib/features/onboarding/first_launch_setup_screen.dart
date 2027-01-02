import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/constants/app_links.dart';
import '../../core/engine/soroban_board.dart';
import '../../core/persistence/app_storage.dart';
import '../../core/theme/brand_palette.dart';
import '../../core/theme/soroban_theme.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/l10n_helpers.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/soroban_logo.dart';
import '../../shared/widgets/unified_controls.dart';
import '../board/soroban_widget.dart';
import '../info/how_to_use_screen.dart';
import '../info/privacy_safety_screen.dart';
import '../info/terms_of_use_screen.dart';
import '../themes/abacus_studio_screen.dart';

/// Clean **3-step** first-launch onboarding shown once before entering Home:
/// 1. **Welcome** from **المطور: باهر بطرس | الدولة: مصر**.
/// 2. **Mandatory Terms, Privacy & Usage Instructions** + acceptance checkbox.
/// 3. **Customization** (Language, App Theme, Bead Shape, Abacus Colors, and
///    optional Studio Stickers button) → Save & Start → Home.
class FirstLaunchSetupScreen extends StatefulWidget {
  const FirstLaunchSetupScreen({super.key});

  @override
  State<FirstLaunchSetupScreen> createState() => _FirstLaunchSetupScreenState();
}

class _FirstLaunchSetupScreenState extends State<FirstLaunchSetupScreen> {
  static final SorobanBoard _previewBoard =
      SorobanBoard.fromInt(2027, rodCount: 7);

  int _step = 0; // 0 = Welcome, 1 = Legal & Accept, 2 = Customize & Start
  bool _stepInitialized = false;
  bool _acceptedTerms = false;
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
      _step = AppScope.of(context).settings.onboardingStep.clamp(0, 2);
    }
  }

  void _setStep(int next) {
    final safe = next.clamp(0, 2);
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
    // Keep user on Step 3 until they confirm via Save & Start.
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
          _setStep(_step - 1);
        }
      },
      child: Scaffold(
        body: SafeArea(
          child: AdaptivePageContainer(
            maxWidth: rm.contentMaxWidth,
            child: switch (_step) {
              0 => _buildStep1Welcome(context, controller, l10n, cs, rm),
              1 => _buildStep2Legal(context, l10n, cs, rm),
              _ => _buildStep3Customize(
                  context,
                  controller,
                  l10n,
                  cs,
                  rm,
                  theme,
                ),
            },
          ),
        ),
      ),
    );
  }

  Widget _buildHeader({
    required AppLocalizations l10n,
    required ColorScheme cs,
    required int stepNumber,
    required String title,
    required String subtitle,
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
                title,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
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
            '$stepNumber / 3',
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

  /// Step 1: Warm welcome message & clear separate attribution.
  Widget _buildStep1Welcome(
    BuildContext context,
    dynamic controller,
    AppLocalizations l10n,
    ColorScheme cs,
    ResponsiveMetrics rm,
  ) {
    final settings = controller.settings as AppSettings;
    final isAr = settings.localeCode == 'ar';
    return Column(
      key: const Key('onboarding_step_welcome'),
      children: [
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              rm.horizontalPadding,
              18,
              rm.horizontalPadding,
              16,
            ),
            children: [
              _buildHeader(
                l10n: l10n,
                cs: cs,
                stepNumber: 1,
                title: isAr ? 'مرحباً بك في Abacus Mind' : 'Welcome to Abacus Mind',
                subtitle: isAr
                    ? 'بيئة هادئة ومجانية لتعلّم السوروبان الياباني والحساب الذهني'
                    : 'A calm, free space to master Japanese Soroban & mental math',
              ),
              const SizedBox(height: 20),
              Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [kBrandNavyLight, kBrandNavy],
                  ),
                  border: Border.all(
                    color: kBrandGold.withValues(alpha: 0.42),
                  ),
                ),
                child: Column(
                  children: [
                    const AbacusMindLogo(size: 84),
                    const SizedBox(height: 14),
                    const Text(
                      AppLinks.appName,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 24,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _WelcomeChip(
                          icon: LucideIcons.userCheck,
                          label: isAr
                              ? AppLinks.developerLabelAr
                              : AppLinks.developerLabelEn,
                        ),
                        _WelcomeChip(
                          icon: LucideIcons.mapPin,
                          label: isAr
                              ? AppLinks.countryLabelAr
                              : AppLinks.countryLabelEn,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      isAr
                          ? 'تطبيق تعليمي مستقل ومجاني تماماً بدون إعلانات أو اشتراكات. يجمع بين 110 درساً تفاعلياً، ومحرك شرح تفصيلي كلمة بكلمة حتى 15 صفاً والقسمة بدون تقريب، و200 ملصق أصلي داخل ألبوم الجوائز.'
                          : 'An independent, 100% free educational app with zero ads or subscriptions. Includes 110 interactive lessons, word-by-word walkthroughs, non-rounding division, and 200 original reward stickers.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.86),
                        fontSize: 13.5,
                        height: 1.65,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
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
            16,
          ),
          child: UnifiedPrimaryButton(
            buttonKey: const Key('onboarding_welcome_next_button'),
            onPressed: () => _setStep(1),
            icon: LucideIcons.arrowLeft,
            label: isAr ? 'التالي' : 'Next',
          ),
        ),
      ],
    );
  }

  /// Step 2: Mandatory Terms of Use, Privacy & Usage Instructions + checkbox.
  Widget _buildStep2Legal(
    BuildContext context,
    AppLocalizations l10n,
    ColorScheme cs,
    ResponsiveMetrics rm,
  ) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Column(
      key: const Key('onboarding_step_legal'),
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
              _buildHeader(
                l10n: l10n,
                cs: cs,
                stepNumber: 2,
                title: isAr
                    ? 'الشروط والخصوصية ودليل البدء'
                    : 'Terms, Privacy & Quick Guide',
                subtitle: isAr
                    ? 'اقرأ الملخص السريع ووافق للمتابعة'
                    : 'Review the quick summary and accept to continue',
                onBack: () => _setStep(0),
              ),
              const SizedBox(height: 16),
              _LegalSummaryCard(
                icon: LucideIcons.shieldCheck,
                accent: const Color(0xFF10B981),
                title: isAr
                    ? 'خصوصية وأمان كامل للأطفال'
                    : '100% Child-Safe & Private',
                body: isAr
                    ? 'بدون إعلانات، بدون تسجيل دخول، وبدون أي تتبع أو جمع بيانات. جميع تقدمك وملصقاتك محفوظة محلياً على جهازك فقط.'
                    : 'Zero ads, zero sign-in, zero tracking. All progress and stickers stay strictly on your device.',
                actionLabel: isAr ? 'قراءة سياسة الخصوصية' : 'Read Privacy',
                onAction: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PrivacySafetyScreen()),
                ),
              ),
              const SizedBox(height: 10),
              _LegalSummaryCard(
                icon: LucideIcons.scale,
                accent: kBrandGold,
                title: isAr ? 'شروط الاستخدام والملكية' : 'Terms & Ownership',
                body: isAr
                    ? 'التطبيق مجاني للاستخدام التعليمي الشخصي والأسري. جميع الحقوق محفوظة — المطور: باهر بطرس | الدولة: مصر.'
                    : 'Free for personal and educational use. All rights reserved — Developer: Baher Boutros | Country: Egypt.',
                actionLabel: isAr ? 'قراءة الشروط الكاملة' : 'Read Full Terms',
                onAction: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TermsOfUseScreen()),
                ),
              ),
              const SizedBox(height: 10),
              _LegalSummaryCard(
                icon: LucideIcons.compass,
                accent: kBrandTeal,
                title: isAr ? 'إرشادات الاستخدام والجوائز' : 'Guide & Rewards',
                body: isAr
                    ? 'كلما حللت أكثر، كسبت ملصقات أكثر! إكمال 50+ مسألة يمنحك 2 إلى 4 ملصقات عشوائية. التزم بالتدريب للحفاظ على ملصقاتك المكتسبة.'
                    : 'The more you solve, the more stickers you earn! Complete 50+ questions for 2–4 random stickers.',
                actionLabel: isAr ? 'فتح دليل الاستخدام' : 'Open Guide',
                onAction: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const HowToUseScreen()),
                ),
              ),
              const SizedBox(height: 14),
              Material(
                color: _acceptedTerms
                    ? const Color(0xFF10B981).withValues(alpha: 0.12)
                    : cs.surfaceContainerHighest.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(14),
                child: CheckboxListTile(
                  key: const Key('onboarding_accept_terms_checkbox'),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                    side: BorderSide(
                      color: _acceptedTerms
                          ? const Color(0xFF10B981)
                          : cs.outlineVariant,
                    ),
                  ),
                  value: _acceptedTerms,
                  onChanged: (v) => setState(() => _acceptedTerms = v ?? false),
                  controlAffinity: ListTileControlAffinity.leading,
                  title: Text(
                    isAr
                        ? 'أوافق على شروط الاستخدام وسياسة الخصوصية'
                        : 'I agree to the Terms of Use and Privacy Policy',
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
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
            16,
          ),
          child: SizedBox(
            width: double.infinity,
            height: rm.primaryButtonHeight,
            child: FilledButton.icon(
              key: const Key('onboarding_legal_next_button'),
              onPressed: _acceptedTerms ? () => _setStep(2) : null,
              icon: const Icon(LucideIcons.arrowLeft, size: 18),
              label: Text(
                isAr ? 'متابعة للتخصيص' : 'Continue to Customize',
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// Step 3: Customize Abacus appearance, optional Stickers Studio, Save & Start.
  Widget _buildStep3Customize(
    BuildContext context,
    dynamic controller,
    AppLocalizations l10n,
    ColorScheme cs,
    ResponsiveMetrics rm,
    SorobanThemeData theme,
  ) {
    final settings = controller.settings as AppSettings;
    final themes = themesForCategory(_materialFilter);
    final isAr = settings.localeCode == 'ar';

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
              _buildHeader(
                l10n: l10n,
                cs: cs,
                stepNumber: 3,
                title: l10n.onboardingChooseAbacus,
                subtitle: l10n.onboardingStep1Subtitle,
                onBack: () => _setStep(1),
              ),
              const SizedBox(height: 14),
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
                      rm.isTablet ? 250 : (rm.isShortHeight ? 150 : 185),
                ),
              ),
              SizedBox(height: rm.sectionGap),
              UnifiedSettingsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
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
                            onSelected: (_) => controller.setAppThemeMode(mode),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(height: rm.sectionGap),
              UnifiedSettingsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.beadShape,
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
          child: Column(
            children: [
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  key: const Key('onboarding_add_stickers_button'),
                  onPressed: _openStudioForStickers,
                  icon: const Icon(LucideIcons.sparkles, size: 17),
                  label: Text(
                    isAr
                        ? 'إضافة ملصقات من الاستوديو (اختياري)'
                        : 'Add Stickers in Studio (Optional)',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              UnifiedPrimaryButton(
                buttonKey: const Key('onboarding_finish_button'),
                onPressed: _finishOnboarding,
                icon: LucideIcons.check,
                label: l10n.onboardingSkipAndStart,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WelcomeChip extends StatelessWidget {
  const _WelcomeChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: kBrandGold.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: kBrandGold.withValues(alpha: 0.45)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: kBrandGold, size: 13.5),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: kBrandGold,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

class _LegalSummaryCard extends StatelessWidget {
  const _LegalSummaryCard({
    required this.icon,
    required this.accent,
    required this.title,
    required this.body,
    required this.actionLabel,
    required this.onAction,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String body;
  final String actionLabel;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return UnifiedSettingsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: accent, size: 19),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            body,
            style: TextStyle(
              fontSize: 12.5,
              color: cs.onSurfaceVariant,
              height: 1.5,
            ),
          ),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: onAction,
              child: Text(
                actionLabel,
                style: TextStyle(
                  color: accent,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
