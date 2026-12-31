import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/engine/tutorial_curriculum.dart';
import '../../core/theme/brand_palette.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/soroban_logo.dart';
import '../board/soroban_widget.dart';
import '../challenge/challenge_setup_screen.dart';
import '../free_mode/free_mode_screen.dart';
import '../relax/relax_setup_screen.dart';
import '../solver/custom_problem_solver_screen.dart';
import '../tutorial/tutorial_list_screen.dart';

/// Refined calm home screen with custom SVG [SorobanLogo], crisp [LucideIcons],
/// proportional 7-rod hero board preview, and the 4 core play/learn modes.
/// Customization & Progress utilities moved to the 4-tab bottom bar (V9).
class MainMenuScreen extends StatelessWidget {
  const MainMenuScreen({super.key, this.isTab = false});

  final bool isTab;

  static final SorobanBoard _heroBoard =
      SorobanBoard.fromInt(2026, rodCount: 7);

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
                                child: SorobanWidget(
                                  board: _heroBoard,
                                  theme: theme,
                                  beadShape: controller.settings.beadShape,
                                  interactive: false,
                                  compact: true,
                                  showPlaceValues: false,
                                  showRodDigits: false,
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
  const _StatPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: Colors.white, size: 12.5),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
        ],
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
