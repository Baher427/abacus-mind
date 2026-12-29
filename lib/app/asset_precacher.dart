import 'package:flutter/widgets.dart';

import '../features/board/soroban_bead_sprite.dart';

/// Precaches all 6 raster Soroban sprites once at startup so the first frame
/// of Home, Themes Gallery, and Play modes renders with zero image-decode jank.
class AssetPrecacher {
  AssetPrecacher._();

  static bool _precached = false;

  static Future<void> precacheAll(BuildContext context) async {
    if (_precached) return;
    _precached = true;
    for (final path in kSorobanImageAssets) {
      try {
        await precacheImage(AssetImage(path), context);
      } catch (_) {
        // Ignore in headless tests without full asset binding.
      }
    }
  }
}
