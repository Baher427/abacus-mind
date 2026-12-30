import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:printing/printing.dart';

import '../../../core/exam/exam_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/responsive.dart';
import '../exam_l10n_helpers.dart';
import '../exam_studio_controller.dart';

/// Step 5: Real-time paginated vector PDF preview + 4-way Answer Key modes + Print/Share/Save.
class ExamPreviewExportStep extends StatelessWidget {
  const ExamPreviewExportStep({super.key, required this.controller});

  final ExamStudioController controller;

  String _fileName() {
    final raw = controller.config.metadata.title.trim();
    final safe = raw.isEmpty ? 'abacus_mind_exam' : raw.replaceAll(' ', '_');
    return '$safe.pdf';
  }

  Future<void> _printNow(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final sheetLang = controller.config.metadata.sheetLanguage;
    final bytes = await controller.buildPdfBytes(
      isArabic: sheetLang == ExamSheetLanguage.arabic,
      labels: buildPdfLabels(l10n, sheetLang),
    );
    await Printing.layoutPdf(onLayout: (_) async => bytes, name: _fileName());
  }

  Future<void> _shareNow(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final sheetLang = controller.config.metadata.sheetLanguage;
    final bytes = await controller.buildPdfBytes(
      isArabic: sheetLang == ExamSheetLanguage.arabic,
      labels: buildPdfLabels(l10n, sheetLang),
    );
    await Printing.sharePdf(bytes: bytes, filename: _fileName());
  }

  Future<void> _saveNow(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    await controller.saveCurrentExam();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(l10n.examSavedDone)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final rm = ResponsiveMetrics.of(context);
    final mode = controller.exportMode;
    final cfg = controller.config;

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            rm.horizontalPadding,
            8,
            rm.horizontalPadding,
            6,
          ),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final m in ExamExportMode.values)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: ChoiceChip(
                      key: Key('exam_export_mode_${m.name}'),
                      selected: mode == m,
                      label: Text(switch (m) {
                        ExamExportMode.questionsOnly =>
                          l10n.examExportQuestionsOnly,
                        ExamExportMode.questionsWithAnswers =>
                          l10n.examExportWithAnswers,
                        ExamExportMode.separateAnswerKey =>
                          l10n.examExportAnswerKey,
                        ExamExportMode.examPlusAnswerKey => l10n.examExportBoth,
                      }),
                      onSelected: (_) => controller.setExportMode(m),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: rm.horizontalPadding),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: PdfPreview(
                key: ValueKey(
                  'pdf_${cfg.updatedAtIso}_${mode.name}_${controller.snapshot?.seed ?? 0}',
                ),
                canChangeOrientation: false,
                canChangePageFormat: false,
                canDebug: false,
                useActions: false,
                pdfFileName: _fileName(),
                build: (_) => controller.buildPdfBytes(
                  isArabic: cfg.metadata.sheetLanguage == ExamSheetLanguage.arabic,
                  labels: buildPdfLabels(l10n, cfg.metadata.sheetLanguage),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: EdgeInsets.fromLTRB(
            rm.horizontalPadding,
            8,
            rm.horizontalPadding,
            10,
          ),
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton.icon(
                onPressed: () => controller
                    .ensureSnapshotGenerated(forceRegenerate: true),
                icon: const Icon(LucideIcons.refreshCw, size: 16),
                label: Text(l10n.examRegenerateAll),
              ),
              OutlinedButton.icon(
                key: const Key('exam_save_button'),
                onPressed: () => _saveNow(context),
                icon: const Icon(LucideIcons.save, size: 16),
                label: Text(l10n.examSave),
              ),
              FilledButton.tonalIcon(
                onPressed: () => _shareNow(context),
                icon: const Icon(LucideIcons.share2, size: 16),
                label: Text(l10n.examSharePdf),
              ),
              FilledButton.icon(
                onPressed: () => _printNow(context),
                icon: const Icon(LucideIcons.printer, size: 16),
                label: Text(l10n.examPrint),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
