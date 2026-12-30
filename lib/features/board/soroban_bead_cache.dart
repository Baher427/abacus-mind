import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';

import 'soroban_bead_sprite.dart';

/// Shared in-memory cache of decoded `ui.Image` 3D Soroban bead sprites so the
/// zero-allocation per-rod [CustomPainter] renders 65 beads at 120 FPS even on
/// entry-level Android GPUs without touching widget trees or image decoders.
class SorobanBeadImageCache {
  SorobanBeadImageCache._();

  static final Map<String, ui.Image> _images = {};
  static final Map<String, Future<ui.Image?>> _inFlight = {};
  static final List<VoidCallback> _listeners = [];

  static ui.Image? get(String assetPath) => _images[assetPath];

  static void addListener(VoidCallback cb) => _listeners.add(cb);

  static void removeListener(VoidCallback cb) => _listeners.remove(cb);

  static void _notify() {
    for (final cb in List<VoidCallback>.from(_listeners)) {
      cb();
    }
  }

  static Future<void> warmUp() async {
    for (final path in kSorobanImageAssets) {
      if (path.endsWith('.png')) {
        await ensureLoaded(path);
      }
    }
  }

  static Future<ui.Image?> ensureLoaded(String assetPath) {
    final cached = _images[assetPath];
    if (cached != null) return Future.value(cached);
    final pending = _inFlight[assetPath];
    if (pending != null) return pending;

    final future = () async {
      try {
        final data = await rootBundle.load(assetPath);
        final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
        final frame = await codec.getNextFrame();
        codec.dispose();
        _images[assetPath] = frame.image;
        _notify();
        return frame.image;
      } catch (_) {
        return null;
      } finally {
        _inFlight.remove(assetPath);
      }
    }();

    _inFlight[assetPath] = future;
    return future;
  }
}
