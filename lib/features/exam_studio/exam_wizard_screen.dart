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
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    if (next >= 2 && widget.controller.config.sections.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isArabic
                ? 'أضف قسماً واحداً على الأقل للمتابعة.'
                : 'Add at least one section to continue.',
          ),
        ),
      );
      setState(() => _step = 1);
      return;
    }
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
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  cfg.metadata.title.trim().isEmpty
                      ? l10n.examStudioTitle
                      : cfg.metadata.title.trim(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '${labels[_step]} (${_step + 1}/5)',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                tooltip: l10n.examSave,
                onPressed: _saveQuick,
                icon: const Icon(LucideIcons.save, size: 20),
              ),
            ],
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
                        key: const Key('exam_wizard_prev_button'),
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
