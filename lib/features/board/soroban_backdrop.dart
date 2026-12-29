import 'package:flutter/material.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/theme/soroban_theme.dart';
import '../../core/theme/stickers_catalog.dart';
import '../../shared/widgets/sticker_overlay.dart';

/// Cached static Soroban playfield backdrop wrapped in [RepaintBoundary] so
/// the wood backing, vignette, sticker overlay, rods, highlight columns, and
/// reckoning beam never re-rasterize while beads are sliding at 60–120 FPS.
class SorobanBackdrop extends StatelessWidget {
  const SorobanBackdrop({
    super.key,
    required this.board,
    required this.theme,
    required this.rodW,
    required this.boardInnerH,
    required this.heavenDeckH,
    required this.beamH,
    required this.highlightRods,
    required this.compact,
    this.stickerId,
    this.stickerPlacement = StickerPlacement.hidden,
    this.stickerOpacity = 0.65,
    this.placedStickers = const [],
  });

  final SorobanBoard board;
  final SorobanThemeData theme;
  final double rodW;
  final double boardInnerH;
  final double heavenDeckH;
  final double beamH;
  final Set<int> highlightRods;
  final bool compact;
  final String? stickerId;
  final StickerPlacement stickerPlacement;
  final double stickerOpacity;
  final List<PlacedSticker> placedStickers;

  @override
  Widget build(BuildContext context) {
    final rodCount = board.rodCount;
    final backingTint = Color.lerp(
      theme.boardBackingTop,
      theme.boardBackingBottom,
      0.45,
    );

    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          // Material-authentic backing finish:
          // - Wood: Hinoki wood texture modulated directly via GPU shader.
          // - Glass: Frosted translucent crystal sheen (zero wood grain).
          // - Ceramic: Smooth matte-satin glazed porcelain (zero wood grain).
          if (theme.materialCategory == MaterialCategory.wood)
            Image.asset(
              'assets/images/wood_texture.jpg',
              fit: BoxFit.cover,
              color: backingTint,
              colorBlendMode: BlendMode.modulate,
              filterQuality: FilterQuality.low,
              gaplessPlayback: true,
            )
          else if (theme.materialCategory == MaterialCategory.glass) ...[
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.lerp(theme.boardBackingTop, Colors.white, 0.22)!,
                    theme.boardBackingTop,
                    theme.boardBackingBottom,
                  ],
                  stops: const [0.0, 0.48, 1.0],
                ),
              ),
            ),
            // Diagonal crystalline specular reflection sweep.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: const Alignment(-1.0, -0.85),
                  end: const Alignment(0.85, 1.0),
                  colors: [
                    Colors.white.withValues(alpha: 0.24),
                    Colors.white.withValues(alpha: 0.04),
                    Colors.white.withValues(alpha: 0.16),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.34, 0.56, 0.78],
                ),
              ),
            ),
            // Crisp frosted inner rim highlight.
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.36),
                  width: compact ? 1.0 : 1.6,
                ),
              ),
            ),
          ] else ...[
            // Glazed satin ceramic porcelain finish.
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: const Alignment(0.0, -0.35),
                  radius: 1.25,
                  colors: [
                    Color.lerp(theme.boardBackingTop, Colors.white, 0.14)!,
                    theme.boardBackingTop,
                    Color.lerp(theme.boardBackingBottom, Colors.black, 0.06)!,
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
              ),
            ),
            DecoratedBox(
              decoration: BoxDecoration(
                border: Border.all(
                  color: Colors.white.withValues(alpha: 0.22),
                  width: compact ? 0.8 : 1.2,
                ),
              ),
            ),
          ],
          // Recessed inner bevel vignette.
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withValues(alpha: 0.24),
                  Colors.transparent,
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.20),
                ],
                stops: const [0.0, 0.10, 0.88, 1.0],
              ),
            ),
          ),
          // Optional 3D sticker(s) behind rods (cached in RepaintBoundary).
          if (placedStickers.isNotEmpty ||
              (stickerId != null &&
                  stickerPlacement == StickerPlacement.backingCenter))
            SorobanStickerOverlay(
              placedStickers: placedStickers,
              legacyStickerId: stickerId,
              placement: stickerPlacement,
              legacyOpacity: stickerOpacity,
              compact: compact,
            ),
          // Tutorial focus rod columns.
          ...highlightRods.where((i) => i >= 0 && i < rodCount).map(
                (i) => Positioned(
                  left: i * rodW + 1.5,
                  top: 0,
                  width: rodW - 3,
                  height: boardInnerH,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: theme.activeGlow.withValues(alpha: 0.14),
                      border: Border.symmetric(
                        vertical: BorderSide(
                          color: theme.activeGlow.withValues(alpha: 0.55),
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          // Vertical cylindrical rods.
          for (var i = 0; i < rodCount; i++)
            Positioned(
              left: i * rodW + (rodW - (compact ? 2.4 : 5.2)) / 2,
              top: 0,
              width: compact ? 2.4 : 5.2,
              height: boardInnerH,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Color.lerp(theme.rodColor, Colors.black, 0.34)!,
                      theme.rodColor,
                      Color.lerp(theme.rodColor, Colors.white, 0.45)!,
                      theme.rodColor,
                      Color.lerp(theme.rodColor, Colors.black, 0.40)!,
                    ],
                    stops: const [0.0, 0.22, 0.44, 0.72, 1.0],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.24),
                      blurRadius: 2.0,
                      offset: const Offset(1.5, 0),
                    ),
                  ],
                ),
              ),
            ),
          // Central reckoning beam with unit dots.
          Positioned(
            left: 0,
            right: 0,
            top: heavenDeckH,
            height: beamH,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    theme.beamHighlight,
                    theme.beamColor,
                    Color.lerp(theme.beamColor, Colors.black, 0.30)!,
                  ],
                  stops: const [0.0, 0.24, 1.0],
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.42),
                    blurRadius: 4.5,
                    offset: const Offset(0, 2.0),
                  ),
                ],
              ),
              child: Row(
                children: List.generate(rodCount, (i) {
                  final dotSize = (beamH * 0.46).clamp(3.0, 7.0);
                  return SizedBox(
                    width: rodW,
                    child: Center(
                      child: board.hasUnitDot(i)
                          ? Container(
                              width: dotSize,
                              height: dotSize,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: theme.unitDotColor,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    blurRadius: 1.2,
                                  ),
                                ],
                              ),
                            )
                          : null,
                    ),
                  );
                }),
              ),
            ),
          ),
          // Optional corner or accent vector sticker.
          if (placedStickers.isEmpty &&
              stickerId != null &&
              (stickerPlacement == StickerPlacement.frameCorners ||
                  stickerPlacement == StickerPlacement.beadAccent))
            SorobanStickerOverlay(
              placedStickers: const [],
              legacyStickerId: stickerId,
              placement: stickerPlacement,
              legacyOpacity: stickerOpacity,
              compact: compact,
            ),
        ],
      ),
    );
  }
}
