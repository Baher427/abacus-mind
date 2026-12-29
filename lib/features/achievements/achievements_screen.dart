import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/achievements_catalog.dart';
import '../../core/engine/tutorial_curriculum.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/responsive.dart';

/// Displays all 20 achievements and badges with a top Progress Summary card,
/// category filter tabs, live progress bars, and crisp Lucide icons.
class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key, this.isTab = false});

  final bool isTab;

  static IconData _iconFor(String name) {
    switch (name) {
      case 'star':
        return LucideIcons.star;
      case 'school':
        return LucideIcons.graduationCap;
      case 'workspace_premium':
        return LucideIcons.award;
      case 'explore':
        return LucideIcons.compass;
      case 'spa':
        return LucideIcons.leaf;
      case 'flag':
        return LucideIcons.flag;
      case 'trending_up':
        return LucideIcons.trendingUp;
      case 'military_tech':
        return LucideIcons.medal;
      case 'verified':
        return LucideIcons.badgeCheck;
      case 'bolt':
      case 'flash_on':
        return LucideIcons.zap;
      case 'calculate':
        return LucideIcons.calculator;
      case 'palette':
        return LucideIcons.palette;
      case 'visibility':
        return LucideIcons.eye;
      case 'psychology':
        return LucideIcons.brain;
      case 'speed':
        return LucideIcons.gauge;
      case 'auto_awesome':
        return LucideIcons.sparkles;
      case 'check_circle':
        return LucideIcons.circleCheck;
      case 'looks_5':
        return LucideIcons.hand;
      case 'exposure_plus_1':
        return LucideIcons.plusCircle;
      default:
        return LucideIcons.trophy;
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final unlocked = controller.unlockedAchievements;
    final stats = controller.stats;
    final cs = Theme.of(context).colorScheme;
    final theme = controller.activeTheme;

    return DefaultTabController(
      length: 5,
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: !isTab,
          title: Text(
            '${l10n.badges} (${unlocked.length}/${kAchievementsCatalog.length})',
          ),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: l10n.allTab),
              Tab(text: l10n.learningTab),
              Tab(text: l10n.practiceTab),
              Tab(text: l10n.masteryTab),
              Tab(text: l10n.collectionTab),
            ],
          ),
        ),
        body: AdaptivePageContainer(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                child: _ProgressSummaryCard(
                  title: l10n.progressSummaryTitle,
                  solvedLabel: l10n.solvedShortLabel,
                  solvedValue: '${stats.totalProblemsSolved}',
                  lessonsLabel: l10n.lessonsShortLabel,
                  lessonsValue:
                      '${stats.completedTutorialSteps}/$kTotalTutorialSteps',
                  flashLabel: l10n.bestFlashStreakLabel,
                  flashValue: '${stats.bestFlashStreak}',
                  accent: theme.primary,
                  cs: cs,
                ),
              ),
              Expanded(
                child: TabBarView(
                  children: [
                    _buildList(kAchievementsCatalog, unlocked, stats, cs),
                    _buildList(
                      kAchievementsCatalog
                          .where((a) => a.category == AchievementCategory.learning)
                          .toList(),
                      unlocked,
                      stats,
                      cs,
                    ),
                    _buildList(
                      kAchievementsCatalog
                          .where((a) => a.category == AchievementCategory.practice)
                          .toList(),
                      unlocked,
                      stats,
                      cs,
                    ),
                    _buildList(
                      kAchievementsCatalog
                          .where((a) => a.category == AchievementCategory.mastery)
                          .toList(),
                      unlocked,
                      stats,
                      cs,
                    ),
                    _buildList(
                      kAchievementsCatalog
                          .where(
                              (a) => a.category == AchievementCategory.collection)
                          .toList(),
                      unlocked,
                      stats,
                      cs,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList(
    List<AchievementDefinition> items,
    Map<String, String> unlocked,
    PlayerStats stats,
    ColorScheme cs,
  ) {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final def = items[index];
        final isUnlocked = unlocked.containsKey(def.id);
        final currentVal = def.progressOf(stats).clamp(0, def.targetCount);
        final progress = def.normalizedProgress(stats);

        return Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: isUnlocked
                        ? const Color(0xFFD4A017).withValues(alpha: 0.18)
                        : cs.surfaceContainerHighest,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    _iconFor(def.iconName),
                    color: isUnlocked
                        ? const Color(0xFFB8860B)
                        : cs.onSurfaceVariant.withValues(alpha: 0.55),
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              def.title,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (isUnlocked)
                            const Icon(
                              LucideIcons.circleCheck,
                              color: Color(0xFF2E7D32),
                              size: 17,
                            ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        def.description,
                        style: TextStyle(
                          fontSize: 12.5,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(999),
                              child: LinearProgressIndicator(
                                value: progress,
                                minHeight: 6,
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '$currentVal/${def.targetCount}',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _ProgressSummaryCard extends StatelessWidget {
  const _ProgressSummaryCard({
    required this.title,
    required this.solvedLabel,
    required this.solvedValue,
    required this.lessonsLabel,
    required this.lessonsValue,
    required this.flashLabel,
    required this.flashValue,
    required this.accent,
    required this.cs,
  });

  final String title;
  final String solvedLabel;
  final String solvedValue;
  final String lessonsLabel;
  final String lessonsValue;
  final String flashLabel;
  final String flashValue;
  final Color accent;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: accent,
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _SummaryMetric(
                  icon: LucideIcons.circleCheck,
                  label: solvedLabel,
                  value: solvedValue,
                  accent: accent,
                  cs: cs,
                ),
              ),
              Expanded(
                child: _SummaryMetric(
                  icon: LucideIcons.graduationCap,
                  label: lessonsLabel,
                  value: lessonsValue,
                  accent: const Color(0xFF2E7D32),
                  cs: cs,
                ),
              ),
              Expanded(
                child: _SummaryMetric(
                  icon: LucideIcons.zap,
                  label: flashLabel,
                  value: flashValue,
                  accent: const Color(0xFFC65D1B),
                  cs: cs,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SummaryMetric extends StatelessWidget {
  const _SummaryMetric({
    required this.icon,
    required this.label,
    required this.value,
    required this.accent,
    required this.cs,
  });

  final IconData icon;
  final String label;
  final String value;
  final Color accent;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: accent),
              const SizedBox(width: 4),
              Text(
                value,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: cs.onSurface,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(fontSize: 11, color: cs.onSurfaceVariant),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ],
    );
  }
}
