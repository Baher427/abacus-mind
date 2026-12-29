import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/engine/soroban_problem_generator.dart';
import '../../core/theme/soroban_theme.dart';

/// Compact vertically stacked arithmetic rail (Mitorizan / Anzan) docked
/// along the Right (default) or Left edge in Landscape practice screens.
///
/// Includes an optional compact **`✓` Submit** button under the `=` bar
/// so students never suffer accidental mid-problem auto-skips, and gives a
/// gentle shake on wrong submissions without clearing the Soroban board.
class VerticalQuestionRail extends StatefulWidget {
  const VerticalQuestionRail({
    super.key,
    required this.terms,
    required this.theme,
    required this.rowHighlightEnabled,
    required this.activeRowIndex,
    required this.onActiveRowChanged,
    required this.onToggleRowHighlight,
    this.onSubmitAnswer,
    this.submitLabel,
    this.wrongFeedbackTick = 0,
    this.isSolved = false,
    this.subtitle,
    this.hintText,
    this.compactHorizontal = false,
  });

  final List<VerticalTerm> terms;
  final SorobanThemeData theme;
  final bool rowHighlightEnabled;
  final int activeRowIndex;
  final ValueChanged<int> onActiveRowChanged;
  final VoidCallback onToggleRowHighlight;
  final VoidCallback? onSubmitAnswer;
  final String? submitLabel;
  final int wrongFeedbackTick;
  final bool isSolved;
  final String? subtitle;
  final String? hintText;
  final bool compactHorizontal;

  /// Computes the tightest legible rail width for [terms] so the Soroban board
  /// claims maximum landscape space.
  static double idealRailWidth(
    List<VerticalTerm> terms, {
    required bool rowHighlightEnabled,
    String? hintText,
  }) {
    if (hintText != null && hintText.isNotEmpty) return 148.0;
    var maxDigits = 1;
    for (final t in terms) {
      final len = t.value.abs().toString().length;
      if (len > maxDigits) maxDigits = len;
    }
    final byDigits = maxDigits <= 2
        ? 86.0
        : maxDigits == 3
            ? 100.0
            : maxDigits == 4
                ? 114.0
                : 128.0;
    if (rowHighlightEnabled && byDigits < 98.0) return 98.0;
    return byDigits;
  }

  @override
  State<VerticalQuestionRail> createState() => _VerticalQuestionRailState();
}

class _VerticalQuestionRailState extends State<VerticalQuestionRail> {
  final Map<int, GlobalKey> _rowKeys = {};
  bool _wrongActive = false;

  GlobalKey _keyForRow(int index) =>
      _rowKeys.putIfAbsent(index, () => GlobalKey());

  @override
  void didUpdateWidget(covariant VerticalQuestionRail oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.rowHighlightEnabled &&
        (oldWidget.activeRowIndex != widget.activeRowIndex ||
            oldWidget.terms != widget.terms ||
            !oldWidget.rowHighlightEnabled)) {
      _scrollToActiveRow();
    }
    if (widget.wrongFeedbackTick != oldWidget.wrongFeedbackTick &&
        widget.wrongFeedbackTick > 0) {
      setState(() => _wrongActive = true);
      Future<void>.delayed(const Duration(milliseconds: 380), () {
        if (mounted) setState(() => _wrongActive = false);
      });
    }
  }

  void _scrollToActiveRow() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final ctx = _rowKeys[widget.activeRowIndex]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(
          ctx,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          alignment: 0.4,
        );
      }
    });
  }

  double _fontSizeFor(int rowCount, double availHeight) {
    final baseByCount = rowCount <= 2
        ? 29.0
        : rowCount <= 4
            ? 24.0
            : rowCount <= 6
                ? 20.5
                : rowCount <= 8
                    ? 17.5
                    : rowCount <= 10
                        ? 15.5
                        : rowCount <= 12
                            ? 14.0
                            : 12.2;
    final perRowCap = (availHeight / (rowCount + 0.5)) * 0.72;
    return baseByCount.clamp(11.0, perRowCap.clamp(11.0, 32.0));
  }

  Widget _buildSubmitButton(ColorScheme cs) {
    final bg = widget.isSolved
        ? const Color(0xFF2E7D32)
        : _wrongActive
            ? cs.error
            : widget.theme.primary;
    final fg = widget.isSolved
        ? Colors.white
        : _wrongActive
            ? cs.onError
            : (bg.computeLuminance() > 0.5 ? Colors.black : Colors.white);

    final btn = SizedBox(
      height: 28,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          key: const Key('submit_answer_button'),
          borderRadius: BorderRadius.circular(8),
          onTap: widget.isSolved ? null : widget.onSubmitAnswer,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: widget.compactHorizontal
                  ? MainAxisSize.min
                  : MainAxisSize.max,
              children: [
                Icon(LucideIcons.check, size: 14, color: fg),
                if (widget.submitLabel != null && !widget.compactHorizontal) ...[
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      widget.submitLabel!,
                      style: TextStyle(
                        color: fg,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );

    if (!_wrongActive) return btn;
    return btn.animate().shakeX(hz: 5, amount: 4, duration: 300.ms);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final rowCount = widget.terms.length;

    return Card(
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: widget.isSolved
              ? const Color(0xFF2E7D32)
              : _wrongActive
                  ? cs.error
                  : cs.outlineVariant.withValues(alpha: 0.7),
          width: (widget.isSolved || _wrongActive) ? 2.0 : 1.0,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: widget.compactHorizontal ? 8 : 5,
          vertical: widget.compactHorizontal ? 5 : 6,
        ),
        child: widget.compactHorizontal
            ? _buildCompactStrip(context, cs)
            : _buildVerticalRail(context, cs, rowCount),
      ),
    );
  }

  Widget _buildCompactStrip(BuildContext context, ColorScheme cs) {
    final expr = widget.terms
        .asMap()
        .entries
        .map((e) => e.key == 0
            ? SorobanBoard.formatBigInt(e.value.value)
            : '${e.value.signLabel} ${SorobanBoard.formatBigInt(e.value.value)}')
        .join('  ');

    return Row(
      children: [
        Expanded(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Text(
                '$expr = ?',
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: widget.isSolved ? const Color(0xFF2E7D32) : cs.onSurface,
                ),
              ),
            ),
          ),
        ),
        if (widget.onSubmitAnswer != null) ...[
          const SizedBox(width: 6),
          _buildSubmitButton(cs),
        ],
        const SizedBox(width: 4),
        IconButton(
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
          icon: Icon(
            widget.rowHighlightEnabled
                ? LucideIcons.scanLine
                : LucideIcons.focus,
            size: 16,
            color: widget.rowHighlightEnabled
                ? widget.theme.primary
                : cs.onSurfaceVariant,
          ),
          onPressed: widget.onToggleRowHighlight,
        ),
      ],
    );
  }

  Widget _buildVerticalRail(
    BuildContext context,
    ColorScheme cs,
    int rowCount,
  ) {
    final highlightOn = widget.rowHighlightEnabled;
    final activeIdx = widget.activeRowIndex;
    final theme = widget.theme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const SizedBox(width: 2),
            Expanded(
              child: Text(
                widget.subtitle ?? '$rowCount',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                  color: widget.isSolved ? const Color(0xFF2E7D32) : cs.primary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            InkWell(
              key: const Key('rail_highlight_toggle'),
              borderRadius: BorderRadius.circular(6),
              onTap: widget.onToggleRowHighlight,
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(
                  highlightOn ? LucideIcons.scanLine : LucideIcons.focus,
                  size: 15,
                  color: highlightOn ? theme.primary : cs.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const Divider(height: 6),
        Expanded(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final availH = constraints.maxHeight;
                final fontSize = _fontSizeFor(rowCount, availH);
                final rowVPad = rowCount >= 13
                    ? 0.8
                    : rowCount >= 9
                        ? 1.5
                        : 3.0;
                final rowBorderW = highlightOn ? 1.5 : 0.0;
                final minTotalH = rowCount *
                    (fontSize * 1.28 + rowVPad * 2 + rowBorderW * 2 + 2.0);
                final needsScroll = minTotalH > availH - 4;

                final rows = List<Widget>.generate(rowCount, (i) {
                  final term = widget.terms[i];
                  final isFocused = highlightOn && i == activeIdx;
                  final isCompleted = highlightOn && i < activeIdx;
                  final isAlt = i.isOdd;
                  final showSign =
                      term.operatorSymbol != null || term.isSubtract;
                  final isSub = term.isSubtract;

                  return GestureDetector(
                    key: Key('question_row_$i'),
                    behavior: HitTestBehavior.opaque,
                    onTap: highlightOn
                        ? () => widget.onActiveRowChanged(i)
                        : null,
                    child: Container(
                      key: _keyForRow(i),
                      width: double.infinity,
                      margin: const EdgeInsets.symmetric(vertical: 0.5),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 130),
                        curve: Curves.easeOutCubic,
                        padding: EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: rowVPad,
                        ),
                        decoration: BoxDecoration(
                          color: isFocused
                              ? theme.primary.withValues(alpha: 0.16)
                              : (isAlt && rowCount >= 6 && !isCompleted
                                  ? cs.surfaceContainerHighest
                                      .withValues(alpha: 0.45)
                                  : Colors.transparent),
                          borderRadius: BorderRadius.circular(6),
                          border: isFocused
                              ? Border.all(
                                  color: theme.primary,
                                  width: 1.5,
                                )
                              : highlightOn
                                  ? Border.all(
                                      color: Colors.transparent,
                                      width: 1.5,
                                    )
                                  : null,
                        ),
                        child: Opacity(
                          opacity: isCompleted ? 0.42 : 1.0,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (isCompleted) ...[
                                  Icon(
                                    LucideIcons.check,
                                    size: fontSize * 0.72,
                                    color: theme.primary,
                                  ),
                                  const SizedBox(width: 2),
                                ],
                                if (showSign) ...[
                                  Text(
                                    term.signLabel,
                                    style: TextStyle(
                                      fontSize: fontSize * 0.90,
                                      fontWeight: FontWeight.w900,
                                      height: 1.05,
                                      color: isSub
                                          ? const Color(0xFFC62828)
                                          : (term.operatorSymbol != null
                                              ? cs.primary
                                              : cs.onSurfaceVariant),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                Text(
                                  SorobanBoard.formatBigInt(term.value),
                                  style: TextStyle(
                                    fontSize: fontSize,
                                    fontWeight: isFocused
                                        ? FontWeight.w900
                                        : FontWeight.w800,
                                    height: 1.05,
                                    decoration: isCompleted
                                        ? TextDecoration.lineThrough
                                        : null,
                                    fontFeatures: const [
                                      FontFeature.tabularFigures()
                                    ],
                                    color: widget.isSolved
                                        ? const Color(0xFF2E7D32)
                                        : isSub
                                            ? const Color(0xFFC62828)
                                            : cs.onSurface,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                });

                final column = Column(
                  mainAxisAlignment: rowCount <= 6
                      ? MainAxisAlignment.center
                      : MainAxisAlignment.spaceEvenly,
                  children: rows,
                );

                return needsScroll
                    ? SingleChildScrollView(child: column)
                    : column;
              },
            ),
          ),
        ),
        Container(
          height: 2,
          margin: const EdgeInsets.only(top: 3, bottom: 3),
          color: widget.isSolved ? const Color(0xFF2E7D32) : cs.outline,
        ),
        if (widget.hintText != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              widget.hintText!,
              style: TextStyle(
                fontSize: 10,
                color: cs.onSurfaceVariant,
                height: 1.2,
              ),
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        if (widget.onSubmitAnswer != null) ...[
          _buildSubmitButton(cs),
          if (highlightOn) const SizedBox(height: 3),
        ],
        if (highlightOn)
          Row(
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: OutlinedButton(
                  key: const Key('rail_prev_row'),
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: activeIdx > 0
                      ? () => widget.onActiveRowChanged(activeIdx - 1)
                      : null,
                  child: const Icon(LucideIcons.chevronUp, size: 14),
                ),
              ),
              Expanded(
                child: Text(
                  '${activeIdx + 1}/$rowCount',
                  key: const Key('rail_row_counter'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              SizedBox(
                width: 24,
                height: 24,
                child: OutlinedButton(
                  key: const Key('rail_next_row'),
                  style: OutlinedButton.styleFrom(padding: EdgeInsets.zero),
                  onPressed: activeIdx < rowCount - 1
                      ? () => widget.onActiveRowChanged(activeIdx + 1)
                      : null,
                  child: const Icon(LucideIcons.chevronDown, size: 14),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
