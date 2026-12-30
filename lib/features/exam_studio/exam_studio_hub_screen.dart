import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/exam/exam_models.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/unified_controls.dart';
import 'exam_studio_controller.dart';
import 'exam_wizard_screen.dart';

/// Clean Entry Hub for the Abacus Exam Sheet Studio (no canned templates —
/// straight into custom blank exam creation + saved exams library).
class ExamStudioHubScreen extends StatefulWidget {
  const ExamStudioHubScreen({
    super.key,
    this.controllerOverride,
    this.isTab = false,
  });

  final ExamStudioController? controllerOverride;
  final bool isTab;

  @override
  State<ExamStudioHubScreen> createState() => _ExamStudioHubScreenState();
}

class _ExamStudioHubScreenState extends State<ExamStudioHubScreen> {
  late final ExamStudioController _controller;
  bool _ownsController = false;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    if (widget.controllerOverride != null) {
      _controller = widget.controllerOverride!;
    } else {
      _controller = ExamStudioController();
      _ownsController = true;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _controller.loadSavedTemplates();
    }
  }

  @override
  void dispose() {
    if (_ownsController) {
      _controller.dispose();
    }
    super.dispose();
  }

  void _startBlank() {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    _controller.startNewExam(isArabic: isArabic);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ExamWizardScreen(controller: _controller),
      ),
    );
  }

  Future<void> _openSaved(ExamDocumentConfig saved) async {
    await _controller.openSavedExam(saved);
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ExamWizardScreen(controller: _controller),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final rm = ResponsiveMetrics.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.isTab,
        title: Text(l10n.examStudioTitle),
      ),
      body: AdaptivePageContainer(
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            final saved = _controller.savedTemplates;
            return ListView(
              padding: EdgeInsets.fromLTRB(
                rm.horizontalPadding,
                14,
                rm.horizontalPadding,
                28,
              ),
              children: [
                UnifiedSettingsCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Image.asset(
                            'assets/images/abacus_mind_mark.png',
                            width: 48,
                            height: 48,
                            fit: BoxFit.contain,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Abacus Mind',
                                  style: TextStyle(
                                    fontSize: 17,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  l10n.examStudioSubtitle,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      UnifiedPrimaryButton(
                        buttonKey: const Key('exam_new_blank_button'),
                        onPressed: _startBlank,
                        icon: LucideIcons.filePlus,
                        label: l10n.examNewBlank,
                      ),
                    ],
                  ),
                ),
                UnifiedSectionHeader(
                  icon: LucideIcons.folderOpen,
                  title: l10n.examSavedSection,
                ),
                if (saved.isEmpty)
                  UnifiedSettingsCard(
                    child: Text(
                      l10n.examEmptySaved,
                      style: TextStyle(color: cs.onSurfaceVariant),
                    ),
                  )
                else
                  for (final item in saved)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: UnifiedSettingsCard(
                        raw: true,
                        child: ListTile(
                          leading: Icon(
                            LucideIcons.fileText,
                            color: cs.primary,
                          ),
                          title: Text(
                            item.name,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            isArabic
                                ? '${item.allocatedQuestions} سؤال • ${item.metadata.numeralStyle == ExamNumeralStyle.arabicIndic ? 'أرقام عربية (١٢٣)' : 'أرقام إنجليزية (123)'}'
                                : '${item.allocatedQuestions} questions • ${item.metadata.numeralStyle == ExamNumeralStyle.arabicIndic ? 'Arabic digits' : 'English digits'}',
                          ),
                          onTap: () => _openSaved(item),
                          trailing: PopupMenuButton<String>(
                            onSelected: (act) {
                              if (act == 'edit') {
                                _openSaved(item);
                              } else if (act == 'dup') {
                                _controller.duplicateSavedExam(item.id);
                              } else if (act == 'del') {
                                _controller.deleteSavedExam(item.id);
                              }
                            },
                            itemBuilder: (_) => [
                              PopupMenuItem(
                                value: 'edit',
                                child: Text(l10n.examReopen),
                              ),
                              PopupMenuItem(
                                value: 'dup',
                                child: Text(l10n.examDuplicate),
                              ),
                              PopupMenuItem(
                                value: 'del',
                                child: Text(l10n.examDelete),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
      ),
    );
  }
}
