import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/exam/exam_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/l10n_helpers.dart';
import '../../../shared/widgets/responsive.dart';
import '../../../shared/widgets/unified_controls.dart';
import '../exam_l10n_helpers.dart';
import '../exam_studio_controller.dart';
import 'exam_section_config_sheet.dart';

/// Step 2: Question categories, exact count allocation bar, and section config editor.
class ExamSectionsStep extends StatelessWidget {
  const ExamSectionsStep({super.key, required this.controller});

  final ExamStudioController controller;

  Future<void> _addCategoryDialog(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final picked = await showModalBottomSheet<ExamCategory>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                l10n.examAddSection,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              for (final cat in kSelectableExamCategories)
                ListTile(
                  key: Key('exam_add_cat_${cat.name}'),
                  leading: Icon(_catIcon(cat)),
                  title: Text(
                    examCategoryLabel(l10n, cat),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  onTap: () => Navigator.of(ctx).pop(cat),
                ),
            ],
          ),
        ),
      ),
    );
    if (picked == null || !context.mounted) return;
    final defaultPreset = picked == ExamCategory.addition
        ? 'add_abacus_rules'
        : ExamQuestionConstraint.presetsForCategory(picked).first;
    final defaultDisplay = picked == ExamCategory.addition
        ? QuestionDisplayStyle.vertical
        : (picked == ExamCategory.multiplication ||
                picked == ExamCategory.division
            ? QuestionDisplayStyle.horizontal
            : QuestionDisplayStyle.inherit);
    final newSec = ExamSectionConfig(
      id: 'sec_${DateTime.now().microsecondsSinceEpoch}',
      title: examCategoryLabel(l10n, picked),
      category: picked,
      questionCount: 10,
      displayStyle: defaultDisplay,
      constraint: ExamQuestionConstraint.forPreset(defaultPreset),
    );
    final configured = await showExamSectionConfigSheet(
      context,
      initial: newSec,
    );
    if (configured != null) {
      controller.addSection(
        configured.title.isEmpty
            ? configured.copyWith(
                title: examPresetLabel(
                  configured.constraint.presetId,
                  isArabic,
                ),
              )
            : configured,
      );
    }
  }

  static String _sectionSummary(
    AppLocalizations l10n,
    ExamSectionConfig sec,
    bool isArabic,
  ) {
    final c = sec.constraint;
    if (sec.category == ExamCategory.addition) {
      final floors = c.abacusRuleConfig.rowCount;
      final place = localizedPlaceDigitsLabel(l10n, c.abacusRuleConfig.digits);
      return isArabic
          ? '$floors طابق • $place • عمودي'
          : '$floors rows • $place • Vertical';
    }
    if (sec.category == ExamCategory.multiplication) {
      return isArabic
          ? '${c.firstDigits} خانات × ${c.secondDigits} خانات'
          : '${c.firstDigits} digits × ${c.secondDigits} digits';
    }
    if (sec.category == ExamCategory.division) {
      final dec = c.divisionMode == ExamDivisionMode.exact
          ? 0
          : c.decimalQuestionCount.clamp(0, sec.questionCount);
      final decTxt = dec == 0
          ? (isArabic ? 'بدون عشرية' : 'exact')
          : (isArabic ? '$dec عشرية' : '$dec decimal');
      return isArabic
          ? '${c.firstDigits} خانات ÷ ${c.secondDigits} خانات • $decTxt'
          : '${c.firstDigits} digits ÷ ${c.secondDigits} digits • $decTxt';
    }
    return examPresetLabel(c.presetId, isArabic);
  }

  static IconData _catIcon(ExamCategory c) => switch (c) {
        ExamCategory.addition => LucideIcons.plus,
        ExamCategory.subtraction => LucideIcons.minus,
        ExamCategory.multiplication => LucideIcons.x,
        ExamCategory.division => LucideIcons.divide,
        ExamCategory.mixed => LucideIcons.shuffle,
      };

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final rm = ResponsiveMetrics.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final cfg = controller.config;
    final hasQuota = cfg.targetTotalQuestions != null;
    final rem = cfg.remainingQuestions;
    final valid = cfg.isAllocationValid;

    return Column(
      children: [
        // Pinned allocation bar
        Container(
          key: const Key('exam_allocation_bar'),
          width: double.infinity,
          margin: EdgeInsets.fromLTRB(
            rm.horizontalPadding,
            8,
            rm.horizontalPadding,
            4,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: valid
                ? cs.primaryContainer.withValues(alpha: 0.6)
                : cs.errorContainer.withValues(alpha: 0.75),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    '${l10n.examAllocated}: ${cfg.allocatedQuestions}${hasQuota ? ' / ${cfg.targetTotalQuestions}' : ''}',
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: valid ? cs.onPrimaryContainer : cs.onErrorContainer,
                    ),
                  ),
                  if (hasQuota)
                    Text(
                      '${l10n.examRemaining}: $rem',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color:
                            valid ? cs.onPrimaryContainer : cs.onErrorContainer,
                      ),
                    ),
                ],
              ),
              if (hasQuota && rem != 0 && cfg.sections.isNotEmpty) ...[
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  children: [
                    ActionChip(
                      label: Text(l10n.examDistributeRemaining),
                      onPressed: controller.distributeRemainingEvenly,
                    ),
                    ActionChip(
                      label: Text(l10n.examSyncTotal),
                      onPressed: controller.syncTargetToAllocated,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              rm.horizontalPadding,
              6,
              rm.horizontalPadding,
              24,
            ),
            children: [
              if (cfg.sections.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: UnifiedSettingsCard(
                    key: const Key('exam_empty_sections_card'),
                    child: Column(
                      children: [
                        Icon(
                          LucideIcons.layoutList,
                          size: 36,
                          color: cs.primary,
                        ),
                        const SizedBox(height: 10),
                        Text(
                          isArabic
                              ? 'لا توجد أقسام بعد'
                              : 'No sections added yet',
                          style: const TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          isArabic
                              ? 'اضغط «إضافة قسم» لاختيار الحساب الذهني أو الضرب أو القسمة.'
                              : 'Tap "Add Section" to pick Mental Arithmetic, Multiplication, or Division.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              for (final sec in cfg.sections)
                Padding(
                  padding: EdgeInsets.only(bottom: rm.sectionGap),
                  child: UnifiedSettingsCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            CircleAvatar(
                              radius: 17,
                              backgroundColor: cs.primaryContainer,
                              child: Icon(
                                _catIcon(sec.category),
                                size: 17,
                                color: cs.onPrimaryContainer,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    sec.title.isEmpty
                                        ? examCategoryLabel(l10n, sec.category)
                                        : sec.title,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  Text(
                                    '${examCategoryLabel(l10n, sec.category)} • ${_sectionSummary(l10n, sec, isArabic)}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: cs.onSurfaceVariant,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          alignment: WrapAlignment.spaceBetween,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton.filledTonal(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: sec.questionCount > 1
                                      ? () {
                                          final nextCount =
                                              sec.questionCount - 1;
                                          final nextConstraint = sec.category ==
                                                      ExamCategory.division &&
                                                  sec.constraint
                                                          .decimalQuestionCount >
                                                      nextCount
                                              ? sec.constraint.copyWith(
                                                  decimalQuestionCount:
                                                      nextCount,
                                                )
                                              : sec.constraint;
                                          controller.updateSection(
                                            sec.copyWith(
                                              questionCount: nextCount,
                                              constraint: nextConstraint,
                                            ),
                                          );
                                        }
                                      : null,
                                  icon: const Icon(LucideIcons.minus, size: 16),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                  ),
                                  child: Text(
                                    '${sec.questionCount}',
                                    key: Key('exam_sec_count_${sec.id}'),
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w900,
                                      fontFeatures: [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                                IconButton.filledTonal(
                                  visualDensity: VisualDensity.compact,
                                  onPressed: sec.questionCount < 100
                                      ? () => controller.updateSection(
                                            sec.copyWith(
                                              questionCount:
                                                  sec.questionCount + 1,
                                            ),
                                          )
                                      : null,
                                  icon: const Icon(LucideIcons.plus, size: 16),
                                ),
                              ],
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  tooltip: l10n.examReopen,
                                  icon: const Icon(LucideIcons.slidersHorizontal,
                                      size: 18),
                                  onPressed: () async {
                                    final edited =
                                        await showExamSectionConfigSheet(
                                      context,
                                      initial: sec,
                                    );
                                    if (edited != null) {
                                      controller.updateSection(edited);
                                    }
                                  },
                                ),
                                IconButton(
                                  tooltip: l10n.examDuplicate,
                                  icon: const Icon(LucideIcons.copy, size: 18),
                                  onPressed: () =>
                                      controller.duplicateSection(sec.id),
                                ),
                                IconButton(
                                  tooltip: l10n.examDelete,
                                  icon: Icon(
                                    LucideIcons.trash2,
                                    size: 18,
                                    color: cs.error,
                                  ),
                                  onPressed: () =>
                                      controller.removeSection(sec.id),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 6),
              OutlinedButton.icon(
                key: const Key('exam_add_section_button'),
                onPressed: () => _addCategoryDialog(context),
                icon: const Icon(LucideIcons.plusCircle, size: 18),
                label: Text(l10n.examAddSection),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
