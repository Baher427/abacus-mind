import 'dart:math' as math;
import 'dart:ui' show lerpDouble;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/engine/bead_motion_plan.dart';
import '../../core/theme/soroban_theme.dart';
import 'abacus_geometry.dart';

/// Repaint-isolated overlay drawing active column highlights, moving bead focus
/// rings, and geometry-bound directional arrows synchronized strictly to the
/// shared [AbacusGeometry] and [BeadMotionSnapshot] timeline.
class AbacusAnnotationOverlay extends StatelessWidget {
  const AbacusAnnotationOverlay({
    super.key,
    required this.geometry,
    required this.motionListenable,
    required this.stepHighlightRods,
    required this.theme,
  });

  final AbacusGeometry geometry;
  final ValueListenable<BeadMotionSnapshot?> motionListenable;
  final Set<int> stepHighlightRods;
  final SorobanThemeData theme;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: IgnorePointer(
        child: CustomPaint(
          key: const Key('abacus_annotation_overlay'),
          size: Size(geometry.boardInnerW, geometry.boardInnerH),
          painter: AbacusAnnotationPainter(
            geometry: geometry,
            motionListenable: motionListenable,
            stepHighlightRods: stepHighlightRods,
            theme: theme,
          ),
        ),
      ),
    );
  }
}

/// CustomPainter consuming strictly [AbacusGeometry] coordinates (zero
/// hardcoded positions, zero `GlobalKey` polling).
class AbacusAnnotationPainter extends CustomPainter {
  AbacusAnnotationPainter({
    required this.geometry,
    required this.motionListenable,
    required this.stepHighlightRods,
    required this.theme,
  }) : super(repaint: motionListenable);

  final AbacusGeometry geometry;
  final ValueListenable<BeadMotionSnapshot?> motionListenable;
  final Set<int> stepHighlightRods;
  final SorobanThemeData theme;

  static const Color _towardBeamColor = Color(0xFF2DD4BF); // Bright teal
  static const Color _awayFromBeamColor = Color(0xFFFB923C); // Warm coral-amber

  @override
  void paint(Canvas canvas, Size size) {
    final snap = motionListenable.value;
    final activeRod = snap?.activeRodIndex;

    // 1. Active column highlighting driven directly by AbacusGeometry.
    final baseHighlightPaint = Paint()..style = PaintingStyle.fill;
    final borderPaint = Paint()..style = PaintingStyle.stroke;

    for (final r in stepHighlightRods) {
      if (r < 0 || r >= geometry.rodCount || r == activeRod) continue;
      final col = geometry.rodColumnRect(r).deflate(1.5);
      baseHighlightPaint.color = theme.activeGlow.withValues(alpha: 0.08);
      canvas.drawRRect(
        RRect.fromRectAndRadius(col, const Radius.circular(6)),
        baseHighlightPaint,
      );
    }

    if (activeRod != null && activeRod >= 0 && activeRod < geometry.rodCount) {
      final col = geometry.rodColumnRect(activeRod).deflate(1.0);
      final colRRect = RRect.fromRectAndRadius(col, const Radius.circular(7));
      final actionColor = snap?.activeAction?.direction ==
              BeadMotionDirection.awayFromBeam
          ? _awayFromBeamColor
          : _towardBeamColor;

      // Soft luminous vertical band on the active rod.
      baseHighlightPaint.color = actionColor.withValues(alpha: 0.14);
      canvas.drawRRect(colRRect, baseHighlightPaint);

      // Crisp border framing the active column.
      borderPaint
        ..color = actionColor.withValues(alpha: 0.78)
        ..strokeWidth = 2.0;
      canvas.drawRRect(colRRect, borderPaint);

      // Glowing top & bottom anchor bars for instant child readability.
      final capPaint = Paint()
        ..color = actionColor
        ..style = PaintingStyle.fill;
      final barW = math.min(col.width * 0.62, 34.0);
      final barLeft = col.center.dx - barW * 0.5;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(barLeft, col.top + 1.0, barW, 3.2),
          const Radius.circular(2),
        ),
        capPaint,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(barLeft, col.bottom - 4.2, barW, 3.2),
          const Radius.circular(2),
        ),
        capPaint,
      );
    }

    if (snap == null) return;

    // 2. Subtle preview chevrons for upcoming queued moves in the same step.
    final activeIdx = snap.activeActionIndex;
    if (activeIdx != null && snap.progress < 0.99) {
      for (var i = activeIdx + 1; i < snap.actions.length; i++) {
        final next = snap.actions[i];
        if (next.rodIndex < 0 || next.rodIndex >= geometry.rodCount) continue;
        final color = next.direction == BeadMotionDirection.towardBeam
            ? _towardBeamColor
            : _awayFromBeamColor;
        final fromY = geometry.slotTopY(next.slot, next.fromActive);
        final toY = geometry.slotTopY(next.slot, next.toActive);
        final cx = geometry.rodCenterX(next.rodIndex);
        final movingDown = toY > fromY;
        final midY = (fromY + toY) * 0.5 + geometry.beadH * 0.5;
        _drawMiniChevron(
          canvas,
          center: Offset(cx, midY),
          pointingDown: movingDown,
          color: color.withValues(alpha: 0.45),
          size: (geometry.beadW * 0.16).clamp(4.0, 7.5),
        );
      }
    }

    // 3. Moving bead focus ring & high-contrast geometry-bound arrow.
    final action = snap.activeAction;
    if (action == null ||
        action.rodIndex < 0 ||
        action.rodIndex >= geometry.rodCount) {
      return;
    }

    final actionColor = action.direction == BeadMotionDirection.towardBeam
        ? _towardBeamColor
        : _awayFromBeamColor;
    final fromTopY = geometry.slotTopY(action.slot, action.fromActive);
    final toTopY = geometry.slotTopY(action.slot, action.toActive);
    final curTopY = lerpDouble(fromTopY, toTopY, snap.activeActionProgress)!;
    final movingDown = toTopY > fromTopY;
    final cx = geometry.rodCenterX(action.rodIndex);

    // Focus ring wrapping the moving bead at its exact interpolated position.
    final beadRect = geometry.beadRectAtY(action.rodIndex, curTopY).inflate(2.5);
    final ringRRect = RRect.fromRectAndRadius(
      beadRect,
      Radius.circular(beadRect.height * 0.5),
    );
    final ringHalo = Paint()
      ..color = Colors.black.withValues(alpha: 0.55)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.2;
    final ringPaint = Paint()
      ..color = actionColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    canvas.drawRRect(ringRRect, ringHalo);
    canvas.drawRRect(ringRRect, ringPaint);

    // Arrow shaft anchored strictly from the moving bead edge toward its
    // destination slot along the rod center X.
    final arrowStartY = movingDown
        ? (beadRect.bottom + 2.0)
        : (beadRect.top - 2.0);
    final destEdgeY = movingDown
        ? (toTopY + geometry.beadH - 1.0)
        : (toTopY + 1.0);
    final travelLen = (destEdgeY - arrowStartY).abs();

    // If the bead is almost at destination, keep a compact crisp directional
    // arrow anchored centered on the bead's leading edge so it remains clear.
    final effectiveLen = math.max(travelLen, (geometry.beadH * 0.92).clamp(14.0, 28.0));
    final rawTipY = movingDown
        ? (arrowStartY + effectiveLen)
        : (arrowStartY - effectiveLen);
    final clampedTipY = rawTipY.clamp(6.0, geometry.boardInnerH - 6.0);
    final shaftStartY = movingDown
        ? math.min(arrowStartY, clampedTipY - 12.0).clamp(4.0, geometry.boardInnerH - 14.0)
        : math.max(arrowStartY, clampedTipY + 12.0).clamp(14.0, geometry.boardInnerH - 4.0);

    _drawDirectionalArrow(
      canvas,
      from: Offset(cx, shaftStartY),
      to: Offset(cx, clampedTipY),
      color: actionColor,
      strokeWidth: (geometry.beadW * 0.085).clamp(2.8, 4.8),
      headSize: (geometry.beadW * 0.24).clamp(8.5, 14.0),
    );
  }

  void _drawDirectionalArrow(
    Canvas canvas, {
    required Offset from,
    required Offset to,
    required Color color,
    required double strokeWidth,
    required double headSize,
  }) {
    final dx = to.dx - from.dx;
    final dy = to.dy - from.dy;
    final len = math.sqrt(dx * dx + dy * dy);
    if (len < 4.0) return;

    final dir = dy >= 0 ? 1.0 : -1.0;
    final shaftEnd = Offset(to.dx, to.dy - dir * headSize * 0.55);

    final headPath = Path()
      ..moveTo(to.dx, to.dy)
      ..lineTo(to.dx - headSize * 0.72, to.dy - dir * headSize)
      ..lineTo(to.dx + headSize * 0.72, to.dy - dir * headSize)
      ..close();

    // Dark high-contrast halo for crisp visibility over both gold and navy beads.
    final haloStroke = Paint()
      ..color = Colors.black.withValues(alpha: 0.65)
      ..strokeWidth = strokeWidth + 3.0
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final haloFill = Paint()
      ..color = Colors.black.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeJoin = StrokeJoin.round;

    final mainStroke = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final mainFill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    canvas.drawLine(from, shaftEnd, haloStroke);
    canvas.drawPath(headPath, haloFill);
    canvas.drawLine(from, shaftEnd, mainStroke);
    canvas.drawPath(headPath, mainFill);
  }

  void _drawMiniChevron(
    Canvas canvas, {
    required Offset center,
    required bool pointingDown,
    required Color color,
    required double size,
  }) {
    final dir = pointingDown ? 1.0 : -1.0;
    final path = Path()
      ..moveTo(center.dx - size, center.dy - dir * size * 0.55)
      ..lineTo(center.dx, center.dy + dir * size * 0.55)
      ..lineTo(center.dx + size, center.dy - dir * size * 0.55);
    final p = Paint()
      ..color = color
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, p);
  }

  @override
  bool shouldRepaint(covariant AbacusAnnotationPainter oldDelegate) =>
      oldDelegate.geometry != geometry ||
      oldDelegate.theme != theme ||
      oldDelegate.motionListenable != motionListenable ||
      !setEquals(oldDelegate.stepHighlightRods, stepHighlightRods);
}
