import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/engine/soroban_problem_generator.dart';
import '../../core/engine/soroban_walkthrough_engine.dart';
import '../../core/theme/brand_palette.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/soroban_walkthrough_view.dart';

enum _SolverMode { addSub, multiply, divide }

const Color _kEmerald = Color(0xFF10B981);
const Color _kCoral = Color(0xFFEF4444);

class _SolverRow {
  _SolverRow({required this.isSubtract, String initial = ''})
      : controller = TextEditingController(text: initial);

  bool isSubtract;
  final TextEditingController controller;

  void dispose() => controller.dispose();
}

/// Interactive "Solve Any Problem" screen in a unified Dark Navy/Slate, Gold,
/// and Emerald aesthetic:
/// - **Zero keyboard flicker**: synchronously dismisses soft keyboard focus and
///   waits for `viewInsets.bottom` to settle before opening the Abacus view.
/// - **Unmistakable `[ + | − ]` dual sign selector** with helper cue.
/// - **1-tap sample problems**, concise `"كيف تكتب المسألة؟"` visual guide,
///   and live LTR equation preview.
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
  bool _isLaunching = false;

  @override
  void initState() {
    super.initState();
    for (final r in _rows) {
      r.controller.addListener(_onInputChanged);
    }
    _mulA.addListener(_onInputChanged);
    _mulB.addListener(_onInputChanged);
    _divA.addListener(_onInputChanged);
    _divB.addListener(_onInputChanged);
  }

  void _onInputChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    for (final r in _rows) {
      r.controller.removeListener(_onInputChanged);
      r.dispose();
    }
    _mulA.removeListener(_onInputChanged);
    _mulB.removeListener(_onInputChanged);
    _divA.removeListener(_onInputChanged);
    _divB.removeListener(_onInputChanged);
    _mulA.dispose();
    _mulB.dispose();
    _divA.dispose();
    _divB.dispose();
    super.dispose();
  }

  Future<void> _dismissKeyboardAndWait() async {
    FocusManager.instance.primaryFocus?.unfocus();
    try {
      unawaited(
        SystemChannels.textInput
            .invokeMethod<void>('TextInput.hide')
            .catchError((_) {}),
      );
    } catch (_) {
      // Safe no-op in headless/test environments.
    }
    for (var i = 0; i < 12; i++) {
      if (!mounted) return;
      final view = View.of(context);
      if (view.viewInsets.bottom <= 0) break;
      await Future<void>.delayed(const Duration(milliseconds: 18));
    }
  }

  void _switchMode(_SolverMode next) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _mode = next;
      _error = null;
    });
  }

  void _addRow() {
    if (_rows.length >= SorobanWalkthroughEngine.maxVerticalRows) return;
    final row = _SolverRow(isSubtract: false);
    row.controller.addListener(_onInputChanged);
    setState(() {
      _rows.add(row);
      _error = null;
    });
  }

  void _removeRow(int index) {
    if (_rows.length <= 2) return;
    setState(() {
      final removed = _rows.removeAt(index);
      removed.controller.removeListener(_onInputChanged);
      removed.dispose();
      if (_rows.isNotEmpty) _rows.first.isSubtract = false;
      _error = null;
    });
  }

  void _clearCurrentInputs() {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      if (_mode == _SolverMode.addSub) {
        for (var i = 0; i < _rows.length; i++) {
          _rows[i].controller.clear();
          _rows[i].isSubtract = false;
        }
      } else if (_mode == _SolverMode.multiply) {
        _mulA.clear();
        _mulB.clear();
      } else {
        _divA.clear();
        _divB.clear();
      }
      _error = null;
    });
  }

  void _loadAddSubPreset(List<(bool, String)> items) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      for (final r in _rows) {
        r.controller.removeListener(_onInputChanged);
        r.dispose();
      }
      _rows.clear();
      for (final (isSub, txt) in items) {
        final row = _SolverRow(isSubtract: isSub, initial: txt);
        row.controller.addListener(_onInputChanged);
        _rows.add(row);
      }
      _error = null;
    });
  }

  void _loadMulPreset(String a, String b) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _mulA.text = a;
      _mulB.text = b;
      _error = null;
    });
  }

  void _loadDivPreset(String a, String b) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _divA.text = a;
      _divB.text = b;
      _error = null;
    });
  }

  String? _buildPreviewEquation() {
    if (_mode == _SolverMode.addSub) {
      final parts = <String>[];
      for (var i = 0; i < _rows.length; i++) {
        final raw = _rows[i].controller.text.replaceAll(',', '').trim();
        if (raw.isEmpty) continue;
        final val = BigInt.tryParse(raw);
        final formatted = val != null ? SorobanBoard.formatBigInt(val) : raw;
        if (parts.isEmpty) {
          parts.add(formatted);
        } else {
          parts.add('${_rows[i].isSubtract ? '−' : '+'} $formatted');
        }
      }
      if (parts.isEmpty) return null;
      return parts.join(' ');
    } else if (_mode == _SolverMode.multiply) {
      final a = _mulA.text.replaceAll(',', '').trim();
      final b = _mulB.text.replaceAll(',', '').trim();
      if (a.isEmpty && b.isEmpty) return null;
      return '${a.isEmpty ? '?' : a} × ${b.isEmpty ? '?' : b}';
    } else {
      final a = _divA.text.replaceAll(',', '').trim();
      final b = _divB.text.replaceAll(',', '').trim();
      if (a.isEmpty && b.isEmpty) return null;
      return '${a.isEmpty ? '?' : a} ÷ ${b.isEmpty ? '?' : b}';
    }
  }

  Future<void> _launchWalkthrough() async {
    if (_isLaunching) return;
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
                ? 'السطر ${i + 1} يجعل المجموع سالباً. عدّل الرقم أو الإشارة.'
                : 'Row ${i + 1} makes the running total negative.',
          );
          return;
        }
        if (running > _max13 || val > _max13) {
          setState(
            () => _error = isArabic
                ? 'الرقم أكبر من سعة المعداد (13 عموداً).'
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
      title =
          '${SorobanBoard.formatBigInt(a)} × ${SorobanBoard.formatBigInt(b)}';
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
      title =
          '${SorobanBoard.formatBigInt(a)} ÷ ${SorobanBoard.formatBigInt(b)}';
    }

    setState(() {
      _error = null;
      _isLaunching = true;
    });
    await _dismissKeyboardAndWait();
    if (!mounted) return;
    setState(() => _isLaunching = false);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => SorobanWalkthroughScreen(
          title: title,
          customSteps: steps,
          verticalTerms: verticalTerms,
        ),
      ),
    );
    if (mounted) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final rm = ResponsiveMetrics.of(context);
    final preview = _buildPreviewEquation();

    return Theme(
      data: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: const Color(0xFF0E1524),
        colorScheme: const ColorScheme.dark(
          primary: kBrandGold,
          secondary: _kEmerald,
          surface: kBrandNavySurface,
          onSurface: kBrandCream,
          error: _kCoral,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: kBrandNavy,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kBrandNavyOutline),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kBrandNavyOutline),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: kBrandGold, width: 1.6),
          ),
          labelStyle: TextStyle(color: Colors.white.withValues(alpha: 0.7)),
        ),
      ),
      child: Scaffold(
        body: SafeArea(
          child: AdaptivePageContainer(
            child: Column(
              children: [
                // Top Bar with back button, title, clear action.
                Padding(
                  padding: EdgeInsets.fromLTRB(
                    rm.horizontalPadding,
                    8,
                    rm.horizontalPadding,
                    4,
                  ),
                  child: Container(
                    key: const Key('solver_top_bar'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: kBrandNavySurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: kBrandGold.withValues(alpha: 0.30),
                      ),
                    ),
                    child: Row(
                      children: [
                        IconButton(
                          constraints: const BoxConstraints(
                            minWidth: 44,
                            minHeight: 44,
                          ),
                          icon: const BackButtonIcon(),
                          onPressed: () {
                            FocusManager.instance.primaryFocus?.unfocus();
                            Navigator.of(context).maybePop();
                          },
                        ),
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: kBrandGold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            LucideIcons.sparkles,
                            color: kBrandGold,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                isArabic
                                    ? 'اشرح أي مسألة على المعداد'
                                    : 'Solve Any Problem',
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w900,
                                  color: Colors.white,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                isArabic
                                    ? 'شرح تفصيلي كلمة بكلمة مع حركة الخرز'
                                    : 'Step-by-step bead motion & guide',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: Colors.white.withValues(alpha: 0.65),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: isArabic ? 'مسح' : 'Clear',
                          onPressed: _clearCurrentInputs,
                          icon: Icon(
                            LucideIcons.eraser,
                            size: 18,
                            color: Colors.white.withValues(alpha: 0.72),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Main Scrollable Form
                Expanded(
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      rm.horizontalPadding,
                      10,
                      rm.horizontalPadding,
                      16,
                    ),
                    children: [
                      // Sleek Segmented Operation Selector
                      _ModeTabBar(
                        key: const Key('solver_mode_selector'),
                        mode: _mode,
                        isArabic: isArabic,
                        onSelect: _switchMode,
                      ),
                      const SizedBox(height: 12),

                      // Visual "How to enter a problem" Guide Card
                      _HowToGuideCard(mode: _mode, isArabic: isArabic),
                      const SizedBox(height: 12),

                      // Live formatted equation preview
                      if (preview != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                kBrandGold.withValues(alpha: 0.14),
                                _kEmerald.withValues(alpha: 0.08),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: kBrandGold.withValues(alpha: 0.42),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                LucideIcons.eye,
                                color: kBrandGold,
                                size: 16,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                isArabic ? 'المسألة:' : 'Equation:',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.75),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: SingleChildScrollView(
                                    scrollDirection: Axis.horizontal,
                                    child: Text(
                                      preview,
                                      style: const TextStyle(
                                        color: kBrandGold,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 0.4,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],

                      // Mode-specific input panel
                      if (_mode == _SolverMode.addSub)
                        _buildAddSubPanel(isArabic)
                      else if (_mode == _SolverMode.multiply)
                        _buildMultiplyPanel(isArabic)
                      else
                        _buildDividePanel(isArabic),

                      if (_error != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: _kCoral.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: _kCoral.withValues(alpha: 0.55),
                            ),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                LucideIcons.circleAlert,
                                color: _kCoral,
                                size: 18,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  _error!,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),

                      // Prominent Gold Primary CTA
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton.icon(
                          key: const Key('solver_start_button'),
                          style: FilledButton.styleFrom(
                            backgroundColor: kBrandGold,
                            foregroundColor: kBrandNavy,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 2,
                          ),
                          onPressed: _isLaunching ? null : _launchWalkthrough,
                          icon: _isLaunching
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.2,
                                    color: kBrandNavy,
                                  ),
                                )
                              : const Icon(LucideIcons.play, size: 19),
                          label: Text(
                            isArabic
                                ? 'اشرح الحل خطوة بخطوة'
                                : 'Explain Step by Step',
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAddSubPanel(bool isArabic) {
    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(LucideIcons.lightbulb, color: _kEmerald, size: 16),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  isArabic
                      ? 'أمثلة سريعة بلمسة واحدة:'
                      : '1-tap quick examples:',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white.withValues(alpha: 0.85),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SampleChip(
                label: '48 + 37 − 19 + 26',
                onTap: () => _loadAddSubPreset(const [
                  (false, '48'),
                  (false, '37'),
                  (true, '19'),
                  (false, '26'),
                ]),
              ),
              _SampleChip(
                label: isArabic ? 'سلسلة 8 صفوف' : '8-row chain',
                onTap: () => _loadAddSubPreset(const [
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
              _SampleChip(
                label: isArabic ? 'مثال ملايين' : 'Millions',
                onTap: () => _loadAddSubPreset(const [
                  (false, '12500000'),
                  (false, '7840000'),
                  (true, '3450000'),
                ]),
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Crystal clear helper cue for the segmented [ + | − ] toggle
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: kBrandNavy,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _kEmerald.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                const Icon(LucideIcons.info, color: _kEmerald, size: 15),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    isArabic
                        ? 'اختر + للجمع أو − للطرح قبل كل رقم'
                        : 'Choose + to add or − to subtract before each number',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < _rows.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  if (i == 0)
                    Container(
                      width: 88,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: kBrandGold.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: kBrandGold.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Text(
                        isArabic ? 'البداية' : 'Start',
                        style: const TextStyle(
                          color: kBrandGold,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    )
                  else
                    _DualSignSelector(
                      key: Key('solver_sign_toggle_$i'),
                      index: i,
                      isSubtract: _rows[i].isSubtract,
                      isArabic: isArabic,
                      onChanged: (sub) => setState(() {
                        _rows[i].isSubtract = sub;
                        _error = null;
                      }),
                    ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: TextField(
                        key: Key('solver_row_$i'),
                        controller: _rows[i].controller,
                        autofocus: false,
                        keyboardType: TextInputType.number,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                          LengthLimitingTextInputFormatter(12),
                        ],
                        decoration: InputDecoration(
                          isDense: true,
                          labelText:
                              isArabic ? 'الرقم ${i + 1}' : 'Number ${i + 1}',
                        ),
                      ),
                    ),
                  ),
                  if (_rows.length > 2)
                    IconButton(
                      tooltip: isArabic ? 'حذف السطر' : 'Remove row',
                      onPressed: () => _removeRow(i),
                      icon: const Icon(
                        LucideIcons.trash2,
                        size: 18,
                        color: _kCoral,
                      ),
                    ),
                ],
              ),
            ),
          const SizedBox(height: 4),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('solver_add_row_button'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _kEmerald,
                side: BorderSide(color: _kEmerald.withValues(alpha: 0.55)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              onPressed: _rows.length < SorobanWalkthroughEngine.maxVerticalRows
                  ? _addRow
                  : null,
              icon: const Icon(LucideIcons.plusCircle, size: 17),
              label: Text(
                isArabic
                    ? 'إضافة رقم جديد (${_rows.length}/15)'
                    : 'Add Row (${_rows.length}/15)',
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMultiplyPanel(bool isArabic) {
    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SampleChip(
                label: '85 × 4',
                onTap: () => _loadMulPreset('85', '4'),
              ),
              _SampleChip(
                label: '34 × 26',
                onTap: () => _loadMulPreset('34', '26'),
              ),
              _SampleChip(
                label: '128 × 15',
                onTap: () => _loadMulPreset('128', '15'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: TextField(
                    key: const Key('solver_mul_a'),
                    controller: _mulA,
                    autofocus: false,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(9),
                    ],
                    decoration: InputDecoration(
                      labelText: isArabic ? 'العدد الأول' : 'First Number',
                    ),
                  ),
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 10),
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: kBrandGold.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: kBrandGold.withValues(alpha: 0.55),
                  ),
                ),
                child: const Center(
                  child: Text(
                    '×',
                    style: TextStyle(
                      color: kBrandGold,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: TextField(
                    key: const Key('solver_mul_b'),
                    controller: _mulB,
                    autofocus: false,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    decoration: InputDecoration(
                      labelText: isArabic ? 'العدد الثاني' : 'Second Number',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDividePanel(bool isArabic) {
    return _GlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _SampleChip(
                label: '22274 ÷ 86',
                onTap: () => _loadDivPreset('22274', '86'),
              ),
              _SampleChip(
                label: '4725 ÷ 62',
                onTap: () => _loadDivPreset('4725', '62'),
              ),
              _SampleChip(
                label: '153 ÷ 4',
                onTap: () => _loadDivPreset('153', '4'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: TextField(
                    key: const Key('solver_div_a'),
                    controller: _divA,
                    autofocus: false,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(9),
                    ],
                    decoration: InputDecoration(
                      labelText: isArabic ? 'المقسوم' : 'Dividend',
                    ),
                  ),
                ),
              ),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 10),
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: _kEmerald.withValues(alpha: 0.16),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: _kEmerald.withValues(alpha: 0.55),
                  ),
                ),
                child: const Center(
                  child: Text(
                    '÷',
                    style: TextStyle(
                      color: _kEmerald,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Directionality(
                  textDirection: TextDirection.ltr,
                  child: TextField(
                    key: const Key('solver_div_b'),
                    controller: _divB,
                    autofocus: false,
                    keyboardType: TextInputType.number,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(5),
                    ],
                    decoration: InputDecoration(
                      labelText: isArabic ? 'المقسوم عليه' : 'Divisor',
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Unmistakable side-by-side `[ + | − ]` segmented dual toggle.
class _DualSignSelector extends StatelessWidget {
  const _DualSignSelector({
    super.key,
    required this.index,
    required this.isSubtract,
    required this.isArabic,
    required this.onChanged,
  });

  final int index;
  final bool isSubtract;
  final bool isArabic;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        width: 88,
        height: 44,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          color: kBrandNavy,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: kBrandNavyOutline),
        ),
        child: Row(
          children: [
            Expanded(
              child: Tooltip(
                message: isArabic ? 'جمع' : 'Add',
                child: Material(
                  color: !isSubtract ? _kEmerald : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  child: InkWell(
                    key: Key('solver_sign_plus_$index'),
                    borderRadius: BorderRadius.circular(9),
                    onTap: () => onChanged(false),
                    child: Center(
                      child: Text(
                        '+',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: !isSubtract
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.45),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 2),
            Expanded(
              child: Tooltip(
                message: isArabic ? 'طرح' : 'Subtract',
                child: Material(
                  color: isSubtract ? _kCoral : Colors.transparent,
                  borderRadius: BorderRadius.circular(9),
                  child: InkWell(
                    key: Key('solver_sign_minus_$index'),
                    borderRadius: BorderRadius.circular(9),
                    onTap: () => onChanged(true),
                    child: Center(
                      child: Text(
                        '−',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: isSubtract
                              ? Colors.white
                              : Colors.white.withValues(alpha: 0.45),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeTabBar extends StatelessWidget {
  const _ModeTabBar({
    super.key,
    required this.mode,
    required this.isArabic,
    required this.onSelect,
  });

  final _SolverMode mode;
  final bool isArabic;
  final ValueChanged<_SolverMode> onSelect;

  @override
  Widget build(BuildContext context) {
    final items = [
      (_SolverMode.addSub, isArabic ? 'جمع وطرح' : 'Add / Sub', LucideIcons.plus),
      (_SolverMode.multiply, isArabic ? 'ضرب' : 'Multiply', LucideIcons.x),
      (_SolverMode.divide, isArabic ? 'قسمة' : 'Divide', LucideIcons.divide),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: kBrandNavySurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBrandNavyOutline),
      ),
      child: Row(
        children: [
          for (final (m, label, icon) in items)
            Expanded(
              child: Material(
                color: mode == m ? kBrandGold : Colors.transparent,
                borderRadius: BorderRadius.circular(11),
                child: InkWell(
                  borderRadius: BorderRadius.circular(11),
                  onTap: () => onSelect(m),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          icon,
                          size: 15,
                          color: mode == m
                              ? kBrandNavy
                              : Colors.white.withValues(alpha: 0.72),
                        ),
                        const SizedBox(width: 5),
                        Flexible(
                          child: Text(
                            label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w900,
                              color: mode == m
                                  ? kBrandNavy
                                  : Colors.white.withValues(alpha: 0.8),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _HowToGuideCard extends StatelessWidget {
  const _HowToGuideCard({required this.mode, required this.isArabic});

  final _SolverMode mode;
  final bool isArabic;

  @override
  Widget build(BuildContext context) {
    final String body;
    if (isArabic) {
      body = switch (mode) {
        _SolverMode.addSub =>
          'اكتب أول رقم في خانة البداية، ثم اختر زر + الأخضر للجمع أو − الأحمر للطرح قبل كل رقم تالٍ (حتى 15 صفاً).',
        _SolverMode.multiply =>
          'أدخل العدد الأول والثاني ليعرض المعداد الضرب التفصيلي من اليمين إلى اليسار مع وضع كل خانة في عمودها.',
        _SolverMode.divide =>
          'يحل المعداد القسمة المطوّلة بدون تقريب مربك عبر التجربة والتحقق المباشر للرقم الأول، مع دعم الأصفار والعلامة العشرية.',
      };
    } else {
      body = switch (mode) {
        _SolverMode.addSub =>
          'Enter the starting number, then choose green + to add or coral − to subtract before each row (up to 15 rows).',
        _SolverMode.multiply =>
          'Enter two numbers to watch column-by-column multiplication placed smoothly on the Soroban.',
        _SolverMode.divide =>
          'Uses direct leading-digit trial-and-check long division with no confusing rounding, including decimals.',
      };
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: kBrandNavySurface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: kBrandTeal.withValues(alpha: 0.30)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(LucideIcons.bookOpenCheck, color: kBrandTeal, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isArabic ? 'كيف تكتب المسألة؟' : 'How to enter a problem',
                  style: const TextStyle(
                    color: kBrandTeal,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  body,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.80),
                    fontSize: 12,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _GlassCard extends StatelessWidget {
  const _GlassCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: kBrandNavySurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kBrandNavyOutline),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.22),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: child,
    );
  }
}

class _SampleChip extends StatelessWidget {
  const _SampleChip({required this.label, required this.onTap});

  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: kBrandNavyElevated,
      borderRadius: BorderRadius.circular(999),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: kBrandGold.withValues(alpha: 0.35)),
          ),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Text(
              label,
              style: const TextStyle(
                color: kBrandGold,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
