import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'stickers_3d_manifest.dart';

/// Placement options for legacy quick placement mode.
enum StickerPlacement {
  backingCenter,
  frameCorners,
  beadAccent,
  hidden,
}

StickerPlacement stickerPlacementFromName(String? name) {
  for (final v in StickerPlacement.values) {
    if (v.name == name) return v;
  }
  return StickerPlacement.backingCenter;
}

/// One freely placed sticker instance on the Soroban board.
/// Supports **multiple independent stickers** moved, resized, rotated,
/// toggled visible/hidden (Layers), and opacity-tuned anywhere on the abacus.
class PlacedSticker {
  const PlacedSticker({
    required this.instanceId,
    required this.stickerId,
    this.x = 0.5,
    this.y = 0.5,
    this.scale = 1.0,
    this.rotation = 0.0,
    this.opacity = 0.92,
    this.visible = true,
  });

  final String instanceId;
  final String stickerId;

  /// Normalized center position across the board inner playfield (`0.05..0.95`).
  final double x;
  final double y;

  /// Relative scale multiplier (`0.35..2.40`).
  final double scale;

  /// Rotation in radians (`-pi..pi`).
  final double rotation;

  /// Opacity (`0.20..1.0`).
  final double opacity;

  /// Layer visibility toggle (Pro Studio eye icon).
  final bool visible;

  PlacedSticker copyWith({
    String? stickerId,
    double? x,
    double? y,
    double? scale,
    double? rotation,
    double? opacity,
    bool? visible,
  }) =>
      PlacedSticker(
        instanceId: instanceId,
        stickerId: stickerId ?? this.stickerId,
        x: (x ?? this.x).clamp(0.05, 0.95),
        y: (y ?? this.y).clamp(0.05, 0.95),
        scale: (scale ?? this.scale).clamp(0.35, 2.40),
        rotation: (rotation ?? this.rotation).clamp(-math.pi, math.pi),
        opacity: (opacity ?? this.opacity).clamp(0.20, 1.0),
        visible: visible ?? this.visible,
      );

  Map<String, dynamic> toJson() => {
        'instanceId': instanceId,
        'stickerId': stickerId,
        'x': x,
        'y': y,
        'scale': scale,
        'rotation': rotation,
        'opacity': opacity,
        'visible': visible,
      };

  factory PlacedSticker.fromJson(Map<String, dynamic> json) => PlacedSticker(
        instanceId: (json['instanceId'] as String?) ??
            'st_${DateTime.now().microsecondsSinceEpoch}',
        stickerId: (json['stickerId'] as String?) ?? 'ca_1',
        x: ((json['x'] as num?)?.toDouble() ?? 0.5).clamp(0.05, 0.95),
        y: ((json['y'] as num?)?.toDouble() ?? 0.5).clamp(0.05, 0.95),
        scale: ((json['scale'] as num?)?.toDouble() ?? 1.0).clamp(0.35, 2.40),
        rotation: ((json['rotation'] as num?)?.toDouble() ?? 0.0)
            .clamp(-math.pi, math.pi),
        opacity: ((json['opacity'] as num?)?.toDouble() ?? 0.92).clamp(0.20, 1.0),
        visible: (json['visible'] as bool?) ?? true,
      );
}

/// **6 strictly organized, family-safe sticker categories (496 total WebP stickers)**:
/// - `cartoonAnime`: **230** user-provided Cartoon & Anime character stickers
/// - `study`: **80** user-provided Study, Math & Numbers stickers
/// - `motivation`: **50** 3D encouragement & achievement badges
/// - `animals`: **50** 3D animals
/// - `nature`: **46** pure 3D flowers, plants, weather & landscape
/// - `sweets`: **40** pure 3D desserts, fruits & sweet drinks
enum StickerCategory {
  cartoonAnime,
  study,
  motivation,
  animals,
  nature,
  sweets,
}

StickerCategory _categoryFromName(String name) {
  for (final c in StickerCategory.values) {
    if (c.name == name) return c;
  }
  return StickerCategory.cartoonAnime;
}

/// Definition of one studio-lit 3D transparent WebP sticker (`assetPath`).
class SorobanSticker {
  const SorobanSticker({
    required this.id,
    required this.nameEn,
    required this.nameAr,
    required this.category,
    required this.primaryColor,
    required this.accentColor,
    this.svgMarkup,
    this.assetPath,
  });

  final String id;
  final String nameEn;
  final String nameAr;
  final StickerCategory category;
  final Color primaryColor;
  final Color accentColor;
  final String? svgMarkup;
  final String? assetPath;
}

const _accentPalettes = [
  (Color(0xFF3B82F6), Color(0xFFDBEAFE)),
  (Color(0xFF14B8A6), Color(0xFFCCFBF1)),
  (Color(0xFFF59E0B), Color(0xFFFEF3C7)),
  (Color(0xFFEF4444), Color(0xFFFEE2E2)),
  (Color(0xFF6366F1), Color(0xFFE0E7FF)),
  (Color(0xFF10B981), Color(0xFFD1FAE5)),
  (Color(0xFFEC4899), Color(0xFFFCE7F3)),
  (Color(0xFF8B5CF6), Color(0xFFEDE9FE)),
  (Color(0xFF0EA5E9), Color(0xFFE0F2FE)),
  (Color(0xFFF97316), Color(0xFFFFEDD5)),
];

/// All **496 strictly kid-safe WebP stickers** across **6 clean categories**.
final List<SorobanSticker> kSorobanStickers = [
  for (var i = 0; i < kStickers3dManifest.length; i++)
    SorobanSticker(
      id: kStickers3dManifest[i].id,
      nameEn: kStickers3dManifest[i].nameEn,
      nameAr: kStickers3dManifest[i].nameAr,
      category: _categoryFromName(kStickers3dManifest[i].categoryName),
      primaryColor: _accentPalettes[i % _accentPalettes.length].$1,
      accentColor: _accentPalettes[i % _accentPalettes.length].$2,
      assetPath: 'assets/stickers/3d/${kStickers3dManifest[i].id}.webp',
    ),
];

/// Interleaved mixed order across all **6 categories** so the default `"All / Mixed"`
/// gallery view blends Cartoon & Anime, Study & Math, Motivation, Animals,
/// Nature, and Sweets smoothly.
final List<SorobanSticker> kMixedStickers = (() {
  final buckets = [
    for (final c in StickerCategory.values)
      kSorobanStickers.where((s) => s.category == c).toList(),
  ];
  final maxLen =
      buckets.fold<int>(0, (prev, b) => b.length > prev ? b.length : prev);
  final mixed = <SorobanSticker>[];
  for (var i = 0; i < maxLen; i++) {
    for (final b in buckets) {
      if (i < b.length) mixed.add(b[i]);
    }
  }
  return mixed;
})();

List<SorobanSticker> stickersForCategory(StickerCategory category) =>
    kSorobanStickers.where((s) => s.category == category).toList();

SorobanSticker? findStickerById(String? id) {
  if (id == null || id.isEmpty) return null;
  for (final s in kSorobanStickers) {
    if (s.id == id) return s;
  }
  // Safe migration fallbacks for removed legacy IDs.
  if (id.startsWith('hc_')) {
    final n = int.tryParse(id.substring(3)) ?? 1;
    return findStickerById('ca_${((n - 1) % 230) + 1}');
  }
  if (id.startsWith('hero_')) {
    final n = int.tryParse(id.substring(5)) ?? 1;
    return findStickerById('ca_${((n - 1) % 230) + 1}');
  }
  if (id.startsWith('cartoon_')) {
    final n = int.tryParse(id.substring(8)) ?? 1;
    return findStickerById('ca_${((n - 1) % 230) + 1}');
  }
  if (id.startsWith('anime_')) {
    final n = int.tryParse(id.substring(6)) ?? 1;
    return findStickerById('ca_${((n - 1) % 230) + 1}');
  }
  if (id.startsWith('math_')) {
    final n = int.tryParse(id.substring(5)) ?? 1;
    return findStickerById('study_${((n - 1) % 80) + 1}');
  }
  if (id.startsWith('space_')) {
    final n = int.tryParse(id.substring(6)) ?? 1;
    return findStickerById('mot_${((n - 1) % 50) + 1}');
  }
  if (id.startsWith('jp_')) {
    final n = int.tryParse(id.substring(3)) ?? 1;
    return findStickerById('mot_${((n - 1) % 50) + 1}');
  }
  if (id.startsWith('award_')) {
    final n = int.tryParse(id.substring(6)) ?? 1;
    return findStickerById('mot_${((n - 1) % 50) + 1}');
  }
  return null;
}
