import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/stickers_catalog.dart';

/// Unified sticker renderer supporting both:
/// - High-res lightweight **WebP** raster assets (`Heroes & Cartoon`, `Cozy School Supplies`)
/// - Crisp free-form **die-cut 3D SVGs** (`Math & Brain`, classic packs)
class StickerPicture extends StatelessWidget {
  const StickerPicture({
    super.key,
    required this.sticker,
    this.fit = BoxFit.contain,
    this.cacheSize = 160,
  });

  final SorobanSticker sticker;
  final BoxFit fit;
  final int cacheSize;

  @override
  Widget build(BuildContext context) {
    final asset = sticker.assetPath;
    if (asset != null && asset.isNotEmpty) {
      return Image.asset(
        asset,
        fit: fit,
        cacheWidth: cacheSize,
        filterQuality: FilterQuality.medium,
        gaplessPlayback: true,
      );
    }
    final markup = sticker.svgMarkup;
    if (markup != null && markup.isNotEmpty) {
      final hasBadge =
          (sticker.badgeEn != null && sticker.badgeEn!.isNotEmpty) ||
              (sticker.badgeAr != null && sticker.badgeAr!.isNotEmpty);
      if (!hasBadge) {
        return SvgPicture.string(
          markup,
          fit: fit,
        );
      }
      final isAr = Localizations.maybeLocaleOf(context)?.languageCode == 'ar';
      final label = isAr
          ? (sticker.badgeAr ?? sticker.badgeEn ?? '')
          : (sticker.badgeEn ?? sticker.badgeAr ?? '');
      return AspectRatio(
        aspectRatio: 1,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final s = constraints.biggest.shortestSide;
            if (!s.isFinite || s <= 0) {
              return SvgPicture.string(markup, fit: fit);
            }
            return Stack(
              fit: StackFit.expand,
              children: [
                SvgPicture.string(markup, fit: BoxFit.contain),
                // Matches the cozy pastel speech card (x: 41..74, y: 22..48 of 80×80)
                Positioned(
                  left: s * 0.50,
                  top: s * 0.27,
                  width: s * 0.43,
                  height: s * 0.34,
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: EdgeInsets.symmetric(horizontal: s * 0.02),
                        child: Text(
                          label,
                          textDirection: (isAr &&
                                  !RegExp(r'^[A-Za-z0-9%+ ]+$').hasMatch(label))
                              ? TextDirection.rtl
                              : TextDirection.ltr,
                          style: TextStyle(
                            color: const Color(0xFF2D232E),
                            fontWeight: FontWeight.w900,
                            fontSize: s * 0.16,
                            height: 1.05,
                          ),
                        ),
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
    return const SizedBox.shrink();
  }
}
