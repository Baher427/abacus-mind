import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/exam/exam_models.dart';
import '../../../core/exam/exam_question_engine.dart';
import '../../../core/exam/exam_question_validator.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/rule_config_section.dart';
import '../../../shared/widgets/unified_controls.dart';
import '../exam_l10n_helpers.dart';

/// Clean, direct configuration sheet for one [ExamSectionConfig] with NO
/// confusing legacy preset dropdowns:
/// - **Mental Arithmetic (Add/Sub)**: Always **vertical**. Choose floors
///   (`2..20`), place-value digits (`1..9`, up to Hundred Millions), and rules.
/// - **Multiplication**: Always **horizontal**. Choose exact digits for
///   Number 1 (`1..6`) × Number 2 (`1..5`).
/// - **Division**: Always **horizontal**. Choose exact digits for Dividend
///   (`2..6`) ÷ Divisor (`1..5`) + exact/decimal question count (zero remainders).
/// - **Mixed**: Choose categories included.
Future<ExamSectionConfig?> showExamSectionConfigSheet(
  BuildContext context, {
  required ExamSectionConfig initial,
}) {
  return showModalBottomSheet<ExamSectionConfig>(
    context: context,
    isScrollControlled: true,
    builder: (ctx) => _ExamSectionConfigSheetBody(initial: initial),
  );
}

class _ExamSectionConfigSheetBody extends StatefulWidget {
  const _ExamSectionConfigSheetBody({required this.initial});

  final ExamSectionConfig initial;

  @override
  State<_ExamSectionConfigSheetBody> createState() =>
      _ExamSectionConfigSheetBodyState();
}

class _ExamSectionConfigSheetBodyState
    extends State<_ExamSectionConfigSheetBody> {
  late ExamSectionConfig _draft;
  late final TextEditingController _title;
  late final TextEditingController _instructions;
  List<ExamQuestion> _samples = const [];

  @override
  void initState() {
    super.initState();
    final raw = widget.initial;
    if (raw.category == ExamCategory.addition) {
      // Soroban Mental Arithmetic is strictly vertical and rule-driven.
      _draft = raw.copyWith(
        displayStyle: QuestionDisplayStyle.vertical,
        constraint: raw.constraint.copyWith(
          useAbacusRules: true,
          useCustomRange: false,
          operandCount: raw.constraint.abacusRuleConfig.rowCount.clamp(2, 20),
        ),
      );
    } else if (raw.category == ExamCategory.multiplication ||
        raw.category == ExamCategory.division) {
      _draft = raw.copyWith(
        displayStyle: QuestionDisplayStyle.horizontal,
        constraint: raw.constraint.copyWith(useCustomRange: false),
      );
    } else {
      _draft = raw;
    }
    _title = TextEditingController(text: _draft.title);
    _instructions = TextEditingController(text: _draft.instructions);
  }

  @override
  void dispose() {
    _title.dispose();
    _instructions.dispose();
    super.dispose();
  }

  void _updateConstraint(ExamQuestionConstraint next) {
    setState(() {
      _draft = _draft.copyWith(constraint: next);
      _samples = const [];
    });
  }

  void _setMulDigits({int? first, int? second}) {
    final c = _draft.constraint;
    final d1 = (first ?? c.firstDigits).clamp(1, 6);
    final d2 = (second ?? c.secondDigits).clamp(1, 5);
    final (min1, max1) = ExamQuestionConstraint.rangeForDigits(d1);
    final (min2, max2) = ExamQuestionConstraint.rangeForDigits(d2);
    _updateConstraint(
      c.copyWith(
        firstDigits: d1,
        secondDigits: d2,
        minFirst: min1,
        maxFirst: max1,
        minSecond: min2,
        maxSecond: max2,
        useCustomRange: false,
      ),
    );
  }

  void _setDivDigits({int? dividend, int? divisor}) {
    final c = _draft.constraint;
    final d1 = (dividend ?? c.firstDigits).clamp(2, 6);
    final d2 = (divisor ?? c.secondDigits).clamp(1, d1.clamp(1, 5));
    final (min1, max1) = ExamQuestionConstraint.rangeForDigits(d1);
    final (min2, max2) = ExamQuestionConstraint.rangeForDigits(d2);
    _updateConstraint(
      c.copyWith(
        firstDigits: d1,
        secondDigits: d2,
        minFirst: min1,
        maxFirst: max1,
        minSecond: min2,
        maxSecond: max2,
        useCustomRange: false,
      ),
    );
  }

  void _generateSamples() {
    final engine = ExamQuestionEngine();
    final err = ExamQuestionValidator.validateConstraint(
      _draft.constraint,
      _draft.category,
    );
    if (err != null) return;
    final list = List<ExamQuestion>.generate(
      3,
      (i) => engine.generateSingleQuestion(
        _draft,
        globalNumber: i + 1,
        sectionNumber: i + 1,
      ),
    );
    setState(() => _samples = list);
  }

  static String _digitCountLabel(int digits, bool isArabic) {
    if (!isArabic) return '$digits digit${digits == 1 ? '' : 's'}';
    return switch (digits) {
      1 => 'رقم واحد (1)',
      2 => 'رقمان (2)',
      _ => '$digits أرقام ($digits)',
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final c = _draft.constraint;
    final errorCode =
        ExamQuestionValidator.validateConstraint(c, _draft.category);
    final isAdd = _draft.category == ExamCategory.addition;
    final isMul = _draft.category == ExamCategory.multiplication;
    final isDiv = _draft.category == ExamCategory.division;
    final isMixed = _draft.category == ExamCategory.mixed;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.88,
        minChildSize: 0.5,
        maxChildSize: 0.96,
        builder: (context, scrollController) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        examCategoryLabel(l10n, _draft.category),
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    FilledButton(
                      key: const Key('exam_section_save_button'),
                      onPressed: errorCode == null
                          ? () => Navigator.of(context).pop(
                                _draft.copyWith(
                                  title: _title.text.trim(),
                                  instructions: _instructions.text.trim(),
                                ),
                              )
                          : null,
                      child: Text(l10n.apply),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: ListView(
                  controller: scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                  children: [
                    TextField(
                      controller: _title,
                      decoration: InputDecoration(
                        labelText: l10n.examSectionTitle,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: _instructions,
                      decoration: InputDecoration(
                        labelText: l10n.examSectionInstructions,
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 1. Mental Arithmetic (Soroban) — ALWAYS vertical!
                    if (isAdd) ...[
                      Row(
                        children: [
                          Icon(LucideIcons.layers, size: 17, color: cs.primary),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              isArabic
                                  ? 'عدد الطوابق (الأرقام تحت بعض): ${c.abacusRuleConfig.rowCount}'
                                  : 'Rows (stacked numbers): ${c.abacusRuleConfig.rowCount}',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          IconButton.filledTonal(
                            visualDensity: VisualDensity.compact,
                            onPressed: c.abacusRuleConfig.rowCount > 2
                                ? () {
                                    final nextRows =
                                        c.abacusRuleConfig.rowCount - 1;
                                    _updateConstraint(
                                      c.copyWith(
                                        useAbacusRules: true,
                                        operandCount: nextRows,
                                        abacusRuleConfig: c.abacusRuleConfig
                                            .copyWith(rowCount: nextRows),
                                      ),
                                    );
                                  }
                                : null,
                            icon: const Icon(LucideIcons.minus, size: 16),
                          ),
                          IconButton.filledTonal(
                            visualDensity: VisualDensity.compact,
                            onPressed: c.abacusRuleConfig.rowCount < 20
                                ? () {
                                    final nextRows =
                                        c.abacusRuleConfig.rowCount + 1;
                                    _updateConstraint(
                                      c.copyWith(
                                        useAbacusRules: true,
                                        operandCount: nextRows,
                                        abacusRuleConfig: c.abacusRuleConfig
                                            .copyWith(rowCount: nextRows),
                                      ),
                                    );
                                  }
                                : null,
                            icon: const Icon(LucideIcons.plus, size: 16),
                          ),
                        ],
                      ),
                      Slider(
                        key: const Key('exam_soroban_floors_slider'),
                        min: 2,
                        max: 20,
                        divisions: 18,
                        value:
                            c.abacusRuleConfig.rowCount.toDouble().clamp(2, 20),
                        onChanged: (v) {
                          final nextRows = v.round();
                          _updateConstraint(
                            c.copyWith(
                              useAbacusRules: true,
                              operandCount: nextRows,
                              abacusRuleConfig: c.abacusRuleConfig
                                  .copyWith(rowCount: nextRows),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: 6),
                      RuleConfigSection(
                        config: c.abacusRuleConfig,
                        maxDigits: 9,
                        showOperationsToggle: true,
                        onChanged: (nextRule) => _updateConstraint(
                          c.copyWith(
                            useAbacusRules: true,
                            abacusRuleConfig: nextRule,
                            operandCount: nextRule.rowCount.clamp(2, 20),
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: cs.primaryContainer.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              LucideIcons.alignCenterVertical,
                              size: 16,
                              color: cs.primary,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                isArabic
                                    ? 'مسائل الحساب الذهني (سوروبان) تُعرض عمودياً دائماً.'
                                    : 'Soroban mental arithmetic is always displayed vertically.',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],

                    // 2. Multiplication — Direct Digit Pickers
                    if (isMul) ...[
                      UnifiedDropdownField<int>(
                        fieldKey: const Key('exam_mul_first_digits'),
                        value: c.firstDigits.clamp(1, 6),
                        label: isArabic
                            ? 'عدد خانات الرقم الأول'
                            : 'First Number Digits',
                        prefixIcon: LucideIcons.hash,
                        items: List.generate(
                          6,
                          (i) => UnifiedDropdownField.textItem(
                            i + 1,
                            _digitCountLabel(i + 1, isArabic),
                          ),
                        ),
                        onChanged: (v) {
                          if (v != null) _setMulDigits(first: v);
                        },
                      ),
                      const SizedBox(height: 12),
                      UnifiedDropdownField<int>(
                        fieldKey: const Key('exam_mul_second_digits'),
                        value: c.secondDigits.clamp(1, 5),
                        label: isArabic
                            ? 'عدد خانات الرقم الثاني'
                            : 'Second Number Digits',
                        prefixIcon: LucideIcons.x,
                        items: List.generate(
                          5,
                          (i) => UnifiedDropdownField.textItem(
                            i + 1,
                            _digitCountLabel(i + 1, isArabic),
                          ),
                        ),
                        onChanged: (v) {
                          if (v != null) _setMulDigits(second: v);
                        },
                      ),
                    ],

                    // 3. Division — Direct Digit Pickers + Exact Decimal Count
                    if (isDiv) ...[
                      UnifiedDropdownField<int>(
                        fieldKey: const Key('exam_div_first_digits'),
                        value: c.firstDigits.clamp(2, 6),
                        label: isArabic
                            ? 'عدد خانات الرقم الأول (المقسوم)'
                            : 'Dividend Digits',
                        prefixIcon: LucideIcons.hash,
                        items: List.generate(
                          5,
                          (i) => UnifiedDropdownField.textItem(
                            i + 2,
                            _digitCountLabel(i + 2, isArabic),
                          ),
                        ),
                        onChanged: (v) {
                          if (v != null) _setDivDigits(dividend: v);
                        },
                      ),
                      const SizedBox(height: 12),
                      UnifiedDropdownField<int>(
                        fieldKey: const Key('exam_div_second_digits'),
                        value: c.secondDigits
                            .clamp(1, c.firstDigits.clamp(2, 6).clamp(1, 5)),
                        label: isArabic
                            ? 'عدد خانات الرقم الثاني (المقسوم عليه)'
                            : 'Divisor Digits',
                        prefixIcon: LucideIcons.divide,
                        items: List.generate(
                          c.firstDigits.clamp(2, 6).clamp(1, 5),
                          (i) => UnifiedDropdownField.textItem(
                            i + 1,
                            _digitCountLabel(i + 1, isArabic),
                          ),
                        ),
                        onChanged: (v) {
                          if (v != null) _setDivDigits(divisor: v);
                        },
                      ),
                      const SizedBox(height: 14),
                      Text(
                        l10n.examDivisionMode,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      UnifiedSegmentedControl<bool>(
                        controlKey: const Key('exam_div_decimals_toggle'),
                        segments: [
                          ButtonSegment(
                            value: false,
                            label: Text(
                              isArabic ? 'بدون علامات عشرية' : 'No Decimals',
                            ),
                          ),
                          ButtonSegment(
                            value: true,
                            label: Text(
                              isArabic
                                  ? 'تضمين مسائل عشرية'
                                  : 'Include Decimals',
                            ),
                          ),
                        ],
                        selected: {
                          c.divisionMode != ExamDivisionMode.exact &&
                              c.decimalQuestionCount > 0,
                        },
                        onSelectionChanged: (s) {
                          final wantDec = s.first;
                          if (!wantDec) {
                            _updateConstraint(
                              c.copyWith(
                                divisionMode: ExamDivisionMode.exact,
                                decimalQuestionCount: 0,
                              ),
                            );
                          } else {
                            final total = _draft.questionCount.clamp(1, 100);
                            final defaultDec = c.decimalQuestionCount > 0
                                ? c.decimalQuestionCount.clamp(1, total)
                                : (total ~/ 2).clamp(1, total);
                            _updateConstraint(
                              c.copyWith(
                                divisionMode:
                                    ExamDivisionMode.terminatingDecimal,
                                decimalQuestionCount: defaultDec,
                              ),
                            );
                          }
                        },
                      ),
                      if (c.divisionMode != ExamDivisionMode.exact &&
                          c.decimalQuestionCount > 0) ...[
                        const SizedBox(height: 10),
                        Builder(
                          builder: (_) {
                            final total = _draft.questionCount.clamp(1, 100);
                            final dec = c.decimalQuestionCount.clamp(1, total);
                            final exactCount = total - dec;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isArabic
                                      ? '$dec مسألة بعلامة عشرية • $exactCount قسمة دقيقة'
                                      : '$dec decimal • $exactCount exact',
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: cs.primary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 6,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    IconButton.filledTonal(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: dec > 1
                                          ? () => _updateConstraint(
                                                c.copyWith(
                                                  decimalQuestionCount: dec - 1,
                                                ),
                                              )
                                          : null,
                                      icon: const Icon(
                                        LucideIcons.minus,
                                        size: 16,
                                      ),
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                      ),
                                      child: Text(
                                        '$dec',
                                        key: const Key(
                                          'exam_div_decimal_count_text',
                                        ),
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w900,
                                          fontFeatures: [
                                            FontFeature.tabularFigures(),
                                          ],
                                        ),
                                      ),
                                    ),
                                    IconButton.filledTonal(
                                      visualDensity: VisualDensity.compact,
                                      onPressed: dec < total
                                          ? () => _updateConstraint(
                                                c.copyWith(
                                                  decimalQuestionCount: dec + 1,
                                                ),
                                              )
                                          : null,
                                      icon: const Icon(
                                        LucideIcons.plus,
                                        size: 16,
                                      ),
                                    ),
                                    ActionChip(
                                      label: Text(
                                        isArabic
                                            ? 'الكل عشري ($total)'
                                            : 'All ($total)',
                                      ),
                                      onPressed: () => _updateConstraint(
                                        c.copyWith(
                                          divisionMode: ExamDivisionMode
                                              .terminatingDecimal,
                                          decimalQuestionCount: total,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                if (total > 1)
                                  Slider(
                                    min: 1,
                                    max: total.toDouble(),
                                    divisions: total - 1,
                                    value: dec.toDouble(),
                                    onChanged: (v) => _updateConstraint(
                                      c.copyWith(
                                        divisionMode:
                                            ExamDivisionMode.terminatingDecimal,
                                        decimalQuestionCount: v.round(),
                                      ),
                                    ),
                                  ),
                              ],
                            );
                          },
                        ),
                      ],
                    ],

                    // 4. Mixed
                    if (isMixed) ...[
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final cat in [
                            ExamCategory.addition,
                            ExamCategory.multiplication,
                            ExamCategory.division,
                          ])
                            FilterChip(
                              label: Text(examCategoryLabel(l10n, cat)),
                              selected: c.mixedCategories.contains(cat),
                              onSelected: (sel) {
                                final next = c.mixedCategories.toSet();
                                sel ? next.add(cat) : next.remove(cat);
                                _updateConstraint(
                                  c.copyWith(mixedCategories: next),
                                );
                              },
                            ),
                        ],
                      ),
                    ],

                    if (errorCode != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: cs.errorContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          examValidationMessage(errorCode, isArabic),
                          style: TextStyle(
                            color: cs.onErrorContainer,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    OutlinedButton.icon(
                      key: const Key('exam_test_sample_button'),
                      onPressed: errorCode == null ? _generateSamples : null,
                      icon: const Icon(LucideIcons.flaskConical, size: 17),
                      label: Text(l10n.examTestSample),
                    ),
                    if (_samples.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      for (final q in _samples)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerHighest
                                  .withValues(alpha: 0.5),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Directionality(
                              textDirection: TextDirection.ltr,
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Flexible(
                                    child: Text(
                                      q.displayExpression,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '= ${q.formatAnswer(isArabic: isArabic)}',
                                    style: TextStyle(
                                      color: cs.primary,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
