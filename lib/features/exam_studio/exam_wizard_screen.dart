import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/responsive.dart';
import 'exam_studio_controller.dart';
import 'steps/exam_basic_info_step.dart';
import 'steps/exam_layout_design_step.dart';
import 'steps/exam_ordering_step.dart';
import 'steps/exam_preview_export_step.dart';
import 'steps/exam_sections_step.dart';

/// Responsive 5-step Exam Sheet Studio wizard hosting Info -> Sections &
/// Allocation -> Ordering -> Layout/Design -> Live PDF Preview & Export.
class ExamWizardScreen extends StatefulWidget {
  const ExamWizardScreen({super.key, required this.controller});

  final ExamStudioController controller;

  @override
  State<ExamWizardScreen> createState() => _ExamWizardScreenState();
}

class _ExamWizardScreenState extends State<ExamWizardScreen> {
  int _step = 0;

  void _goToStep(int target) {
    final next = target.clamp(0, 4);
    if (next >= 2 && !widget.controller.config.isAllocationValid) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '${AppLocalizations.of(context)!.examRemaining}: ${widget.controller.config.remainingQuestions}',
          ),
        ),
      );
      setState(() => _step = 1);
      return;
    }
    if (next == 4) {
      widget.controller.ensureSnapshotGenerated();
    }
    setState(() => _step = next);
  }

  Future<void> _saveQuick() async {
    final l10n = AppLocalizations.of(context)!;
    await widget.controller.saveCurrentExam();
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.examSavedDone)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final rm = ResponsiveMetrics.of(context);
    final labels = [
      l10n.examStepBasic,
      l10n.examStepSections,
      l10n.examStepOrder,
      l10n.examStepLayout,
      l10n.examStepPreview,
    ];

    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final cfg = widget.controller.config;
        return Scaffold(
          appBar: AppBar(
            title: Text(
              cfg.metadata.title.trim().isEmpty
                  ? l10n.examStudioTitle
                  : cfg.metadata.title.trim(),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            actions: [
              IconButton(
                tooltip: l10n.examSave,
                onPressed: _saveQuick,
                icon: const Icon(LucideIcons.save, size: 20),
              ),
              if (_step != 4)
                IconButton(
                  tooltip: l10n.examStepPreview,
                  onPressed: () => _goToStep(4),
                  icon: const Icon(LucideIcons.fileOutput, size: 20),
                ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(48),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: EdgeInsets.fromLTRB(
                  rm.horizontalPadding,
                  0,
                  rm.horizontalPadding,
                  8,
                ),
                child: Row(
                  children: [
                    for (var i = 0; i < labels.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(right: 6),
                        child: ChoiceChip(
                          key: Key('exam_wizard_step_$i'),
                          selected: _step == i,
                          avatar: CircleAvatar(
                            radius: 10,
                            backgroundColor: _step == i
                                ? cs.primary
                                : cs.surfaceContainerHighest,
                            child: Text(
                              '${i + 1}',
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: _step == i
                                    ? cs.onPrimary
                                    : cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                          label: Text(labels[i]),
                          onSelected: (_) => _goToStep(i),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          body: AdaptivePageContainer(
            maxWidth: _step == 4 ? 1024 : rm.contentMaxWidth,
            child: switch (_step) {
              0 => ExamBasicInfoStep(controller: widget.controller),
              1 => ExamSectionsStep(controller: widget.controller),
              2 => ExamOrderingStep(controller: widget.controller),
              3 => ExamLayoutDesignStep(controller: widget.controller),
              _ => ExamPreviewExportStep(controller: widget.controller),
            },
          ),
          bottomNavigationBar: SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                rm.horizontalPadding,
                6,
                rm.horizontalPadding,
                10,
              ),
              child: Row(
                children: [
                  if (_step > 0)
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () => _goToStep(_step - 1),
                        icon: const Icon(LucideIcons.arrowLeft, size: 17),
                        label: Text(l10n.prev),
                      ),
                    ),
                  if (_step > 0 && _step < 4) const SizedBox(width: 10),
                  if (_step < 4)
                    Expanded(
                      child: FilledButton.icon(
                        key: const Key('exam_wizard_next_button'),
                        onPressed: () => _goToStep(_step + 1),
                        icon: Icon(
                          _step == 3
                              ? LucideIcons.fileOutput
                              : LucideIcons.arrowRight,
                          size: 17,
                        ),
                        label: Text(
                          _step == 3
                              ? l10n.examStepPreview
                              : l10n.walkthroughSkipNext,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
