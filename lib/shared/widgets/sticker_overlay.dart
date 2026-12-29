import 'package:flutter/material.dart';

import '../../core/theme/stickers_catalog.dart';
import 'sticker_picture.dart';

/// Renders one or more freely placed **glossy 3D stickers** inside the static
/// [SorobanBackdrop] `RepaintBoundary` so stickers add zero jank while sliding.
class SorobanStickerOverlay extends StatelessWidget {
  const SorobanStickerOverlay({
    super.key,
    required this.placedStickers,
    this.legacyStickerId,
    this.placement = StickerPlacement.backingCenter,
    this.legacyOpacity = 0.65,
    this.compact = false,
  });

  final List<PlacedSticker> placedStickers;
  final String? legacyStickerId;
  final StickerPlacement placement;
  final double legacyOpacity;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    if (placedStickers.isNotEmpty) {
      return IgnorePointer(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final w = constraints.maxWidth;
            final h = constraints.maxHeight;
            final baseSize = (h * (compact ? 0.36 : 0.34)).clamp(20.0, 92.0);
            return Stack(
              fit: StackFit.expand,
              children: [
                for (final item in placedStickers)
                  if (item.visible)
                    if (findStickerById(item.stickerId) case final sticker?)
                    Positioned(
                      left: (item.x * w) - (baseSize * item.scale) / 2,
                      top: (item.y * h) - (baseSize * item.scale) / 2,
                      width: baseSize * item.scale,
                      height: baseSize * item.scale,
                      child: Opacity(
                        opacity: item.opacity.clamp(0.20, 1.0),
                        child: Transform.rotate(
                          angle: item.rotation,
                          child: StickerPicture(
                            sticker: sticker,
                            fit: BoxFit.contain,
                          ),
                        ),
                      ),
                    ),
              ],
            );
          },
        ),
      );
    }

    // Legacy single-sticker fallback (used only if placedStickers is empty).
    if (placement == StickerPlacement.hidden) return const SizedBox.shrink();
    final sticker = findStickerById(legacyStickerId);
    if (sticker == null) return const SizedBox.shrink();
    final safeOpacity = legacyOpacity.clamp(0.15, 0.95);
    final pic = StickerPicture(sticker: sticker, fit: BoxFit.contain);

    return IgnorePointer(
      child: Center(
        child: Opacity(
          opacity: (safeOpacity * 0.65).clamp(0.15, 0.80),
          child: FractionallySizedBox(
            widthFactor: 0.42,
            heightFactor: 0.72,
            child: pic,
          ),
        ),
      ),
    );
  }
}
