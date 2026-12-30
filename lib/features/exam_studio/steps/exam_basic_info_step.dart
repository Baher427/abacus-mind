import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/exam/exam_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/responsive.dart';
import '../../../shared/widgets/unified_controls.dart';
import '../exam_studio_controller.dart';

/// Step 1: Manual Exam Title, Sheet Language, Numeral Style (linking RTL/LTR
/// question flow automatically!), blank-by-default header fields, optional
/// trainer & optional instructions, and target count mode.
class ExamBasicInfoStep extends StatefulWidget {
  const ExamBasicInfoStep({super.key, required this.controller});

  final ExamStudioController controller;

  @override
  State<ExamBasicInfoStep> createState() => _ExamBasicInfoStepState();
}

class _ExamBasicInfoStepState extends State<ExamBasicInfoStep> {
  late final TextEditingController _title;
  late final TextEditingController _student;
  late final TextEditingController _trainer;
  late final TextEditingController _classGroup;
  late final TextEditingController _grade;
  late final TextEditingController _duration;
  late final TextEditingController _instructions;
  late final TextEditingController _targetTotal;

  @override
  void initState() {
    super.initState();
    final m = widget.controller.config.metadata;
    _title = TextEditingController(text: m.title);
    _student = TextEditingController(text: m.studentName);
    _trainer = TextEditingController(text: m.trainerName);
    _classGroup = TextEditingController(text: m.classGroup);
    _grade = TextEditingController(text: m.gradeLevel);
    _duration = TextEditingController(
      text: m.durationMinutes?.toString() ?? '',
    );
    _instructions = TextEditingController(text: m.instructions);
    _targetTotal = TextEditingController(
      text: widget.controller.config.targetTotalQuestions?.toString() ?? '',
    );
  }

  @override
  void dispose() {
    _title.dispose();
    _student.dispose();
    _trainer.dispose();
    _classGroup.dispose();
    _grade.dispose();
    _duration.dispose();
    _instructions.dispose();
    _targetTotal.dispose();
    super.dispose();
  }

  void _pushMeta() {
    final m = widget.controller.config.metadata;
    final dur = int.tryParse(_duration.text.trim());
    widget.controller.updateMetadata(
      m.copyWith(
        title: _title.text,
        studentName: _student.text,
        trainerName: _trainer.text,
        classGroup: _classGroup.text,
        gradeLevel: _grade.text,
        durationMinutes: dur,
        clearDuration: dur == null || dur <= 0,
        instructions: _instructions.text,
      ),
    );
  }

  Future<void> _pickDate() async {
    final m = widget.controller.config.metadata;
    final initial = DateTime.tryParse(m.dateIso ?? '') ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2040),
    );
    if (picked == null) return;
    final iso =
        '${picked.year.toString().padLeft(4, '0')}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
    widget.controller.updateMetadata(
      widget.controller.config.metadata.copyWith(dateIso: iso, showDate: true),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final rm = ResponsiveMetrics.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final cfg = widget.controller.config;
    final meta = cfg.metadata;
    final isQuota = cfg.targetTotalQuestions != null;

    return ListView(
      padding: EdgeInsets.fromLTRB(
        rm.horizontalPadding,
        10,
        rm.horizontalPadding,
        24,
      ),
      children: [
        // 1. Title + Sheet Language + Numeral Style (auto question flow!)
        UnifiedSettingsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                key: const Key('exam_title_field'),
                controller: _title,
                decoration: InputDecoration(
                  labelText: l10n.examTitleField,
                  hintText: isArabic
                      ? 'مثال: اختبار المستوى الأول'
                      : 'e.g. Level 1 Assessment',
                  prefixIcon: const Icon(LucideIcons.fileText, size: 19),
                ),
                onChanged: (_) => _pushMeta(),
              ),
              const SizedBox(height: 14),
              Text(
                isArabic ? 'لغة ورقة الامتحان' : 'Sheet Language',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              UnifiedSegmentedControl<ExamSheetLanguage>(
                controlKey: const Key('exam_sheet_lang_selector'),
                segments: const [
                  ButtonSegment(
                    value: ExamSheetLanguage.arabic,
                    label: Text('العربية'),
                  ),
                  ButtonSegment(
                    value: ExamSheetLanguage.english,
                    label: Text('English'),
                  ),
                ],
                selected: {meta.sheetLanguage},
                onSelectionChanged: (sel) => widget.controller
                    .updateMetadata(meta.copyWith(sheetLanguage: sel.first)),
              ),
              const SizedBox(height: 14),
              Text(
                isArabic
                    ? 'شكل الأرقام واتجاه الأسئلة'
                    : 'Numerals & Question Direction',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 6),
              UnifiedSegmentedControl<ExamNumeralStyle>(
                controlKey: const Key('exam_numeral_style_selector'),
                segments: [
                  ButtonSegment(
                    value: ExamNumeralStyle.western,
                    label: Text(
                      isArabic ? '1 2 3 (من اليسار)' : '1 2 3 (LTR)',
                    ),
                  ),
                  ButtonSegment(
                    value: ExamNumeralStyle.arabicIndic,
                    label: Text(
                      isArabic ? '١٢٣ (من اليمين)' : '١٢٣ (RTL)',
                    ),
                  ),
                ],
                selected: {meta.numeralStyle},
                onSelectionChanged: (sel) => widget.controller
                    .updateMetadata(meta.copyWith(numeralStyle: sel.first)),
              ),
            ],
          ),
        ),
        SizedBox(height: rm.sectionGap),

        // 2. Optional Header Fields (clean & blank by default!)
        UnifiedSettingsCard(
          raw: true,
          child: Column(
            children: [
              SwitchListTile(
                secondary: const Icon(LucideIcons.user, size: 20),
                title: Text(l10n.examShowStudentLine),
                subtitle: Text(
                  isArabic
                      ? 'مساحة بيضاء فارغة للكتابة ما لم تملأها'
                      : 'Blank white space to write unless filled',
                ),
                value: meta.showStudentNameField,
                onChanged: (v) => widget.controller
                    .updateMetadata(meta.copyWith(showStudentNameField: v)),
              ),
              if (meta.showStudentNameField)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    rm.cardPadding,
                    0,
                    rm.cardPadding,
                    10,
                  ),
                  child: TextField(
                    controller: _student,
                    decoration: InputDecoration(
                      labelText: l10n.examStudentName,
                    ),
                    onChanged: (_) => _pushMeta(),
                  ),
                ),
              const Divider(height: 1),
              SwitchListTile(
                key: const Key('exam_show_trainer_toggle'),
                secondary: const Icon(LucideIcons.userCheck, size: 20),
                title: Text(
                  isArabic ? 'إظهار اسم المدرب (اختياري)' : 'Show Trainer Name (optional)',
                ),
                value: meta.showTrainerName,
                onChanged: (v) => widget.controller
                    .updateMetadata(meta.copyWith(showTrainerName: v)),
              ),
              if (meta.showTrainerName)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    rm.cardPadding,
                    0,
                    rm.cardPadding,
                    10,
                  ),
                  child: TextField(
                    controller: _trainer,
                    decoration: InputDecoration(
                      labelText: l10n.examTrainerName,
                    ),
                    onChanged: (_) => _pushMeta(),
                  ),
                ),
              const Divider(height: 1),
              SwitchListTile(
                secondary: const Icon(LucideIcons.calendar, size: 20),
                title: Text(l10n.examShowDate),
                subtitle: Text(
                  (meta.dateIso ?? '').isEmpty
                      ? (isArabic
                          ? 'مساحة بيضاء فارغة للكتابة يدوياً'
                          : 'Blank white space to write')
                      : meta.dateIso!,
                ),
                value: meta.showDate,
                onChanged: (v) => widget.controller
                    .updateMetadata(meta.copyWith(showDate: v)),
              ),
              if (meta.showDate)
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    rm.cardPadding,
                    0,
                    rm.cardPadding,
                    10,
                  ),
                  child: Wrap(
                    spacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: _pickDate,
                        icon: const Icon(LucideIcons.calendarDays, size: 16),
                        label: Text(
                          (meta.dateIso ?? '').isEmpty
                              ? (isArabic ? 'تحديد تاريخ (اختياري)' : 'Set Date (optional)')
                              : meta.dateIso!,
                        ),
                      ),
                      if ((meta.dateIso ?? '').isNotEmpty)
                        TextButton(
                          onPressed: () => widget.controller.updateMetadata(
                            meta.copyWith(clearDate: true),
                          ),
                          child: Text(isArabic ? 'مسح التاريخ' : 'Clear'),
                        ),
                    ],
                  ),
                ),
              const Divider(height: 1),
              Padding(
                padding: EdgeInsets.all(rm.cardPadding),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _classGroup,
                            decoration: InputDecoration(
                              labelText: l10n.examClassGroup,
                            ),
                            onChanged: (_) => _pushMeta(),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _grade,
                            decoration: InputDecoration(
                              labelText: l10n.examGradeLevel,
                            ),
                            onChanged: (_) => _pushMeta(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      key: const Key('exam_show_duration_toggle'),
                      contentPadding: EdgeInsets.zero,
                      secondary: const Icon(LucideIcons.clock, size: 20),
                      title: Text(
                        isArabic ? 'إظهار خانة الزمن' : 'Show Time Field',
                      ),
                      subtitle: Text(
                        isArabic
                            ? 'يظهر مربع صغير فارغ للكتابة إن لم تحدد الدقائق'
                            : 'Blank box if minutes are left empty',
                      ),
                      value: meta.showDuration,
                      onChanged: (v) => widget.controller
                          .updateMetadata(meta.copyWith(showDuration: v)),
                    ),
                    if (meta.showDuration)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: TextField(
                          controller: _duration,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: InputDecoration(
                            labelText: l10n.examDuration,
                            prefixIcon: const Icon(LucideIcons.clock, size: 19),
                          ),
                          onChanged: (_) => _pushMeta(),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        SizedBox(height: rm.sectionGap),

        // 3. Target total + Optional instructions
        UnifiedSettingsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.examTargetTotal,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              UnifiedSegmentedControl<bool>(
                segments: [
                  ButtonSegment(
                    value: false,
                    label: Text(l10n.examTotalModeAuto),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text(l10n.examTotalModeQuota),
                  ),
                ],
                selected: {isQuota},
                onSelectionChanged: (sel) {
                  if (sel.first) {
                    final seed = cfg.allocatedQuestions.clamp(1, 200);
                    _targetTotal.text = '$seed';
                    widget.controller.setTargetTotalQuestions(seed);
                  } else {
                    widget.controller.setTargetTotalQuestions(null);
                  }
                },
              ),
              if (isQuota) ...[
                const SizedBox(height: 10),
                TextField(
                  key: const Key('exam_target_total_field'),
                  controller: _targetTotal,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: InputDecoration(
                    labelText: l10n.examTargetTotal,
                    prefixIcon: const Icon(LucideIcons.hash, size: 18),
                  ),
                  onChanged: (txt) {
                    final n = int.tryParse(txt);
                    if (n != null && n > 0) {
                      widget.controller.setTargetTotalQuestions(n);
                    }
                  },
                ),
              ],
              const SizedBox(height: 12),
              TextField(
                controller: _instructions,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: isArabic
                      ? 'التعليمات (اختيارية — تُخفى إن تُركت فارغة)'
                      : 'Instructions (optional)',
                  prefixIcon: const Icon(LucideIcons.info, size: 19),
                ),
                onChanged: (_) => _pushMeta(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
