import 'package:flutter/widgets.dart';

import '../features/board/soroban_bead_cache.dart';
import '../features/board/soroban_bead_sprite.dart';

/// Precaches raster Soroban sprites and Abacus Mind brand marks once at startup
/// so the first frame of Home, Themes Gallery, and Control screens renders crisply.
class AssetPrecacher {
  AssetPrecacher._();

  static const _brandAssets = <String>[
    'assets/images/abacus_mind_logo.png',
    'assets/images/abacus_mind_mark.png',
  ];

  static bool _precached = false;

  static Future<void> precacheAll(BuildContext context) async {
    if (_precached) return;
    _precached = true;
    for (final path in [...kSorobanImageAssets, ..._brandAssets]) {
      try {
        await precacheImage(AssetImage(path), context);
      } catch (_) {
        // Ignore in headless tests without full asset binding.
      }
    }
    await SorobanBeadImageCache.warmUp();
  }
}
