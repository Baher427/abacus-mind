import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/engine/soroban_problem_generator.dart';
import '../../core/theme/soroban_theme.dart';

/// Display mode for [VerticalQuestionRail].
enum VerticalRailMode {
  /// Practice / Challenge / Relax mode: includes highlight toggle, optional
  /// hint, Submit (`تحقق`) button, and `↑ 1/15 ↓` stepper.
  practice,

  /// Walkthrough Explanation mode: synced row-by-row with playback steps,
  /// supports tap-to-jump navigation, and omits submit / highlight toggle.
  walkthrough,
}

/// Shared, readable, auto-centering vertical arithmetic column (Mitorizan /
/// Anzan) used across Challenge, Relax, and Walkthrough Explanation screens.
///
/// Key guarantees:
/// - **Strict legibility floor:** never shrinks 8–15+ row numbers down to tiny
///   text (`>= 17.5sp` normal, `>= 21.0sp` bold active on phones; scales up on
///   tablets).
/// - **Auto-centering `ListView.builder`:** deterministically centers the
///   active row with smooth scrolling while letting students freely scroll
///   up/down at any time to peek at previous or upcoming rows.
/// - **LTR numeric safety:** minus signs (`− 99`, `-89`) always render to the
///   left of digits even inside Arabic RTL locales.
/// - **Zero clipping under banners:** wraps the scrollable window in `Expanded`
///   so header, submit button, and row counter never clip on `640×360` or
///   `568×320`.
class VerticalQuestionRail extends StatefulWidget {
  const VerticalQuestionRail({
    super.key,
    required this.terms,
    required this.theme,
    required this.rowHighlightEnabled,
    required this.activeRowIndex,
    required this.onActiveRowChanged,
    required this.onToggleRowHighlight,
    this.mode = VerticalRailMode.practice,
    this.allCompleted = false,
    this.onSubmitAnswer,
    this.submitLabel,
    this.wrongFeedbackTick = 0,
    this.isSolved = false,
    this.subtitle,
    this.hintText,
    this.compactHorizontal = false,
    this.portraitHeight,
  });

  final List<VerticalTerm> terms;
  final SorobanThemeData theme;
  final bool rowHighlightEnabled;
  final int activeRowIndex;
  final ValueChanged<int> onActiveRowChanged;
  final VoidCallback onToggleRowHighlight;
  final VerticalRailMode mode;
  final bool allCompleted;
  final VoidCallback? onSubmitAnswer;
  final String? submitLabel;
  final int wrongFeedbackTick;
  final bool isSolved;
  final String? subtitle;
  final String? hintText;
  final bool compactHorizontal;
  final double? portraitHeight;

  /// Computes a comfortable, legible single-column rail width for [terms]
  /// while guaranteeing the Soroban board retains generous horizontal space.
  static double idealRailWidth(
    List<VerticalTerm> terms, {
    required bool rowHighlightEnabled,
    String? hintText,
    double? availableWidth,
    double? availableHeight,
    bool isTablet = false,
    bool compactWalkthrough = false,
    bool isWalkthrough = false,
  }) {
    var maxDigits = 1;
    for (final t in terms) {
      final len = t.value.abs().toString().length;
      if (len > maxDigits) maxDigits = len;
    }

    if (hintText != null && hintText.isNotEmpty) {
      final raw = isTablet ? 188.0 : 152.0;
      return availableWidth != null
          ? raw.clamp(112.0, availableWidth * 0.30)
          : raw;
    }
    final double phoneBase = maxDigits <= 2
        ? 104.0
        : maxDigits == 3
            ? 118.0
            : maxDigits == 4
                ? 132.0
                : 148.0;
    final double tabletBase = maxDigits <= 2
        ? 142.0
        : maxDigits == 3
            ? 158.0
            : maxDigits == 4
                ? 176.0
                : 196.0;
    var target = isTablet ? tabletBase : phoneBase;
    if (compactWalkthrough && !isTablet && target > 120.0 && maxDigits <= 3) {
      target = 108.0;
    }
    if (rowHighlightEnabled && target < 104.0) target = 104.0;
    if (availableWidth != null) {
      final maxAllowed = availableWidth * 0.24;
      final minAllowed = availableWidth < 680 ? 96.0 : 104.0;
      return target.clamp(minAllowed, maxAllowed.clamp(minAllowed, 210.0));
    }
    return target;
  }

  /// Normal (non-active) row font size respecting strict legibility floors.
  static double normalFontSizeFor({required bool isTablet}) =>
      isTablet ? 21.0 : 17.5;

  /// Active row font size respecting strict bold legibility floors.
  static double activeFontSizeFor({required bool isTablet}) =>
      isTablet ? 25.0 : 21.0;

  @override
  State<VerticalQuestionRail> createState() => _VerticalQuestionRailState();
}

class _VerticalQuestionRailState extends State<VerticalQuestionRail> {
  final ScrollController _scrollController = ScrollController();
  bool _wrongActive = false;
  double _lastViewportH = 0;
  double _lastRowExtent = 0;
  bool _didInitialCenter = false;

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  void didUpdateWidget(covariant VerticalQuestionRail oldWidget) {
    super.didUpdateWidget(oldWidget);
    final shouldRecenter = oldWidget.activeRowIndex != widget.activeRowIndex ||
        oldWidget.terms != widget.terms ||
        oldWidget.allCompleted != widget.allCompleted ||
        oldWidget.rowHighlightEnabled != widget.rowHighlightEnabled;
    if (shouldRecenter) {
      _scheduleCenterOnActive(animate: _didInitialCenter);
    }
    if (widget.wrongFeedbackTick != oldWidget.wrongFeedbackTick &&
        widget.wrongFeedbackTick > 0) {
      setState(() => _wrongActive = true);
      Future<void>.delayed(const Duration(milliseconds: 380), () {
        if (mounted) setState(() => _wrongActive = false);
      });
    }
  }

  void _scheduleCenterOnActive({required bool animate}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scrollController.hasClients) return;
      _centerOnActiveNow(animate: animate);
    });
  }

  void _centerOnActiveNow({required bool animate}) {
    if (!_scrollController.hasClients || _lastRowExtent <= 0) return;
    final rowCount = widget.terms.length;
    if (rowCount == 0) return;
    final targetIdx = widget.allCompleted
        ? rowCount - 1
        : widget.activeRowIndex.clamp(0, rowCount - 1);
    final viewportH = _scrollController.position.viewportDimension;
    final maxOffset = _scrollController.position.maxScrollExtent;
    final desired = (targetIdx * _lastRowExtent) - (viewportH - _lastRowExtent) * 0.5;
    final clamped = desired.clamp(0.0, maxOffset);

    if ((_scrollController.offset - clamped).abs() < 0.5) return;
    if (animate) {
      _scrollController.animateTo(
        clamped,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scrollController.jumpTo(clamped);
    }
  }

  Widget _buildSubmitButton(ColorScheme cs, {bool compact = false}) {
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
      height: compact ? 30 : 32,
      child: Material(
        color: bg,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          key: const Key('submit_answer_button'),
          borderRadius: BorderRadius.circular(9),
          onTap: widget.isSolved ? null : widget.onSubmitAnswer,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(LucideIcons.check, size: 14, color: fg),
                if (widget.submitLabel != null) ...[
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      widget.submitLabel!,
                      style: TextStyle(
                        color: fg,
                        fontSize: compact ? 11.5 : 12.0,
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

  bool get _isPureBinaryMultDiv =>
      widget.terms.length == 2 &&
      widget.terms.any((t) => t.operatorSymbol != null);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final screenW = MediaQuery.sizeOf(context).width;
    final isTablet = screenW >= 900 ||
        (MediaQuery.sizeOf(context).shortestSide >= 600);
    final isWalkthrough = widget.mode == VerticalRailMode.walkthrough;

    final card = Card(
      key: Key(
        isWalkthrough
            ? 'walkthrough_vertical_column'
            : 'practice_vertical_column',
      ),
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: widget.isSolved
              ? const Color(0xFF2E7D32)
              : _wrongActive
                  ? cs.error
                  : (isWalkthrough
                      ? widget.theme.primary.withValues(alpha: 0.42)
                      : cs.outlineVariant.withValues(alpha: 0.72)),
          width: (widget.isSolved || _wrongActive) ? 2.0 : 1.0,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: widget.compactHorizontal ? 8 : 6,
          vertical: widget.compactHorizontal ? 6 : 6,
        ),
        child: widget.compactHorizontal && _isPureBinaryMultDiv
            ? _buildCompactBinaryStrip(cs)
            : _buildVerticalRail(
                context,
                cs,
                isTablet: isTablet,
                isWalkthrough: isWalkthrough,
              ),
      ),
    );

    if (widget.compactHorizontal && !_isPureBinaryMultDiv) {
      return SizedBox(
        height: widget.portraitHeight ?? 148.0,
        width: double.infinity,
        child: card,
      );
    }
    return card;
  }

  Widget _buildCompactBinaryStrip(ColorScheme cs) {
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
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: widget.isSolved ? const Color(0xFF2E7D32) : cs.onSurface,
                ),
              ),
            ),
          ),
        ),
        if (widget.onSubmitAnswer != null) ...[
          const SizedBox(width: 8),
          _buildSubmitButton(cs, compact: true),
        ],
      ],
    );
  }

  Widget _buildVerticalRail(
    BuildContext context,
    ColorScheme cs, {
    required bool isTablet,
    required bool isWalkthrough,
  }) {
    final rowCount = widget.terms.length;
    final highlightOn = isWalkthrough || widget.rowHighlightEnabled;
    final activeIdx = widget.activeRowIndex;
    final theme = widget.theme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(0.85, 1.5);
    final normalFont = VerticalQuestionRail.normalFontSizeFor(isTablet: isTablet);
    final activeFont = VerticalQuestionRail.activeFontSizeFor(isTablet: isTablet);
    final rowExtent = ((activeFont * 1.26) + 12.0) *
        (textScale > 1.0 ? 1.0 + (textScale - 1.0) * 0.45 : 1.0);
    final clampedExtent = rowExtent.clamp(36.0, 56.0);

    final activeBg = isDark
        ? Color.alphaBlend(
            theme.primary.withValues(alpha: 0.22),
            const Color(0xFF101828),
          )
        : theme.primary.withValues(alpha: 0.16);
    final completedColor = isDark
        ? const Color(0xFF4ADE80)
        : const Color(0xFF15803D);

    final showFooterStepper = !isWalkthrough && highlightOn;
    final showSubmit = !isWalkthrough && widget.onSubmitAnswer != null;
    final isLandscapeTight = !widget.compactHorizontal &&
        MediaQuery.sizeOf(context).height <= 380;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Compact header (`15 صف` + optional highlight toggle in practice mode)
        Row(
          children: [
            const SizedBox(width: 2),
            Expanded(
              child: Text(
                widget.subtitle ?? '$rowCount',
                key: const Key('rail_header_label'),
                style: TextStyle(
                  fontSize: isTablet ? 12.5 : 11.5,
                  fontWeight: FontWeight.w800,
                  color: widget.isSolved ? const Color(0xFF2E7D32) : cs.primary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (!isWalkthrough)
              InkWell(
                key: const Key('rail_highlight_toggle'),
                borderRadius: BorderRadius.circular(6),
                onTap: widget.onToggleRowHighlight,
                child: Padding(
                  padding: const EdgeInsets.all(3),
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
        // Large, crisp single-column equation list that ALWAYS auto-centers
        // smoothly on the active row (`Curves.easeOutCubic`), even silently
        // when visual Focus/Tracking highlight is OFF.
        Expanded(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final viewportH = constraints.maxHeight;
                if ((_lastViewportH - viewportH).abs() > 1.0 ||
                    (_lastRowExtent - clampedExtent).abs() > 0.5 ||
                    !_didInitialCenter) {
                  final animate = _didInitialCenter;
                  _lastViewportH = viewportH;
                  _lastRowExtent = clampedExtent;
                  _didInitialCenter = true;
                  _scheduleCenterOnActive(animate: animate);
                }

                return ListView.builder(
                  key: Key(
                    isWalkthrough
                        ? 'walkthrough_vertical_list'
                        : 'practice_vertical_list',
                  ),
                  controller: _scrollController,
                  physics: const BouncingScrollPhysics(
                    parent: AlwaysScrollableScrollPhysics(),
                  ),
                  itemCount: rowCount,
                  itemExtent: clampedExtent,
                  padding: const EdgeInsets.symmetric(vertical: 2),
                  itemBuilder: (context, i) {
                    final term = widget.terms[i];
                    final isFocused = highlightOn &&
                        !widget.allCompleted &&
                        activeIdx >= 0 &&
                        i == activeIdx;
                    final isCompleted = highlightOn &&
                        (widget.allCompleted ||
                            (activeIdx >= 0 && i < activeIdx));
                    final isAlt = i.isOdd;
                    final showSign =
                        term.operatorSymbol != null || term.isSubtract;
                    final isSub = term.isSubtract;
                    final rowFont = isFocused ? activeFont : normalFont;
                    final numText = SorobanBoard.formatBigInt(term.value);
                    final subColor = isDark
                        ? const Color(0xFFF87171)
                        : const Color(0xFFC62828);
                    final textColor = widget.isSolved
                        ? const Color(0xFF2E7D32)
                        : isSub
                            ? subColor
                            : cs.onSurface;

                    return GestureDetector(
                      key: Key(
                        isWalkthrough
                            ? 'walkthrough_row_$i'
                            : 'question_row_$i',
                      ),
                      behavior: HitTestBehavior.opaque,
                      onTap: highlightOn
                          ? () => widget.onActiveRowChanged(i)
                          : null,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 1.5),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 140),
                          curve: Curves.easeOutCubic,
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          decoration: BoxDecoration(
                            color: isFocused
                                ? activeBg
                                : (isAlt && !isCompleted
                                    ? cs.surfaceContainerHighest
                                        .withValues(alpha: isDark ? 0.36 : 0.48)
                                    : Colors.transparent),
                            borderRadius: BorderRadius.circular(8),
                            border: isFocused
                                ? Border.all(color: theme.primary, width: 1.8)
                                : Border.all(
                                    color: Colors.transparent,
                                    width: 1.8,
                                  ),
                          ),
                          child: Row(
                            children: [
                              if (isCompleted)
                                Icon(
                                  LucideIcons.check,
                                  size: isTablet ? 14 : 12.5,
                                  color: completedColor.withValues(alpha: 0.85),
                                )
                              else if (isWalkthrough)
                                SizedBox(
                                  width: isTablet ? 18 : 15,
                                  child: Text(
                                    '${i + 1}',
                                    style: TextStyle(
                                      fontSize: isTablet ? 11.0 : 10.0,
                                      fontWeight: isFocused
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                      color: isFocused
                                          ? theme.primary
                                          : cs.onSurfaceVariant
                                              .withValues(alpha: 0.55),
                                      fontFeatures: const [
                                        FontFeature.tabularFigures(),
                                      ],
                                    ),
                                  ),
                                ),
                              Expanded(
                                child: Opacity(
                                  opacity: isCompleted ? 0.46 : 1.0,
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      textDirection: TextDirection.ltr,
                                      children: [
                                        if (showSign) ...[
                                          Text(
                                            term.signLabel,
                                            textDirection: TextDirection.ltr,
                                            style: TextStyle(
                                              fontSize: rowFont * 0.90,
                                              fontWeight: FontWeight.w900,
                                              height: 1.0,
                                              color: isSub
                                                  ? subColor
                                                  : (term.operatorSymbol != null
                                                      ? cs.primary
                                                      : cs.onSurfaceVariant),
                                            ),
                                          ),
                                          const SizedBox(width: 3),
                                        ],
                                        Text(
                                          numText,
                                          key: Key(
                                            isWalkthrough
                                                ? 'walkthrough_row_text_$i'
                                                : 'question_row_text_$i',
                                          ),
                                          textDirection: TextDirection.ltr,
                                          style: TextStyle(
                                            fontSize: rowFont,
                                            fontWeight: isFocused
                                                ? FontWeight.w900
                                                : FontWeight.w800,
                                            height: 1.0,
                                            decoration: isCompleted
                                                ? TextDecoration.lineThrough
                                                : null,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures(),
                                            ],
                                            color: textColor,
                                          ),
                                        ),
                                      ],
                                    ),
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
              },
            ),
          ),
        ),
        if (!isWalkthrough) ...[
          Container(
            height: 1.5,
            margin: EdgeInsets.symmetric(vertical: isLandscapeTight ? 2 : 3),
            color: widget.isSolved ? const Color(0xFF2E7D32) : cs.outline,
          ),
          if (widget.hintText != null && !isLandscapeTight)
            Padding(
              padding: const EdgeInsets.only(bottom: 3),
              child: Text(
                widget.hintText!,
                style: TextStyle(
                  fontSize: 10.5,
                  color: cs.onSurfaceVariant,
                  height: 1.2,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          if (showSubmit) ...[
            _buildSubmitButton(cs, compact: isLandscapeTight),
            if (showFooterStepper) SizedBox(height: isLandscapeTight ? 2 : 3),
          ],
          if (showFooterStepper)
            Row(
              children: [
                SizedBox(
                  width: 24,
                  height: isLandscapeTight ? 22 : 24,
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
                  child: Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      '${(activeIdx + 1).clamp(1, rowCount)}/$rowCount',
                      key: const Key('rail_row_counter'),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        fontFeatures: [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 24,
                  height: isLandscapeTight ? 22 : 24,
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
      ],
    );
  }
}
