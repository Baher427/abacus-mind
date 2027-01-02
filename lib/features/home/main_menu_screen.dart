import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/tutorial_curriculum.dart';
import '../../core/rewards/sticker_rewards_state.dart';
import '../../core/theme/brand_palette.dart';
import '../../core/theme/stickers_catalog.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/soroban_logo.dart';
import '../challenge/challenge_setup_screen.dart';
import '../free_mode/free_mode_screen.dart';
import '../relax/relax_setup_screen.dart';
import '../rewards/rewards_album_screen.dart';
import '../solver/custom_problem_solver_screen.dart';
import '../tutorial/tutorial_list_screen.dart';
import 'animated_hero_soroban.dart';

/// Refined calm home screen with custom SVG [SorobanLogo], crisp [LucideIcons],
/// gently animated 7-rod hero board (showing equipped stickers), rewards badge,
/// inactivity protection check, and core learning modes.
class MainMenuScreen extends StatefulWidget {
  const MainMenuScreen({
    super.key,
    this.isTab = false,
    this.isTabActive = true,
  });

  final bool isTab;
  final bool isTabActive;

  @override
  State<MainMenuScreen> createState() => _MainMenuScreenState();
}

class _MainMenuScreenState extends State<MainMenuScreen> {
  bool _checkedInactivity = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_checkedInactivity && widget.isTabActive) {
      _checkedInactivity = true;
      WidgetsBinding.instance.addPostFrameCallback((_) => _checkInactivity());
    }
  }

  Future<void> _checkInactivity() async {
    if (!mounted) return;
    final controller = AppScope.of(context);
    final status = await controller.evaluateInactivityStatus();
    if (!mounted || status == InactivityCheckStatus.active) return;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final isReset = status == InactivityCheckStatus.resetAfter7Days;
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        key: Key(
          isReset ? 'inactivity_reset_dialog' : 'inactivity_warning_dialog',
        ),
        backgroundColor: kBrandNavySurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: BorderSide(
            color: (isReset ? const Color(0xFFEF4444) : kBrandGold)
                .withValues(alpha: 0.65),
          ),
        ),
        title: Row(
          children: [
            Icon(
              isReset ? LucideIcons.rotateCcw : LucideIcons.flame,
              color: isReset ? const Color(0xFFEF4444) : kBrandGold,
              size: 22,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isReset
                    ? (isAr
                        ? 'تمت إعادة ضبط الملصقات المكتسبة'
                        : 'Earned Stickers Reset')
                    : (isAr
                        ? 'تدرّب الآن لحماية جوائزك'
                        : 'Practice Now to Protect Rewards'),
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          isReset
              ? (isAr
                  ? 'لقد مرّ 7 أيام أو أكثر بدون تدريب، لذلك أُعيدت الملصقات المكتسبة مع الاحتفاظ بحزمة البداية (10 ملصقات). ابدأ جلسة سريعة اليوم واجمعها من جديد!'
                  : 'It has been 7+ days without practice, so earned stickers were reset while keeping your 10 starter stickers. Start a quick session today!')
              : (isAr
                  ? 'لقد غبت منذ 4 أيام! تدرّب الآن لحماية جوائزك قبل مرور 7 أيام من الانقطاع. كلما حللت أكثر، كسبت ملصقات أكثر!'
                  : 'You have been away for 4+ days! Practice today to protect your unlocked stickers before the 7-day reset.'),
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.85),
            fontSize: 13.5,
            height: 1.6,
          ),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: kBrandGold,
              foregroundColor: kBrandNavy,
            ),
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              isAr ? 'هيا نبدأ!' : "Let's Go!",
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final theme = controller.activeTheme;
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final brandTeal = isDark ? kBrandTeal : kBrandTealDeep;
    final brandGold = isDark ? kBrandGold : kBrandGoldDeep;
    final rm = ResponsiveMetrics.of(context);
    final stats = controller.stats;
    final tutorialDone = controller.completedTutorialSteps.length;
    final stickersUnlocked = controller.rewards.unlockedCount;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      body: SafeArea(
        child: AdaptivePageContainer(
          maxWidth: rm.contentMaxWidth,
          child: CustomScrollView(
            slivers: [
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  rm.horizontalPadding,
                  14,
                  rm.horizontalPadding,
                  12,
                ),
                sliver: SliverList.list(
                  children: [
                    // Calm Hero Banner with Vector SVG emblem & proportional board.
                    Container(
                      padding: EdgeInsets.all(rm.isCompact ? 14 : 18),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [kBrandNavyLight, kBrandNavy],
                        ),
                        border: Border.all(
                          color: kBrandGold.withValues(alpha: 0.30),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: kBrandNavy.withValues(alpha: 0.28),
                            blurRadius: 16,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              AbacusMindLogo(size: rm.isVeryCompact ? 42 : 52),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: AlignmentDirectional.centerStart,
                                      child: Text(
                                        l10n.appTitle,
                                        maxLines: 1,
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: rm.isCompact ? 20 : 23,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.4,
                                        ),
                                      ),
                                    ),
                                    Text(
                                      l10n.appSubtitle,
                                      style: TextStyle(
                                        color:
                                            Colors.white.withValues(alpha: 0.84),
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              if (!rm.isCompact && rm.textScale <= 1.2) ...[
                                const SizedBox(width: 8),
                                _NoAdsPill(label: l10n.noAdsBadge),
                              ],
                            ],
                          ),
                          const SizedBox(height: 12),
                          Center(
                            child: ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight: rm.isTablet
                                    ? 140
                                    : (rm.isCompact ? 94 : 112),
                                maxWidth: rm.isTablet ? 440 : 360,
                              ),
                              child: AspectRatio(
                                aspectRatio: 16 / 6.2,
                                child: AnimatedHeroSoroban(
                                  theme: theme,
                                  beadShape: controller.settings.beadShape,
                                  placedStickers:
                                      controller.settings.placedStickers,
                                  stickerId:
                                      controller.settings.activeStickerId,
                                  stickerPlacement:
                                      controller.settings.stickerPlacement,
                                  stickerOpacity:
                                      controller.settings.stickerOpacity,
                                  isActive: widget.isTabActive,
                                  maxHeight: rm.isTablet
                                      ? 140
                                      : (rm.isCompact ? 94 : 112),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
                              if (rm.isCompact || rm.textScale > 1.2)
                                _NoAdsPill(label: l10n.noAdsBadge),
                              _StatPill(
                                icon: LucideIcons.circleCheck,
                                label:
                                    l10n.statSolved(stats.totalProblemsSolved),
                              ),
                              _StatPill(
                                icon: LucideIcons.graduationCap,
                                label: l10n.statLessons(
                                  tutorialDone,
                                  kTotalTutorialSteps,
                                ),
                              ),
                              _StatPill(
                                key: const Key('home_rewards_pill'),
                                icon: LucideIcons.trophy,
                                accentColor: kBrandGold,
                                label: isAr
                                    ? '$stickersUnlocked/${StickerCatalog.totalCount} ملصق'
                                    : '$stickersUnlocked/${StickerCatalog.totalCount}',
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(
                                    builder: (_) => const RewardsAlbumScreen(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      l10n.playAndLearn,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ModeCard(
                      key: const Key('nav_free_mode'),
                      title: l10n.freeMode,
                      subtitle: l10n.freeModeSubtitle,
                      icon: LucideIcons.grid3x3,
                      accent: cs.primary,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const FreeModeScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ModeCard(
                      key: const Key('nav_custom_solver'),
                      title: Localizations.localeOf(context).languageCode == 'ar'
                          ? 'اشرح أي مسألة'
                          : 'Solve Any Problem',
                      subtitle: Localizations.localeOf(context).languageCode == 'ar'
                          ? 'اكتب حتى 15 رقماً أو ضرباً أو قسمة وشاهد الحل خطوة بخطوة'
                          : 'Enter up to 15 rows, multiply, or divide with step-by-step guide',
                      icon: LucideIcons.sparkles,
                      accent: brandTeal,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const CustomProblemSolverScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ModeCard(
                      key: const Key('nav_tutorial'),
                      title: l10n.tutorial,
                      subtitle: l10n.tutorialSubtitle110(
                        tutorialDone,
                        kTotalTutorialSteps,
                      ),
                      icon: LucideIcons.graduationCap,
                      accent: brandTeal,
                      trailingBadge: tutorialDone >= kTotalTutorialSteps
                          ? l10n.done
                          : '${((tutorialDone / kTotalTutorialSteps) * 100).round()}%',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const TutorialListScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ModeCard(
                      key: const Key('nav_challenge'),
                      title: l10n.challengeMode,
                      subtitle: l10n.challengeModeSubtitle,
                      icon: LucideIcons.timer,
                      accent: brandGold,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const ChallengeSetupScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ModeCard(
                      key: const Key('nav_relax'),
                      title: l10n.relaxMode,
                      subtitle: l10n.relaxModeSubtitle,
                      icon: LucideIcons.leaf,
                      accent: brandTeal,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const RelaxSetupScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                    _ModeCard(
                      key: const Key('nav_rewards_album'),
                      title: isAr
                          ? 'ألبوم الجوائز والملصقات'
                          : 'Rewards & Stickers Album',
                      subtitle: isAr
                          ? 'تم جمع $stickersUnlocked من ${StickerCatalog.totalCount} ملصقاً أصلياً'
                          : '$stickersUnlocked of ${StickerCatalog.totalCount} original stickers collected',
                      icon: LucideIcons.trophy,
                      accent: brandGold,
                      trailingBadge:
                          '$stickersUnlocked/${StickerCatalog.totalCount}',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const RewardsAlbumScreen(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NoAdsPill extends StatelessWidget {
  const _NoAdsPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(LucideIcons.shieldCheck, color: Colors.white, size: 13),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    super.key,
    required this.icon,
    required this.label,
    this.accentColor,
    this.onTap,
  });

  final IconData icon;
  final String label;
  final Color? accentColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final fg = accentColor ?? Colors.white;
    final bg = accentColor != null
        ? accentColor!.withValues(alpha: 0.20)
        : Colors.white.withValues(alpha: 0.14);
    final inner = Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: accentColor != null
            ? Border.all(color: accentColor!.withValues(alpha: 0.45))
            : null,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: fg, size: 12.5),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                color: fg,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
      ),
    );
    if (onTap == null) return inner;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: inner,
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
    this.trailingBadge,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;
  final String? trailingBadge;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.13),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: accent, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: cs.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              if (trailingBadge != null) ...[
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    trailingBadge!,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: accent,
                    ),
                  ),
                ),
              ],
              const SizedBox(width: 4),
              Icon(LucideIcons.chevronRight, size: 18, color: cs.onSurfaceVariant),
            ],
          ),
        ),
      ),
    );
  }
}
