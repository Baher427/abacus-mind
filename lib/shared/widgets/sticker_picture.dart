import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../core/theme/stickers_catalog.dart';

/// Unified sticker renderer for studio-lit **3D WebP** sticker assets
/// (with optional `SvgPicture.string` fallback).
class StickerPicture extends StatelessWidget {
  const StickerPicture({
    super.key,
    required this.sticker,
    this.fit = BoxFit.contain,
    this.cacheSize = 144,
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
      return SvgPicture.string(
        markup,
        fit: fit,
      );
    }
    return const SizedBox.shrink();
  }
}
