import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/exam/exam_models.dart';
import '../../../core/exam/exam_question_engine.dart';
import '../../../core/exam/exam_question_validator.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/rule_config_section.dart';
import '../../../shared/widgets/unified_controls.dart';
import '../exam_l10n_helpers.dart';

/// Deep modal configuration sheet for one [ExamSectionConfig] supporting:
/// category presets, carry/borrow/remainder rules, Abacus rule delegation,
/// custom min/max ranges, display style, column placement, and 3 live samples.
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
  late final TextEditingController _min1;
  late final TextEditingController _max1;
  late final TextEditingController _min2;
  late final TextEditingController _max2;
  List<ExamQuestion> _samples = const [];

  @override
  void initState() {
    super.initState();
    _draft = widget.initial;
    _title = TextEditingController(text: _draft.title);
    _instructions = TextEditingController(text: _draft.instructions);
    final c = _draft.constraint;
    _min1 = TextEditingController(text: '${c.minFirst}');
    _max1 = TextEditingController(text: '${c.maxFirst}');
    _min2 = TextEditingController(text: '${c.minSecond}');
    _max2 = TextEditingController(text: '${c.maxSecond}');
  }

  @override
  void dispose() {
    _title.dispose();
    _instructions.dispose();
    _min1.dispose();
    _max1.dispose();
    _min2.dispose();
    _max2.dispose();
    super.dispose();
  }

  void _syncRangeControllers(ExamQuestionConstraint c) {
    _min1.text = '${c.minFirst}';
    _max1.text = '${c.maxFirst}';
    _min2.text = '${c.minSecond}';
    _max2.text = '${c.maxSecond}';
  }

  void _applyPreset(String presetId) {
    final prev = _draft.constraint;
    var next = ExamQuestionConstraint.forPreset(presetId);
    if (_draft.category == ExamCategory.division) {
      next = next.copyWith(
        divisionMode: prev.divisionMode,
        decimalQuestionCount: prev.decimalQuestionCount,
      );
    }
    _syncRangeControllers(next);
    setState(() {
      _draft = _draft.copyWith(constraint: next);
      _samples = const [];
    });
  }

  void _updateConstraint(ExamQuestionConstraint next) {
    setState(() {
      _draft = _draft.copyWith(constraint: next);
      _samples = const [];
    });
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

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final c = _draft.constraint;
    final presets = ExamQuestionConstraint.presetsForCategory(_draft.category);
    final errorCode = ExamQuestionValidator.validateConstraint(c, _draft.category);
    final isAdd = _draft.category == ExamCategory.addition;
    final isSub = _draft.category == ExamCategory.subtraction;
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
                    const SizedBox(height: 14),
                    UnifiedDropdownField<String>(
                      fieldKey: const Key('exam_section_preset_dropdown'),
                      value: presets.contains(c.presetId)
                          ? c.presetId
                          : presets.first,
                      label: l10n.operations,
                      prefixIcon: LucideIcons.sparkles,
                      items: presets
                          .map(
                            (p) => UnifiedDropdownField.textItem(
                              p,
                              examPresetLabel(p, isArabic),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) _applyPreset(v);
                      },
                    ),
                    const SizedBox(height: 12),

                    // Abacus rule toggle (Add/Sub)
                    if (isAdd || isSub) ...[
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(l10n.examUseAbacusRules),
                        value: c.useAbacusRules,
                        onChanged: (v) => _updateConstraint(
                          c.copyWith(useAbacusRules: v),
                        ),
                      ),
                      if (c.useAbacusRules)
                        RuleConfigSection(
                          config: c.abacusRuleConfig,
                          showOperationsToggle: true,
                          onChanged: (nextRule) => _updateConstraint(
                            c.copyWith(
                              abacusRuleConfig: nextRule,
                              operandCount: nextRule.rowCount.clamp(2, 15),
                            ),
                          ),
                        ),
                    ],

                    if (!c.useAbacusRules) ...[
                      if (isMixed) ...[
                        const SizedBox(height: 8),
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
                      if (isAdd || isSub) ...[
                        const SizedBox(height: 10),
                        Text(
                          '${l10n.examOperandCount}: ${c.operandCount}',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Slider(
                          min: 2,
                          max: 15,
                          divisions: 13,
                          value: c.operandCount.toDouble().clamp(2, 15),
                          onChanged: (v) => _updateConstraint(
                            c.copyWith(operandCount: v.round()),
                          ),
                        ),
                      ],
                      if (isAdd && c.operandCount == 2) ...[
                        Text(
                          l10n.examCarryMode,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        UnifiedSegmentedControl<CarryConstraint>(
                          segments: [
                            ButtonSegment(
                              value: CarryConstraint.any,
                              label: Text(l10n.examConstraintAny),
                            ),
                            ButtonSegment(
                              value: CarryConstraint.noCarry,
                              label: Text(l10n.examConstraintNone),
                            ),
                            ButtonSegment(
                              value: CarryConstraint.requireCarry,
                              label: Text(l10n.examConstraintRequire),
                            ),
                          ],
                          selected: {c.carryMode},
                          onSelectionChanged: (s) => _updateConstraint(
                            c.copyWith(carryMode: s.first),
                          ),
                        ),
                      ],
                      if (isSub && c.operandCount == 2) ...[
                        Text(
                          l10n.examBorrowMode,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        UnifiedSegmentedControl<BorrowConstraint>(
                          segments: [
                            ButtonSegment(
                              value: BorrowConstraint.any,
                              label: Text(l10n.examConstraintAny),
                            ),
                            ButtonSegment(
                              value: BorrowConstraint.noBorrow,
                              label: Text(l10n.examConstraintNone),
                            ),
                            ButtonSegment(
                              value: BorrowConstraint.requireBorrow,
                              label: Text(l10n.examConstraintRequire),
                            ),
                          ],
                          selected: {c.borrowMode},
                          onSelectionChanged: (s) => _updateConstraint(
                            c.copyWith(borrowMode: s.first),
                          ),
                        ),
                      ],
                      if (isDiv) ...[
                        const SizedBox(height: 10),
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
                                isArabic
                                    ? 'بدون علامات عشرية'
                                    : 'No Decimals',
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
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      IconButton.filledTonal(
                                        visualDensity: VisualDensity.compact,
                                        onPressed: dec > 1
                                            ? () => _updateConstraint(
                                                  c.copyWith(
                                                    decimalQuestionCount:
                                                        dec - 1,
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
                                                    decimalQuestionCount:
                                                        dec + 1,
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
                                          divisionMode: ExamDivisionMode
                                              .terminatingDecimal,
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
                      if (!isMixed) ...[
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.examUseCustomRange),
                          value: c.useCustomRange,
                          onChanged: (v) => _updateConstraint(
                            c.copyWith(useCustomRange: v),
                          ),
                        ),
                        if (c.useCustomRange) ...[
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _min1,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration:
                                      const InputDecoration(labelText: 'Min 1'),
                                  onChanged: (v) => _updateConstraint(
                                    c.copyWith(
                                      minFirst: int.tryParse(v) ?? c.minFirst,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _max1,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration:
                                      const InputDecoration(labelText: 'Max 1'),
                                  onChanged: (v) => _updateConstraint(
                                    c.copyWith(
                                      maxFirst: int.tryParse(v) ?? c.maxFirst,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _min2,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration:
                                      const InputDecoration(labelText: 'Min 2'),
                                  onChanged: (v) => _updateConstraint(
                                    c.copyWith(
                                      minSecond: int.tryParse(v) ?? c.minSecond,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _max2,
                                  keyboardType: TextInputType.number,
                                  inputFormatters: [
                                    FilteringTextInputFormatter.digitsOnly,
                                  ],
                                  decoration:
                                      const InputDecoration(labelText: 'Max 2'),
                                  onChanged: (v) => _updateConstraint(
                                    c.copyWith(
                                      maxSecond: int.tryParse(v) ?? c.maxSecond,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ],
                      if (isSub) ...[
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.examAllowNegInter),
                          value: c.allowNegativeIntermediate,
                          onChanged: (v) => _updateConstraint(
                            c.copyWith(allowNegativeIntermediate: v),
                          ),
                        ),
                        SwitchListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(l10n.examAllowNegResult),
                          value: c.allowNegativeResult,
                          onChanged: (v) => _updateConstraint(
                            c.copyWith(allowNegativeResult: v),
                          ),
                        ),
                      ],
                    ],

                    const SizedBox(height: 12),
                    Text(
                      l10n.examLayoutStyle,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    UnifiedSegmentedControl<QuestionDisplayStyle>(
                      segments: [
                        for (final ds in QuestionDisplayStyle.values)
                          ButtonSegment(
                            value: ds,
                            label: Text(examDisplayStyleLabel(l10n, ds)),
                          ),
                      ],
                      selected: {_draft.displayStyle},
                      onSelectionChanged: (s) => setState(
                        () => _draft = _draft.copyWith(displayStyle: s.first),
                      ),
                    ),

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
