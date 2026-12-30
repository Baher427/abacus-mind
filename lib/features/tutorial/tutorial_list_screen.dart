import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_curriculum_v10.dart';
import '../../core/theme/brand_palette.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/responsive.dart';
import 'tutorial_lesson_screen.dart';

/// Displays all **12 Chapters / 110 Interactive Animated Lessons** with
/// mandatory sequential unlocking and live per-chapter progress bars.
class TutorialListScreen extends StatelessWidget {
  const TutorialListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final done = controller.completedTutorialSteps;
    final locale = controller.settings.localeCode;
    final cs = Theme.of(context).colorScheme;
    final done110 =
        kAllSorobanLessons.where((l) => done.contains(l.id)).length;
    final overall = done110 / kTotalSorobanLessons110;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.curriculumTitle)),
      body: AdaptivePageContainer(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Card(
              margin: EdgeInsets.zero,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            l10n.curriculumChapters,
                            style: const TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$done110 / $kTotalSorobanLessons110',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: cs.primary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: overall,
                        minHeight: 8,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),
            for (final chapter in kSorobanChapters110) ...[
              _ChapterCard(
                chapter: chapter,
                localeCode: locale,
                completedIds: done,
                initiallyExpanded: chapter.index == 0 ||
                    chapter.lessons.any(
                      (l) =>
                          isLessonUnlocked(l.orderIndex, done) &&
                          !done.contains(l.id),
                    ),
                onOpenLesson: (lesson) {
                  final unlocked = isLessonUnlocked(lesson.orderIndex, done);
                  if (!unlocked) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(l10n.lessonLocked)),
                    );
                    return;
                  }
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => TutorialLessonScreen(lesson: lesson),
                    ),
                  );
                },
              ),
              const SizedBox(height: 10),
            ],
          ],
        ),
      ),
    );
  }
}

class _ChapterCard extends StatelessWidget {
  const _ChapterCard({
    required this.chapter,
    required this.localeCode,
    required this.completedIds,
    required this.initiallyExpanded,
    required this.onOpenLesson,
  });

  final SorobanChapter chapter;
  final String localeCode;
  final Set<String> completedIds;
  final bool initiallyExpanded;
  final ValueChanged<SorobanLesson> onOpenLesson;

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final doneCount =
        chapter.lessons.where((l) => completedIds.contains(l.id)).length;
    final total = chapter.lessons.length;
    final allDone = doneCount == total;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        initiallyExpanded: initiallyExpanded,
        shape: const Border(),
        collapsedShape: const Border(),
        tilePadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        title: Text(
          '${chapter.index + 1}. ${chapter.titleFor(localeCode)}',
          style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              chapter.subtitleFor(localeCode),
              style: TextStyle(fontSize: 11.5, color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 4),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: total == 0 ? 0 : doneCount / total,
                minHeight: 4,
              ),
            ),
          ],
        ),
        trailing: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            color: allDone
                ? (Theme.of(context).brightness == Brightness.dark
                        ? kBrandTeal
                        : kBrandTealDeep)
                    .withValues(alpha: 0.14)
                : cs.primaryContainer.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            '$doneCount/$total',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: allDone
                  ? (Theme.of(context).brightness == Brightness.dark
                      ? kBrandTeal
                      : kBrandTealDeep)
                  : cs.onPrimaryContainer,
            ),
          ),
        ),
        children: [
          for (final lesson in chapter.lessons)
            Builder(
              builder: (context) {
                final isDone = completedIds.contains(lesson.id);
                final unlocked =
                    isLessonUnlocked(lesson.orderIndex, completedIds);
                final saved = controller.lessonSavedProgress(lesson.id);
                final qTarget = controller.settings.lessonQuestionCount;

                return ListTile(
                  key: Key('tutorial_lesson_${lesson.id}'),
                  dense: true,
                  enabled: true,
                  leading: Icon(
                    isDone
                        ? LucideIcons.circleCheck
                        : (unlocked
                            ? LucideIcons.circlePlay
                            : LucideIcons.lock),
                    size: 19,
                    color: isDone
                        ? (Theme.of(context).brightness == Brightness.dark
                            ? kBrandTeal
                            : kBrandTealDeep)
                        : (unlocked
                            ? cs.primary
                            : cs.onSurfaceVariant.withValues(alpha: 0.45)),
                  ),
                  title: Text(
                    '${lesson.orderIndex + 1}. ${lesson.titleFor(localeCode)}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: unlocked
                          ? cs.onSurface
                          : cs.onSurfaceVariant.withValues(alpha: 0.6),
                    ),
                  ),
                  subtitle: Text(
                    !isDone && saved > 0
                        ? '${lesson.formula} • ${l10n.lessonResumeNote(saved, qTarget)}'
                        : lesson.formula,
                    style: TextStyle(
                      fontSize: 11,
                      color: !isDone && saved > 0
                          ? cs.primary
                          : cs.onSurfaceVariant,
                    ),
                  ),
                  trailing: unlocked
                      ? const Icon(LucideIcons.chevronRight, size: 16)
                      : null,
                  onTap: () => onOpenLesson(lesson),
                );
              },
            ),
        ],
      ),
    );
  }
}
