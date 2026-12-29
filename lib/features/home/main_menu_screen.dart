import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/achievements_catalog.dart';
import '../../core/engine/soroban_board.dart';
import '../../core/engine/tutorial_curriculum.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/soroban_logo.dart';
import '../board/soroban_widget.dart';
import '../challenge/challenge_setup_screen.dart';
import '../free_mode/free_mode_screen.dart';
import '../relax/relax_mode_screen.dart';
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
    final rm = ResponsiveMetrics.of(context);
    final stats = controller.stats;
    final tutorialDone = controller.completedTutorialSteps.length;
    final achievementsUnlocked = controller.unlockedAchievements.length;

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
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [theme.frameInner, theme.frameOuter],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: theme.frameOuter.withValues(alpha: 0.22),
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
                              const AbacusMindLogo(size: 56),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.appTitle,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: rm.isCompact ? 20 : 23,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.4,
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
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 9,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      LucideIcons.shieldCheck,
                                      color: Colors.white,
                                      size: 13,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      l10n.noAdsBadge,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(
                                maxHeight: 112,
                                maxWidth: 360,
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
                                  maxHeight: 112,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            children: [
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
                                icon: LucideIcons.trophy,
                                label: l10n.statBadges(
                                  achievementsUnlocked,
                                  kAchievementsCatalog.length,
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
                      accent: theme.primary,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const FreeModeScreen(),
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
                      accent: const Color(0xFF2E7D32),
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
                      accent: const Color(0xFFC65D1B),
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
                      accent: const Color(0xFF2C6E91),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const RelaxModeScreen(),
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
