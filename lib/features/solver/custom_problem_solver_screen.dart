import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/engine/soroban_problem_generator.dart';
import '../../core/engine/soroban_walkthrough_engine.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/soroban_walkthrough_view.dart';
import '../../shared/widgets/unified_controls.dart';

enum _SolverMode { addSub, multiply, divide }

class _SolverRow {
  _SolverRow({required this.isSubtract, String initial = ''})
      : controller = TextEditingController(text: initial);

  bool isSubtract;
  final TextEditingController controller;

  void dispose() => controller.dispose();
}

/// Interactive "Solve Any Problem" screen where students/teachers type:
/// - **Add/Sub vertical chain** (up to **15 rows** + millions/billions up to
///   13 rods!) solved Right-to-Left in the teacher's exact voice-note style.
/// - **Multiplication** (up to 13-rod product).
/// - **Division** (3-zone smart rounding + trial revision + decimals).
class CustomProblemSolverScreen extends StatefulWidget {
  const CustomProblemSolverScreen({super.key});

  @override
  State<CustomProblemSolverScreen> createState() =>
      _CustomProblemSolverScreenState();
}

class _CustomProblemSolverScreenState extends State<CustomProblemSolverScreen> {
  static final BigInt _max13 = SorobanBoard.maxValueForRods(kMaxSorobanRods);

  _SolverMode _mode = _SolverMode.addSub;
  final List<_SolverRow> _rows = [
    _SolverRow(isSubtract: false),
    _SolverRow(isSubtract: false),
    _SolverRow(isSubtract: false),
  ];
  final TextEditingController _mulA = TextEditingController();
  final TextEditingController _mulB = TextEditingController();
  final TextEditingController _divA = TextEditingController();
  final TextEditingController _divB = TextEditingController();
  String? _error;

  @override
  void dispose() {
    for (final r in _rows) {
      r.dispose();
    }
    _mulA.dispose();
    _mulB.dispose();
    _divA.dispose();
    _divB.dispose();
    super.dispose();
  }

  void _addRow() {
    if (_rows.length >= SorobanWalkthroughEngine.maxVerticalRows) return;
    setState(() {
      _rows.add(_SolverRow(isSubtract: false));
      _error = null;
    });
  }

  void _removeRow(int index) {
    if (_rows.length <= 2) return;
    setState(() {
      final removed = _rows.removeAt(index);
      removed.dispose();
      if (_rows.isNotEmpty) _rows.first.isSubtract = false;
      _error = null;
    });
  }

  void _loadAddSubPreset(List<(bool, String)> items) {
    setState(() {
      for (final r in _rows) {
        r.dispose();
      }
      _rows.clear();
      for (final (isSub, txt) in items) {
        _rows.add(_SolverRow(isSubtract: isSub, initial: txt));
      }
      _error = null;
    });
  }

  void _launchWalkthrough() {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    List<SorobanStep> steps;
    List<VerticalTerm>? verticalTerms;
    String title;

    if (_mode == _SolverMode.addSub) {
      final terms = <VerticalTerm>[];
      var running = BigInt.zero;
      for (var i = 0; i < _rows.length; i++) {
        final raw = _rows[i].controller.text.replaceAll(',', '').trim();
        if (raw.isEmpty) continue;
        final val = BigInt.tryParse(raw);
        if (val == null || val < BigInt.zero) {
          setState(
            () => _error = isArabic
                ? 'أدخل أرقاماً صحيحة موجبة في جميع الصفوف.'
                : 'Enter valid non-negative integers.',
          );
          return;
        }
        final isSub = i == 0 ? false : _rows[i].isSubtract;
        running = isSub ? running - val : running + val;
        if (running < BigInt.zero) {
          setState(
            () => _error = isArabic
                ? 'السطر ${i + 1} يجعل المجموع سالباً. عدّل الرقم أو العملية.'
                : 'Row ${i + 1} makes the running total negative.',
          );
          return;
        }
        if (running > _max13 || val > _max13) {
          setState(
            () => _error = isArabic
                ? 'الرقم أكبر من سعة المعداد (13 عموداً / تريليون).'
                : 'Number exceeds 13-rod capacity.',
          );
          return;
        }
        terms.add(VerticalTerm(value: val, isSubtract: isSub));
      }
      if (terms.length < 2) {
        setState(
          () => _error = isArabic
              ? 'أدخل رقمين على الأقل لبدء الشرح.'
              : 'Enter at least 2 numbers.',
        );
        return;
      }
      steps = SorobanWalkthroughEngine.explainVerticalChain(
        terms,
        isArabic: isArabic,
      );
      verticalTerms = terms;
      title = isArabic ? 'شرح الجمع والطرح' : 'Add/Sub Walkthrough';
    } else if (_mode == _SolverMode.multiply) {
      final a = BigInt.tryParse(_mulA.text.replaceAll(',', '').trim());
      final b = BigInt.tryParse(_mulB.text.replaceAll(',', '').trim());
      if (a == null || b == null || a < BigInt.zero || b < BigInt.zero) {
        setState(
          () => _error = isArabic
              ? 'أدخل عددين صحيحين للضرب.'
              : 'Enter two valid non-negative numbers.',
        );
        return;
      }
      if (a * b > _max13) {
        setState(
          () => _error = isArabic
              ? 'ناتج الضرب يتجاوز سعة 13 عموداً على المعداد.'
              : 'Product exceeds 13-rod capacity.',
        );
        return;
      }
      steps = SorobanWalkthroughEngine.explainMultiplication(
        a,
        b,
        isArabic: isArabic,
      );
      title = '${SorobanBoard.formatBigInt(a)} × ${SorobanBoard.formatBigInt(b)}';
    } else {
      final a = BigInt.tryParse(_divA.text.replaceAll(',', '').trim());
      final b = BigInt.tryParse(_divB.text.replaceAll(',', '').trim());
      if (a == null || b == null || a < BigInt.zero || b <= BigInt.zero) {
        setState(
          () => _error = isArabic
              ? 'أدخل مقسوماً موجباً ومقسوماً عليه أكبر من صفر.'
              : 'Enter non-negative dividend and divisor > 0.',
        );
        return;
      }
      final decimals = (a % b == BigInt.zero) ? 0 : 2;
      steps = SorobanWalkthroughEngine.explainDivision(
        a,
        b,
        decimalPlaces: decimals,
        isArabic: isArabic,
      );
      title = '${SorobanBoard.formatBigInt(a)} ÷ ${SorobanBoard.formatBigInt(b)}';
    }

    setState(() => _error = null);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SorobanWalkthroughScreen(
          title: title,
          customSteps: steps,
          verticalTerms: verticalTerms,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final cs = Theme.of(context).colorScheme;
    final rm = ResponsiveMetrics.of(context);

    return Scaffold(
      body: SafeArea(
        child: AdaptivePageContainer(
          child: Column(
            children: [
              // Unified Top Control Bar matching Flash & Walkthrough screens.
              Padding(
                padding: EdgeInsets.fromLTRB(
                  rm.horizontalPadding,
                  8,
                  rm.horizontalPadding,
                  4,
                ),
                child: LayoutBuilder(
                  builder: (context, topBox) {
                    final compactTop = topBox.maxWidth >= 560;
                    final explainBtn = FilledButton.icon(
                      key: const Key('solver_start_button'),
                      style: FilledButton.styleFrom(
                        minimumSize: Size(compactTop ? 120 : double.infinity, 44),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                      ),
                      onPressed: _launchWalkthrough,
                      icon: const Icon(LucideIcons.play, size: 17),
                      label: Text(
                        isArabic
                            ? 'اشرح المسألة على المعداد'
                            : 'Explain on Abacus',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    );
                    return Container(
                      key: const Key('solver_top_bar'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: cs.outlineVariant.withValues(alpha: 0.45),
                        ),
                      ),
                      child: compactTop
                          ? Row(
                              children: [
                                IconButton(
                                  constraints: const BoxConstraints(
                                    minWidth: 44,
                                    minHeight: 44,
                                  ),
                                  icon: const BackButtonIcon(),
                                  onPressed: () =>
                                      Navigator.of(context).maybePop(),
                                ),
                                Expanded(
                                  child: Text(
                                    isArabic
                                        ? 'اشرح أي مسألة على المعداد'
                                        : 'Solve Any Problem',
                                    style: const TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                explainBtn,
                              ],
                            )
                          : Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Row(
                                  children: [
                                    IconButton(
                                      constraints: const BoxConstraints(
                                        minWidth: 44,
                                        minHeight: 44,
                                      ),
                                      icon: const BackButtonIcon(),
                                      onPressed: () =>
                                          Navigator.of(context).maybePop(),
                                    ),
                                    Expanded(
                                      child: Text(
                                        isArabic
                                            ? 'اشرح أي مسألة على المعداد'
                                            : 'Solve Any Problem',
                                        style: const TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                explainBtn,
                              ],
                            ),
                    );
                  },
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    rm.horizontalPadding,
                    8,
                    rm.horizontalPadding,
                    28,
                  ),
                  children: [
            UnifiedSegmentedControl<_SolverMode>(
              controlKey: const Key('solver_mode_selector'),
              segments: [
                ButtonSegment(
                  value: _SolverMode.addSub,
                  label: Text(isArabic ? 'جمع / طرح' : 'Add / Sub'),
                ),
                ButtonSegment(
                  value: _SolverMode.multiply,
                  label: Text(isArabic ? 'ضرب' : 'Multiply'),
                ),
                ButtonSegment(
                  value: _SolverMode.divide,
                  label: Text(isArabic ? 'قسمة' : 'Divide'),
                ),
              ],
              selected: {_mode},
              onSelectionChanged: (s) => setState(() {
                _mode = s.first;
                _error = null;
              }),
            ),
            SizedBox(height: rm.sectionGap),
            if (_mode == _SolverMode.addSub) ...[
              UnifiedSettingsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isArabic
                          ? 'أدخل حتى 15 رقماً تحت بعض (يدعم الملايين والمليارات):'
                          : 'Enter up to 15 stacked numbers (supports millions & billions):',
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        ActionChip(
                          label: Text(isArabic ? 'مثال ١ (145)' : 'Ex 1 (145)'),
                          onPressed: () => _loadAddSubPreset(const [
                            (false, '5'),
                            (false, '10'),
                            (false, '82'),
                            (true, '4'),
                            (false, '79'),
                            (true, '36'),
                            (false, '94'),
                            (true, '85'),
                          ]),
                        ),
                        ActionChip(
                          label: Text(isArabic ? 'مثال ٢ (195)' : 'Ex 2 (195)'),
                          onPressed: () => _loadAddSubPreset(const [
                            (false, '5'),
                            (false, '61'),
                            (false, '37'),
                            (true, '38'),
                            (false, '92'),
                            (true, '25'),
                            (false, '63'),
                          ]),
                        ),
                        ActionChip(
                          label: Text(isArabic ? 'مثال ملايين' : 'Millions Ex'),
                          onPressed: () => _loadAddSubPreset(const [
                            (false, '12500000'),
                            (false, '7840000'),
                            (true, '3450000'),
                          ]),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    for (var i = 0; i < _rows.length; i++)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 44,
                              child: i == 0
                                  ? CircleAvatar(
                                      radius: 17,
                                      backgroundColor:
                                          cs.primaryContainer.withValues(alpha: 0.6),
                                      child: const Text(
                                        '1',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    )
                                  : IconButton.filledTonal(
                                      key: Key('solver_sign_$i'),
                                      onPressed: () => setState(() {
                                        _rows[i].isSubtract =
                                            !_rows[i].isSubtract;
                                      }),
                                      icon: Icon(
                                        _rows[i].isSubtract
                                            ? LucideIcons.minus
                                            : LucideIcons.plus,
                                        size: 16,
                                        color: _rows[i].isSubtract
                                            ? cs.error
                                            : cs.primary,
                                      ),
                                    ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: TextField(
                                key: Key('solver_row_$i'),
                                controller: _rows[i].controller,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                  LengthLimitingTextInputFormatter(12),
                                ],
                                decoration: InputDecoration(
                                  isDense: true,
                                  labelText: isArabic
                                      ? 'الرقم ${i + 1}'
                                      : 'Number ${i + 1}',
                                ),
                              ),
                            ),
                            if (_rows.length > 2)
                              IconButton(
                                onPressed: () => _removeRow(i),
                                icon: Icon(
                                  LucideIcons.trash2,
                                  size: 18,
                                  color: cs.error,
                                ),
                              ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 4),
                    OutlinedButton.icon(
                      key: const Key('solver_add_row_button'),
                      onPressed:
                          _rows.length < SorobanWalkthroughEngine.maxVerticalRows
                              ? _addRow
                              : null,
                      icon: const Icon(LucideIcons.plusCircle, size: 17),
                      label: Text(
                        isArabic
                            ? 'إضافة رقم (${_rows.length}/15)'
                            : 'Add Row (${_rows.length}/15)',
                      ),
                    ),
                  ],
                ),
              ),
            ] else if (_mode == _SolverMode.multiply) ...[
              UnifiedSettingsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        ActionChip(
                          label: const Text('85 × 2'),
                          onPressed: () {
                            _mulA.text = '85';
                            _mulB.text = '2';
                          },
                        ),
                        ActionChip(
                          label: const Text('34 × 25'),
                          onPressed: () {
                            _mulA.text = '34';
                            _mulB.text = '25';
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('solver_mul_a'),
                      controller: _mulA,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(9),
                      ],
                      decoration: InputDecoration(
                        labelText: isArabic ? 'العدد الأول' : 'First Number',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      key: const Key('solver_mul_b'),
                      controller: _mulB,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(6),
                      ],
                      decoration: InputDecoration(
                        labelText: isArabic ? 'العدد الثاني (×)' : 'Second Number (×)',
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              UnifiedSettingsCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        ActionChip(
                          label: const Text('22274 ÷ 86'),
                          onPressed: () {
                            _divA.text = '22274';
                            _divB.text = '86';
                          },
                        ),
                        ActionChip(
                          label: const Text('153 ÷ 4'),
                          onPressed: () {
                            _divA.text = '153';
                            _divB.text = '4';
                          },
                        ),
                        ActionChip(
                          label: const Text('184 ÷ 8'),
                          onPressed: () {
                            _divA.text = '184';
                            _divB.text = '8';
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      key: const Key('solver_div_a'),
                      controller: _divA,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(9),
                      ],
                      decoration: InputDecoration(
                        labelText: isArabic ? 'المقسوم' : 'Dividend',
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      key: const Key('solver_div_b'),
                      controller: _divB,
                      keyboardType: TextInputType.number,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(5),
                      ],
                      decoration: InputDecoration(
                        labelText: isArabic ? 'المقسوم عليه (÷)' : 'Divisor (÷)',
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: TextStyle(
                  color: cs.error,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
            const SizedBox(height: 16),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
