import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/exam/exam_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/responsive.dart';
import '../../../shared/widgets/unified_controls.dart';
import '../exam_l10n_helpers.dart';
import '../exam_studio_controller.dart';

/// Step 3: Drag-and-drop section ordering + column placement + individual
/// question reordering and single-question re-roll.
class ExamOrderingStep extends StatefulWidget {
  const ExamOrderingStep({super.key, required this.controller});

  final ExamStudioController controller;

  @override
  State<ExamOrderingStep> createState() => _ExamOrderingStepState();
}

class _ExamOrderingStepState extends State<ExamOrderingStep> {
  int _tab = 0; // 0 = section order, 1 = individual questions

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final rm = ResponsiveMetrics.of(context);
    final cfg = widget.controller.config;

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            rm.horizontalPadding,
            8,
            rm.horizontalPadding,
            8,
          ),
          child: UnifiedSegmentedControl<int>(
            segments: [
              ButtonSegment(
                value: 0,
                label: Text(l10n.examSectionOrderTab),
              ),
              ButtonSegment(
                value: 1,
                label: Text(l10n.examIndividualOrderTab),
              ),
            ],
            selected: {_tab},
            onSelectionChanged: (sel) {
              setState(() => _tab = sel.first);
              if (sel.first == 1 && cfg.isAllocationValid) {
                widget.controller.ensureSnapshotGenerated();
              }
            },
          ),
        ),
        Expanded(
          child: _tab == 0
              ? _buildSectionOrder(context, l10n, rm)
              : _buildIndividualQuestions(context, l10n, rm),
        ),
      ],
    );
  }

  Widget _buildSectionOrder(
    BuildContext context,
    AppLocalizations l10n,
    ResponsiveMetrics rm,
  ) {
    final cs = Theme.of(context).colorScheme;
    final cfg = widget.controller.config;
    var cursor = 1;
    final ranges = <String>[];
    for (final s in cfg.sections) {
      final start = cursor;
      final end = cursor + s.questionCount - 1;
      ranges.add('$start–$end');
      cursor = end + 1;
    }

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: rm.horizontalPadding),
          child: UnifiedSegmentedControl<ExamNumberingMode>(
            compact: true,
            segments: [
              ButtonSegment(
                value: ExamNumberingMode.continuous,
                label: Text(l10n.examNumberingContinuous),
              ),
              ButtonSegment(
                value: ExamNumberingMode.perSection,
                label: Text(l10n.examNumberingPerSection),
              ),
            ],
            selected: {cfg.layout.numberingMode},
            onSelectionChanged: (sel) => widget.controller.updateLayout(
              cfg.layout.copyWith(numberingMode: sel.first),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: ReorderableListView.builder(
            padding: EdgeInsets.fromLTRB(
              rm.horizontalPadding,
              2,
              rm.horizontalPadding,
              24,
            ),
            itemCount: cfg.sections.length,
            onReorderItem: (oldIdx, newIdx) => widget.controller
                .reorderSections(oldIdx, newIdx, adjustIndex: false),
            itemBuilder: (context, index) {
              final sec = cfg.sections[index];
              final rangeLabel = cfg.layout.numberingMode ==
                      ExamNumberingMode.perSection
                  ? '1–${sec.questionCount}'
                  : ranges[index];
              return Padding(
                key: ValueKey('order_sec_${sec.id}'),
                padding: const EdgeInsets.only(bottom: 10),
                child: UnifiedSettingsCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            LucideIcons.gripVertical,
                            size: 18,
                            color: cs.onSurfaceVariant,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              sec.title.isEmpty
                                  ? examCategoryLabel(l10n, sec.category)
                                  : sec.title,
                              style: const TextStyle(
                                fontSize: 14.5,
                                fontWeight: FontWeight.w800,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: cs.primaryContainer,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Q$rangeLabel',
                              style: TextStyle(
                                color: cs.onPrimaryContainer,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      UnifiedDropdownField<SectionColumnPlacement>(
                        value: sec.columnPlacement,
                        label: l10n.examLayoutStyle,
                        prefixIcon: LucideIcons.layoutGrid,
                        items: SectionColumnPlacement.values
                            .map(
                              (p) => UnifiedDropdownField.textItem(
                                p,
                                examPlacementLabel(l10n, p),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v != null) {
                            widget.controller.updateSection(
                              sec.copyWith(columnPlacement: v),
                            );
                          }
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildIndividualQuestions(
    BuildContext context,
    AppLocalizations l10n,
    ResponsiveMetrics rm,
  ) {
    final cs = Theme.of(context).colorScheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final snap = widget.controller.ensureSnapshotGenerated();

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: rm.horizontalPadding),
          child: Align(
            alignment: AlignmentDirectional.centerEnd,
            child: OutlinedButton.icon(
              key: const Key('exam_regenerate_all_button'),
              onPressed: () => widget.controller
                  .ensureSnapshotGenerated(forceRegenerate: true),
              icon: const Icon(LucideIcons.refreshCw, size: 16),
              label: Text(l10n.examRegenerateAll),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              rm.horizontalPadding,
              2,
              rm.horizontalPadding,
              24,
            ),
            children: [
              for (final sec in snap.sectionSnapshots) ...[
                UnifiedSectionHeader(
                  icon: LucideIcons.listOrdered,
                  title:
                      '${sec.sectionTitle.isEmpty ? examCategoryLabel(l10n, sec.category) : sec.sectionTitle} (${sec.questions.length})',
                ),
                UnifiedSettingsCard(
                  raw: true,
                  child: ReorderableListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: sec.questions.length,
                    onReorderItem: (oldIdx, newIdx) =>
                        widget.controller.reorderQuestionInSection(
                          sec.sectionId,
                          oldIdx,
                          newIdx,
                          adjustIndex: false,
                        ),
                    itemBuilder: (context, qIdx) {
                      final q = sec.questions[qIdx];
                      return ListTile(
                        key: ValueKey('q_${sec.sectionId}_${q.id}_$qIdx'),
                        leading: Icon(
                          LucideIcons.gripVertical,
                          size: 16,
                          color: cs.onSurfaceVariant,
                        ),
                        title: Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            '${q.globalNumber}.  ${q.displayExpression}',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        subtitle: Text(
                          '= ${q.formatAnswer(isArabic: isArabic)}',
                          style: TextStyle(
                            color: cs.primary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12,
                          ),
                        ),
                        trailing: IconButton(
                          tooltip: l10n.examRegenerateAll,
                          icon: const Icon(LucideIcons.dices, size: 18),
                          onPressed: () => widget.controller
                              .rerollQuestion(sec.sectionId, qIdx),
                        ),
                      );
                    },
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
