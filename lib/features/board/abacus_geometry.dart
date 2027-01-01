import 'dart:math' as math;
import 'dart:ui';

import '../../core/engine/soroban_rod.dart';

/// Immutable single-source-of-truth coordinate calculator for the Japanese
/// Soroban playfield.
///
/// Both the bead renderer ([SorobanWidget]) and the dynamic annotation overlay
/// ([AbacusAnnotationOverlay]) consume the exact same [AbacusGeometry] instance
/// so arrows, moving bead halos, and active column highlights align pixel-for-
/// pixel with zero hardcoded offsets and zero `GlobalKey` polling.
class AbacusGeometry {
  const AbacusGeometry({
    required this.rodCount,
    required this.framePad,
    required this.rodW,
    required this.beadW,
    required this.boardInnerW,
    required this.boardInnerH,
    required this.heavenDeckH,
    required this.beamH,
    required this.beadH,
    required this.heavenTravel,
    required this.earthSlotGap,
    required this.earthDeckTop,
    required this.zoneHeaderH,
    required this.labelHeaderH,
    required this.headerGap,
    required this.digitFooterH,
    required this.footerGap,
    required this.effectiveShowPlaces,
    required this.effectiveShowDigits,
  });

  /// Maximum natural width-to-height aspect ratio for a 3D Soroban bead so
  /// wide boards (e.g. 7-column landscape) never stretch beads flat.
  static const double maxBeadAspectRatio = 2.10;
  static const double minBeadAspectRatio = 1.58;

  final int rodCount;
  final double framePad;
  final double rodW;
  final double beadW;
  final double boardInnerW;
  final double boardInnerH;
  final double heavenDeckH;
  final double beamH;
  final double beadH;
  final double heavenTravel;
  final double earthSlotGap;
  final double earthDeckTop;
  final double zoneHeaderH;
  final double labelHeaderH;
  final double headerGap;
  final double digitFooterH;
  final double footerGap;
  final bool effectiveShowPlaces;
  final bool effectiveShowDigits;

  double get effectiveTotalW => boardInnerW + framePad * 2;
  double get beamCenterY => heavenDeckH + beamH * 0.5;
  Rect get beamRect => Rect.fromLTWH(0, heavenDeckH, boardInnerW, beamH);
  double get beadAspectRatio => beadH > 0 ? beadW / beadH : 1.0;

  /// Computes deterministic playfield geometry from layout constraints.
  factory AbacusGeometry.compute({
    required double maxWidth,
    required double maxHeight,
    required int rodCount,
    required bool compact,
    required bool showPlaceValues,
    required bool showRodDigits,
    required bool hasZones,
    required double textScale,
  }) {
    final safeW = maxWidth.isFinite ? maxWidth : 480.0;
    final framePad = compact ? 5.0 : (safeW < 460 ? 6.0 : 10.0);
    final maxAvailInnerW = (safeW - framePad * 2).clamp(110.0, 1360.0);

    final previewRodW = maxAvailInnerW / rodCount;
    final effectiveShowPlaces = showPlaceValues && !compact && previewRodW >= 20.0;
    final effectiveShowDigits = showRodDigits && !compact && previewRodW >= 18.0;

    final effectiveHasZones = hasZones && !compact;
    final zoneHeaderH =
        effectiveHasZones ? (22.0 * textScale).clamp(22.0, 32.0) : 0.0;
    final labelHeaderH =
        effectiveShowPlaces ? (18.0 * textScale).clamp(18.0, 26.0) : 0.0;
    final headerGap = effectiveShowPlaces ? 2.0 : 0.0;
    final digitFooterH =
        effectiveShowDigits ? (22.0 * textScale).clamp(22.0, 30.0) : 0.0;
    final footerGap = effectiveShowDigits ? 3.0 : 0.0;

    final rawInnerH = (maxHeight -
            framePad * 2 -
            zoneHeaderH -
            labelHeaderH -
            headerGap -
            digitFooterH -
            footerGap)
        .clamp(64.0, compact ? 420.0 : 640.0)
        .toDouble();

    // Estimate bead height from available height first so bead width stays
    // strictly proportional to bead height across 5..13 rods.
    final estBeamH = (rawInnerH * 0.068).clamp(7.0, 19.0);
    final estEarthDeckH = (rawInnerH - estBeamH) * 0.70;
    final estBeadH = (estEarthDeckH / 5.05).clamp(8.5, 96.0);

    final maxBeadW = compact ? 58.0 : (safeW >= 900 ? 120.0 : 104.0);
    final maxBeadWFromHeight = estBeadH * maxBeadAspectRatio;
    final maxRodW = compact
        ? 64.0
        : (estBeadH * 3.40).clamp(72.0, 138.0);
    final boardInnerW = math
        .min(maxAvailInnerW, rodCount * maxRodW)
        .clamp(110.0, 1380.0)
        .toDouble();
    final rodW = boardInnerW / rodCount;

    final beadW = math
        .min(rodW * 0.90, maxBeadWFromHeight)
        .clamp(11.0, maxBeadW)
        .toDouble();
    final maxNaturalInnerH = (beadW * 0.62 * 5.35) / 0.70 + 24.0;
    final boardInnerH = rawInnerH
        .clamp(
          64.0,
          compact ? 420.0 : math.max(120.0, math.min(maxNaturalInnerH, 640.0)),
        )
        .toDouble();
    final beamH = (boardInnerH * 0.068).clamp(7.0, 19.0);
    final deckGap = boardInnerH - beamH;
    final heavenDeckH = deckGap * 0.30;
    final earthDeckH = deckGap * 0.70;
    final beadH =
        (earthDeckH / 5.05).clamp(8.5, beadW / minBeadAspectRatio).toDouble();
    final heavenTravel = (heavenDeckH - beadH).clamp(3.0, 180.0);
    final earthSlotGap = (earthDeckH - beadH * 4).clamp(3.0, 220.0);
    final earthDeckTop = heavenDeckH + beamH;

    return AbacusGeometry(
      rodCount: rodCount,
      framePad: framePad,
      rodW: rodW,
      beadW: beadW,
      boardInnerW: boardInnerW,
      boardInnerH: boardInnerH,
      heavenDeckH: heavenDeckH,
      beamH: beamH,
      beadH: beadH,
      heavenTravel: heavenTravel,
      earthSlotGap: earthSlotGap,
      earthDeckTop: earthDeckTop,
      zoneHeaderH: zoneHeaderH,
      labelHeaderH: labelHeaderH,
      headerGap: headerGap,
      digitFooterH: digitFooterH,
      footerGap: footerGap,
      effectiveShowPlaces: effectiveShowPlaces,
      effectiveShowDigits: effectiveShowDigits,
    );
  }

  /// Horizontal center X of [rodIndex] in playfield-local coordinates.
  double rodCenterX(int rodIndex) => (rodIndex + 0.5) * rodW;

  /// Full vertical bounding rect of column [rodIndex] in playfield coordinates.
  Rect rodColumnRect(int rodIndex) =>
      Rect.fromLTWH(rodIndex * rodW, 0, rodW, boardInnerH);

  /// Left edge X for every bead on [rodIndex].
  double beadLeft(int rodIndex) => rodIndex * rodW + (rodW - beadW) * 0.5;

  double heavenRestingTopY() => 0.0;
  double heavenActiveTopY() => heavenTravel;
  double heavenTopY(bool active) => active ? heavenTravel : 0.0;

  double earthTopY(int earthIndex, bool active) {
    final minTop = earthDeckTop + earthIndex * beadH;
    return active ? minTop : (minTop + earthSlotGap);
  }

  /// Top Y of bead slot (`0` = heaven bead, `1..4` = earth beads `0..3`).
  double slotTopY(int slot, bool active) =>
      slot == 0 ? heavenTopY(active) : earthTopY(slot - 1, active);

  double slotTopYFromRod(SorobanRod rod, int slot) => slot == 0
      ? heavenTopY(rod.heavenActive)
      : earthTopY(slot - 1, rod.isEarthBeadActive(slot - 1));

  double heavenTargetY(SorobanRod rod) => heavenTopY(rod.heavenActive);
  double earthTargetY(SorobanRod rod, int earthIndex) =>
      earthTopY(earthIndex, rod.isEarthBeadActive(earthIndex));

  Rect beadRectAtY(int rodIndex, double topY) =>
      Rect.fromLTWH(beadLeft(rodIndex), topY, beadW, beadH);

  Offset beadCenterAtY(int rodIndex, double topY) =>
      Offset(rodCenterX(rodIndex), topY + beadH * 0.5);

  Rect beadRect(int rodIndex, int slot, bool active) =>
      beadRectAtY(rodIndex, slotTopY(slot, active));

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is AbacusGeometry &&
        other.rodCount == rodCount &&
        other.framePad == framePad &&
        other.rodW == rodW &&
        other.beadW == beadW &&
        other.boardInnerW == boardInnerW &&
        other.boardInnerH == boardInnerH &&
        other.heavenDeckH == heavenDeckH &&
        other.beamH == beamH &&
        other.beadH == beadH &&
        other.heavenTravel == heavenTravel &&
        other.earthSlotGap == earthSlotGap &&
        other.earthDeckTop == earthDeckTop &&
        other.zoneHeaderH == zoneHeaderH &&
        other.labelHeaderH == labelHeaderH &&
        other.headerGap == headerGap &&
        other.digitFooterH == digitFooterH &&
        other.footerGap == footerGap &&
        other.effectiveShowPlaces == effectiveShowPlaces &&
        other.effectiveShowDigits == effectiveShowDigits;
  }

  @override
  int get hashCode => Object.hash(
        rodCount,
        framePad,
        rodW,
        beadW,
        boardInnerW,
        boardInnerH,
        heavenDeckH,
        beamH,
        beadH,
        heavenTravel,
        earthSlotGap,
        earthDeckTop,
        zoneHeaderH,
        labelHeaderH,
        headerGap,
        digitFooterH,
        footerGap,
        effectiveShowPlaces,
        effectiveShowDigits,
      );
}
