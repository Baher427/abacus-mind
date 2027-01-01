import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/engine/explanation_tokens.dart';

/// Word-by-word progressive narration renderer tightly synchronized to
/// [progressListenable] (`WalkthroughPlaybackController.stepProgress`).
///
/// Guarantees:
/// - **Arabic ligatures protected:** Renders whole Arabic words (never
///   letter-by-letter) in deterministic RTL [Wrap] order — completely immune to
///   Flutter's `RenderParagraph` multi-`WidgetSpan` BiDi reordering bug.
/// - **Zero layout shift (Zero Jitter):** Pre-reserves the entire sentence's
///   geometry from frame 0 using `Colors.transparent` / `Opacity(opacity: 0.0)`
///   so lines never jump and card height never changes during reveal.
/// - **Font-independent LTR equation isolation:** Every inline math equation is
///   rendered as an atomic pill wrapped in `Directionality(textDirection: ltr)`
///   with explicit `textDirection: TextDirection.ltr` on the `Text` so formulas
///   like `2 × 86 = 172` and `+10 − 2` never flip or wrap mid-equation.
class ProgressiveExplanationText extends StatefulWidget {
  const ProgressiveExplanationText({
    super.key,
    required this.text,
    required this.progressListenable,
    required this.revealedAllListenable,
    required this.style,
    required this.accentColor,
    required this.isDark,
    this.revealEndFraction = 0.88,
  });

  final String text;
  final ValueListenable<double> progressListenable;
  final ValueListenable<bool> revealedAllListenable;
  final TextStyle style;
  final Color accentColor;
  final bool isDark;

  /// Normalized step progress (`0..1`) at which the final word finishes
  /// revealing so learners can read the complete line while beads settle.
  final double revealEndFraction;

  @override
  State<ProgressiveExplanationText> createState() =>
      _ProgressiveExplanationTextState();
}

class _ProgressiveExplanationTextState
    extends State<ProgressiveExplanationText> {
  late List<ExplanationToken> _tokens;
  late Listenable _merged;

  @override
  void initState() {
    super.initState();
    _tokens = tokenizeExplanation(widget.text);
    _merged = Listenable.merge([
      widget.progressListenable,
      widget.revealedAllListenable,
    ]);
  }

  @override
  void didUpdateWidget(covariant ProgressiveExplanationText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _tokens = tokenizeExplanation(widget.text);
    }
    if (oldWidget.progressListenable != widget.progressListenable ||
        oldWidget.revealedAllListenable != widget.revealedAllListenable) {
      _merged = Listenable.merge([
        widget.progressListenable,
        widget.revealedAllListenable,
      ]);
    }
  }

  int _visibleCount(double progress, bool revealedAll) {
    final total = _tokens.length;
    if (total == 0) return 0;
    if (revealedAll || progress >= widget.revealEndFraction) return total;
    final norm = (progress / widget.revealEndFraction).clamp(0.0, 1.0);
    return (norm * total).ceil().clamp(1, total);
  }

  static final RegExp _signedNumberRegex = RegExp(r'^([+−\-])(\d[\d,\.]*)$');

  List<String> _atomicMathParts(String expr) {
    final parts = <String>[];
    for (final raw in expr.split(RegExp(r'\s+'))) {
      if (raw.isEmpty) continue;
      final signed = _signedNumberRegex.firstMatch(raw);
      if (signed != null) {
        parts.add(signed.group(1)!);
        parts.add(signed.group(2)!);
      } else {
        parts.add(raw);
      }
    }
    return parts;
  }

  Widget _buildMathPill(String text, bool isVisible) {
    final fontSize = ((widget.style.fontSize ?? 13.0) - 0.6).clamp(10.0, 20.0);
    final bg = widget.isDark
        ? Color.alphaBlend(
            widget.accentColor.withValues(alpha: 0.22),
            const Color(0xFF0E1525),
          )
        : widget.accentColor.withValues(alpha: 0.14);
    final borderColor = widget.isDark
        ? Color.lerp(widget.accentColor, Colors.white, 0.35)!
            .withValues(alpha: 0.45)
        : widget.accentColor.withValues(alpha: 0.40);
    final fg = widget.isDark
        ? Color.lerp(widget.accentColor, Colors.white, 0.55)!
        : Color.lerp(widget.accentColor, Colors.black, 0.38)!;
    final pillTextStyle = widget.style.copyWith(
      color: fg,
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      height: 1.15,
      fontFeatures: const [FontFeature.tabularFigures()],
    );
    final parts = _atomicMathParts(text);
    final rowChildren = <Widget>[];
    for (var i = 0; i < parts.length; i++) {
      final p = parts[i];
      rowChildren.add(
        Text(
          p,
          textDirection: TextDirection.ltr,
          maxLines: 1,
          softWrap: false,
          style: pillTextStyle,
        ),
      );
      if (i < parts.length - 1) {
        final isUnarySign = p == '+' || p == '−' || p == '-';
        final prevIsOp = i == 0 ||
            parts[i - 1] == '=' ||
            parts[i - 1] == '÷' ||
            parts[i - 1] == '×' ||
            parts[i - 1] == '<' ||
            parts[i - 1] == '>' ||
            parts[i - 1] == '≈' ||
            parts[i - 1] == '≥' ||
            parts[i - 1] == '≤';
        final gap = (isUnarySign && prevIsOp) ? 0.5 : 3.0;
        rowChildren.add(SizedBox(width: gap));
      }
    }

    return Opacity(
      opacity: isVisible ? 1.0 : 0.0,
      child: Directionality(
        key: Key('inline_math_equation_$text'),
        textDirection: TextDirection.ltr,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 5.5, vertical: 1.0),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(color: borderColor, width: 0.75),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            textDirection: TextDirection.ltr,
            children: rowChildren,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final baseDir = Directionality.of(context);
    final hiddenStyle = widget.style.copyWith(color: Colors.transparent);
    final fontSize = widget.style.fontSize ?? 13.0;
    final wordGap = (fontSize * 0.26).clamp(3.0, 5.0);

    return AnimatedBuilder(
      key: const Key('progressive_explanation_rich_text'),
      animation: _merged,
      builder: (context, _) {
        final progress = widget.progressListenable.value;
        final revealedAll = widget.revealedAllListenable.value;
        final visibleCount = _visibleCount(progress, revealedAll);

        final children = <Widget>[];
        for (var i = 0; i < _tokens.length; i++) {
          final tok = _tokens[i];
          final isVis = i < visibleCount;
          if (tok.kind == ExplanationTokenKind.mathEquation) {
            children.add(_buildMathPill(tok.text, isVis));
          } else {
            children.add(
              Text(
                tok.text,
                textDirection: baseDir,
                style: isVis ? widget.style : hiddenStyle,
              ),
            );
          }
          if (tok.trailingSpace && i < _tokens.length - 1) {
            children.add(SizedBox(width: wordGap));
          }
        }

        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: Wrap(
            textDirection: baseDir,
            alignment: WrapAlignment.start,
            crossAxisAlignment: WrapCrossAlignment.center,
            runSpacing: 3.5,
            children: children,
          ),
        );
      },
    );
  }
}
