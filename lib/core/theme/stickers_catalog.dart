import 'dart:math' as math;

import 'package:flutter/material.dart';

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
        stickerId: (json['stickerId'] as String?) ?? 'hc_1',
        x: ((json['x'] as num?)?.toDouble() ?? 0.5).clamp(0.05, 0.95),
        y: ((json['y'] as num?)?.toDouble() ?? 0.5).clamp(0.05, 0.95),
        scale: ((json['scale'] as num?)?.toDouble() ?? 1.0).clamp(0.35, 2.40),
        rotation: ((json['rotation'] as num?)?.toDouble() ?? 0.0)
            .clamp(-math.pi, math.pi),
        opacity: ((json['opacity'] as num?)?.toDouble() ?? 0.92).clamp(0.20, 1.0),
        visible: (json['visible'] as bool?) ?? true,
      );
}

/// **9 strictly family-safe sticker categories totaling 450 unique stickers**:
/// - `heroesCartoon`: **50** merged Heroes & Cartoon WebPs (15 cartoon + 22 Fluent 3D + 13 mecha bots)
/// - `motivation`: **50** cozy pastel chibi scholar encouragement SVGs
/// - `mathBrain`: **50** (25 sliced cozy school WebPs + 25 pastel math/abacus/brain SVGs)
/// - `animals`, `nature`, `space`, `sweets`, `japanese`, `sportsAwards`: **50** each (cozy pastel ink SVGs)
enum StickerCategory {
  heroesCartoon,
  motivation,
  mathBrain,
  animals,
  nature,
  space,
  sweets,
  japanese,
  sportsAwards,
}

/// Definition of one free-form sticker backed by either a lightweight
/// **WebP raster asset** (`assetPath`) or a **cozy pastel hand-drawn SVG** (`svgMarkup`).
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
    this.badgeEn,
    this.badgeAr,
  });

  final String id;
  final String nameEn;
  final String nameAr;
  final StickerCategory category;
  final Color primaryColor;
  final Color accentColor;
  final String? svgMarkup;
  final String? assetPath;
  final String? badgeEn;
  final String? badgeAr;
}

String _hex(Color c) =>
    '#${(c.toARGB32() & 0x00FFFFFF).toRadixString(16).padLeft(6, '0')}';

Color _light(Color c, double t) => Color.lerp(c, Colors.white, t)!;
Color _dark(Color c, double t) => Color.lerp(c, Colors.black, t)!;

const _ink = '#2D232E';

/// Renders ANY SVG icon in the **cozy pastel hand-drawn die-cut sticker style**
/// matching the user's reference sheets:
/// - Warm dark-espresso hand-drawn ink outline (`#2D232E`)
/// - Soft pastel flat-plus-highlight coloring
/// - Thick crisp white die-cut silhouette contour
/// - Subtle elliptical ground shadow
/// - **ZERO circular medallion wrappers**
String _cozyDieCutSvg(Color c, Color a, String body, {String overlay = ''}) {
  return '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 80 80">'
      '<defs>'
      '<linearGradient id="p1" x1="0%" y1="0%" x2="0%" y2="100%">'
      '<stop offset="0%" stop-color="${_hex(_light(c, 0.36))}"/>'
      '<stop offset="100%" stop-color="${_hex(c)}"/>'
      '</linearGradient>'
      '<linearGradient id="p2" x1="0%" y1="0%" x2="0%" y2="100%">'
      '<stop offset="0%" stop-color="${_hex(_light(a, 0.45))}"/>'
      '<stop offset="100%" stop-color="${_hex(a)}"/>'
      '</linearGradient>'
      '<linearGradient id="pd" x1="0%" y1="0%" x2="0%" y2="100%">'
      '<stop offset="0%" stop-color="${_hex(_light(c, 0.14))}"/>'
      '<stop offset="100%" stop-color="${_hex(_dark(c, 0.18))}"/>'
      '</linearGradient>'
      '</defs>'
      '<ellipse cx="40" cy="70" rx="21" ry="3.8" fill="#2D232E" opacity="0.12"/>'
      // Thick white die-cut border following silhouette
      '<g stroke="#FFFFFF" stroke-width="6.5" stroke-linejoin="round" stroke-linecap="round" fill="#FFFFFF">$body</g>'
      // Warm hand-drawn ink outer contour
      '<g stroke="$_ink" stroke-width="2.2" stroke-linejoin="round" stroke-linecap="round">$body</g>'
      // Crisp inner fill pass
      '$body'
      '$overlay'
      '</svg>';
}

/// Original cozy pastel **chibi scholar motivational sticker** (ZERO copyrighted
/// characters, ZERO brand watermarks — inspired by cozy study-note style!).
String _motivationSvg({
  required bool isGirl,
  required Color c,
  required Color a,
  required String prop,
}) {
  final hair = isGirl
      ? '<path d="M12 34 Q10 14 27 14 Q44 14 42 34 Q45 43 40 47 H14 Q9 43 12 34 Z" fill="#6D4C41" stroke="$_ink" stroke-width="2"/>'
          '<path d="M17 15 Q22 10 27 14 Q32 10 37 15 Q32 19 27 16 Q22 19 17 15 Z" fill="${_hex(a)}" stroke="$_ink" stroke-width="1.6"/>'
      : '<path d="M13 30 Q12 13 27 13 Q42 13 41 30 L38 23 L33 27 L27 21 L21 27 L16 23 Z" fill="#4E342E" stroke="$_ink" stroke-width="2"/>';
  final head = '<circle cx="27" cy="33" r="12" fill="#FDE2C8" stroke="$_ink" stroke-width="2"/>'
      '<circle cx="22.8" cy="33" r="2.1" fill="$_ink"/>'
      '<circle cx="31.2" cy="33" r="2.1" fill="$_ink"/>'
      '<circle cx="23.5" cy="32.2" r="0.8" fill="#FFF"/>'
      '<circle cx="31.9" cy="32.2" r="0.8" fill="#FFF"/>'
      '<ellipse cx="19.8" cy="36.8" rx="2.5" ry="1.4" fill="#FF9EB5" opacity="0.72"/>'
      '<ellipse cx="34.2" cy="36.8" rx="2.5" ry="1.4" fill="#FF9EB5" opacity="0.72"/>'
      '<path d="M23.6 38.2 Q27 41.5 30.4 38.2" stroke="$_ink" stroke-width="1.8" fill="none" stroke-linecap="round"/>';
  final body = '<path d="M15 48 Q27 44 39 48 L42 63 H12 Z" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
      '<path d="M23 46 L27 52 L31 46 Z" fill="#FFFFFF" stroke="$_ink" stroke-width="1.4"/>'
      '$hair$head'
      // Cozy pastel speech card on the right — text is rendered natively via Flutter Text!
      '<path d="M44 20 H71 Q76 20 76 25 V45 Q76 50 71 50 H52 L45 55 L47 50 H44 Q39 50 39 45 V25 Q39 20 44 20 Z" fill="url(#p2)" stroke="$_ink" stroke-width="2" stroke-linejoin="round"/>'
      '$prop';
  return _cozyDieCutSvg(c, a, body);
}

String _mathSvg(String kind, Color c, Color a, {String label = ''}) {
  final body = switch (kind) {
    'abacus' => '<rect x="12" y="16" width="56" height="48" rx="7" fill="url(#p1)" stroke="$_ink" stroke-width="2.2"/>'
        '<rect x="18" y="22" width="44" height="36" rx="3" fill="#FFF9F0" stroke="$_ink" stroke-width="1.8"/>'
        '<line x1="28" y1="22" x2="28" y2="58" stroke="#A1887F" stroke-width="2.2"/>'
        '<line x1="40" y1="22" x2="40" y2="58" stroke="#A1887F" stroke-width="2.2"/>'
        '<line x1="52" y1="22" x2="52" y2="58" stroke="#A1887F" stroke-width="2.2"/>'
        '<rect x="18" y="34" width="44" height="4" fill="#5D4037" stroke="$_ink" stroke-width="1.2"/>'
        '<ellipse cx="28" cy="28" rx="5.2" ry="3.2" fill="url(#p2)" stroke="$_ink" stroke-width="1.4"/>'
        '<ellipse cx="40" cy="27" rx="5.2" ry="3.2" fill="url(#p1)" stroke="$_ink" stroke-width="1.4"/>'
        '<ellipse cx="52" cy="30" rx="5.2" ry="3.2" fill="url(#p2)" stroke="$_ink" stroke-width="1.4"/>'
        '<ellipse cx="28" cy="43" rx="5.2" ry="3.2" fill="url(#p1)" stroke="$_ink" stroke-width="1.4"/>'
        '<ellipse cx="28" cy="51" rx="5.2" ry="3.2" fill="url(#p2)" stroke="$_ink" stroke-width="1.4"/>'
        '<ellipse cx="40" cy="46" rx="5.2" ry="3.2" fill="url(#p2)" stroke="$_ink" stroke-width="1.4"/>'
        '<ellipse cx="52" cy="43" rx="5.2" ry="3.2" fill="url(#p1)" stroke="$_ink" stroke-width="1.4"/>'
        '<ellipse cx="52" cy="51" rx="5.2" ry="3.2" fill="url(#p2)" stroke="$_ink" stroke-width="1.4"/>',
    'brain' => '<path d="M39 20 C27 14 16 22 17 33 C11 38 13 50 22 52 C24 61 34 63 39 58 Z" fill="url(#p1)" stroke="$_ink" stroke-width="2.2"/>'
        '<path d="M41 20 C53 14 64 22 63 33 C69 38 67 50 58 52 C56 61 46 63 41 58 Z" fill="url(#p2)" stroke="$_ink" stroke-width="2.2"/>'
        '<path d="M25 31 Q30 27 34 34 M23 44 Q29 48 34 42 M55 31 Q50 27 46 34 M57 44 Q51 48 46 42" stroke="#FFFFFF" stroke-width="2.4" fill="none" stroke-linecap="round"/>',
    'bulb' => '<path d="M40 12 C25 12 18 24 21 37 C23 45 29 48 30 55 H50 C51 48 57 45 59 37 C62 24 55 12 40 12 Z" fill="url(#p1)" stroke="$_ink" stroke-width="2.2"/>'
        '<rect x="30" y="55" width="20" height="6" rx="3" fill="#E2E8F0" stroke="$_ink" stroke-width="1.8"/>'
        '<rect x="33" y="61" width="14" height="5" rx="2.5" fill="#CBD5E1" stroke="$_ink" stroke-width="1.8"/>'
        '<path d="M35 37 L40 27 L45 37" stroke="#FFFFFF" stroke-width="2.6" fill="none" stroke-linecap="round"/>',
    _ => '<rect x="16" y="16" width="48" height="48" rx="14" fill="url(#p1)" stroke="$_ink" stroke-width="2.2"/>',
  };
  final overlay = (kind != 'abacus' && kind != 'brain' && kind != 'bulb')
      ? '<text x="40" y="51" font-family="sans-serif" font-size="31" font-weight="900" fill="$_ink" text-anchor="middle">$label</text>'
      : '';
  return _cozyDieCutSvg(c, a, body, overlay: overlay);
}

String _animalSvg(String kind, Color c, Color a) {
  final eyes = '<circle cx="31" cy="40" r="3.4" fill="$_ink"/>'
      '<circle cx="49" cy="40" r="3.4" fill="$_ink"/>'
      '<circle cx="32.2" cy="38.7" r="1.2" fill="#FFF"/>'
      '<circle cx="50.2" cy="38.7" r="1.2" fill="#FFF"/>'
      '<ellipse cx="24" cy="45.5" rx="3.8" ry="2.2" fill="#FF9EB5" opacity="0.65"/>'
      '<ellipse cx="56" cy="45.5" rx="3.8" ry="2.2" fill="#FF9EB5" opacity="0.65"/>';
  final body = switch (kind) {
    'cat' => '<path d="M19 35 L23 14 L36 27 Z" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<path d="M61 35 L57 14 L44 27 Z" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<ellipse cx="40" cy="43" rx="21" ry="17" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<ellipse cx="40" cy="49" rx="9" ry="6.5" fill="url(#p2)"/>'
        '$eyes<path d="M36.5 46 L40 49.5 L43.5 46 Z" fill="#F06292"/>',
    'bunny' => '<ellipse cx="29" cy="21" rx="6.6" ry="14" transform="rotate(-8 29 21)" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<ellipse cx="51" cy="21" rx="6.6" ry="14" transform="rotate(8 51 21)" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<ellipse cx="29" cy="22" rx="3" ry="8.5" transform="rotate(-8 29 22)" fill="url(#p2)"/>'
        '<ellipse cx="51" cy="22" rx="3" ry="8.5" transform="rotate(8 51 22)" fill="url(#p2)"/>'
        '<ellipse cx="40" cy="45" rx="20" ry="15.5" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '$eyes<ellipse cx="40" cy="46.5" rx="3.2" ry="2.3" fill="#FF80AB"/>',
    'bear' => '<circle cx="22" cy="25" r="9" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<circle cx="58" cy="25" r="9" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<circle cx="40" cy="42" r="20" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<ellipse cx="40" cy="49" rx="8.5" ry="6" fill="url(#p2)"/>'
        '$eyes<ellipse cx="40" cy="46.5" rx="3.4" ry="2.4" fill="$_ink"/>',
    'panda' => '<circle cx="23" cy="23" r="8.5" fill="#374151" stroke="$_ink" stroke-width="2"/>'
        '<circle cx="57" cy="23" r="8.5" fill="#374151" stroke="$_ink" stroke-width="2"/>'
        '<circle cx="40" cy="42" r="20.5" fill="#FFFFFF" stroke="$_ink" stroke-width="2"/>'
        '<ellipse cx="30" cy="40" rx="7" ry="6" transform="rotate(-12 30 40)" fill="#374151"/>'
        '<ellipse cx="50" cy="40" rx="7" ry="6" transform="rotate(12 50 40)" fill="#374151"/>'
        '<circle cx="31" cy="39" r="2.2" fill="#FFF"/>'
        '<circle cx="49" cy="39" r="2.2" fill="#FFF"/>'
        '<ellipse cx="40" cy="48" rx="4" ry="2.6" fill="$_ink"/>',
    _ => '<path d="M16 34 L22 12 L36 27 Z" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<path d="M64 34 L58 12 L44 27 Z" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<path d="M40 62 Q17 48 16 31 Q40 21 64 31 Q63 48 40 62 Z" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<path d="M40 60 Q28 52 25 41 Q40 48 55 41 Q52 52 40 60 Z" fill="url(#p2)"/>'
        '$eyes<ellipse cx="40" cy="56" rx="3.8" ry="2.6" fill="$_ink"/>',
  };
  return _cozyDieCutSvg(c, a, body);
}

String _natureSvg(String kind, Color c, Color a) {
  final body = switch (kind) {
    'flower' => '<circle cx="40" cy="22" r="10.5" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<circle cx="56" cy="34" r="10.5" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<circle cx="50" cy="53" r="10.5" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<circle cx="30" cy="53" r="10.5" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<circle cx="24" cy="34" r="10.5" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<circle cx="40" cy="40" r="10.5" fill="url(#p2)" stroke="$_ink" stroke-width="2"/>',
    'sun' => '<path d="M40 12 V18 M40 60 V66 M12 39 H18 M62 39 H68 M20 19 L25 24 M55 54 L60 59 M60 19 L55 24 M25 54 L20 59" stroke="$_ink" stroke-width="4" stroke-linecap="round"/>'
        '<circle cx="40" cy="39" r="16" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>',
    'leaf' => '<path d="M20 58 Q18 16 61 17 Q60 59 20 58 Z" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<path d="M22 56 Q39 39 54 24" stroke="#FFFFFF" stroke-width="2.5" fill="none" stroke-linecap="round"/>',
    'cloud' => '<circle cx="29" cy="42" r="12" fill="#FFFFFF" stroke="$_ink" stroke-width="2"/>'
        '<circle cx="43" cy="36" r="14.5" fill="#FFFFFF" stroke="$_ink" stroke-width="2"/>'
        '<circle cx="56" cy="43" r="10" fill="#FFFFFF" stroke="$_ink" stroke-width="2"/>'
        '<rect x="22" y="42" width="38" height="12" rx="6" fill="#FFFFFF"/>'
        '<path d="M28 59 L25 65 M40 59 L37 65 M52 59 L49 65" stroke="url(#p1)" stroke-width="3.2" stroke-linecap="round"/>',
    _ => '<path d="M40 12 L59 42 H21 Z" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<path d="M40 24 L61 54 H19 Z" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<rect x="35" y="54" width="10" height="11" rx="2.5" fill="#8D6E63" stroke="$_ink" stroke-width="2"/>',
  };
  return _cozyDieCutSvg(c, a, body);
}

String _spaceSvg(String kind, Color c, Color a) {
  final body = switch (kind) {
    'rocket' => '<path d="M40 12 Q54 27 51 51 H29 Q26 27 40 12 Z" fill="url(#p2)" stroke="$_ink" stroke-width="2"/>'
        '<path d="M40 12 Q47 21 48 29 H32 Q33 21 40 12 Z" fill="url(#p1)" stroke="$_ink" stroke-width="1.8"/>'
        '<circle cx="40" cy="36" r="6.2" fill="#E0F7FA" stroke="$_ink" stroke-width="2"/>'
        '<polygon points="29,42 18,56 30,51" fill="url(#p1)" stroke="$_ink" stroke-width="1.8"/>'
        '<polygon points="51,42 62,56 50,51" fill="url(#p1)" stroke="$_ink" stroke-width="1.8"/>'
        '<path d="M33 51 Q40 67 47 51 Z" fill="#FFD54F" stroke="$_ink" stroke-width="1.6"/>',
    'planet' => '<ellipse cx="40" cy="41" rx="28" ry="8" fill="none" stroke="url(#p2)" stroke-width="4.5" transform="rotate(-18 40 41)"/>'
        '<circle cx="40" cy="39" r="16.5" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>',
    'moon' => '<path d="M49 16 A20 20 0 1 0 58 52 A15 15 0 1 1 49 16 Z" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>',
    _ => '<polygon points="40,12 48,29 66,31 52,43 56,61 40,51 24,61 28,43 14,31 32,29" fill="url(#p1)" stroke="$_ink" stroke-width="2" stroke-linejoin="round"/>',
  };
  return _cozyDieCutSvg(c, a, body);
}

String _sweetsSvg(String kind, Color c, Color a) {
  final body = switch (kind) {
    'cupcake' => '<polygon points="24,42 56,42 51,63 29,63" fill="url(#p2)" stroke="$_ink" stroke-width="2"/>'
        '<path d="M19 44 Q19 25 40 25 Q61 25 61 44 Q52 49 40 45 Q28 49 19 44 Z" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<circle cx="40" cy="21" r="5.5" fill="#EF5350" stroke="$_ink" stroke-width="1.8"/>',
    'donut' => '<circle cx="40" cy="40" r="22" fill="#E6B88A" stroke="$_ink" stroke-width="2"/>'
        '<path d="M18 40 A22 22 0 0 1 62 40 Q55 46 49 39 Q40 47 32 39 Q25 46 18 40 Z" fill="url(#p1)" stroke="$_ink" stroke-width="1.6"/>'
        '<circle cx="40" cy="40" r="8" fill="#FFF8EE" stroke="$_ink" stroke-width="1.8"/>',
    'icecream' => '<polygon points="27,42 53,42 40,66" fill="#E0AC73" stroke="$_ink" stroke-width="2"/>'
        '<circle cx="33" cy="33" r="11.5" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<circle cx="47" cy="33" r="11.5" fill="url(#p2)" stroke="$_ink" stroke-width="2"/>'
        '<circle cx="40" cy="23" r="10.5" fill="#FFFFFF" stroke="$_ink" stroke-width="2"/>',
    _ => '<rect x="19" y="28" width="42" height="26" rx="13" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<rect x="19" y="38" width="42" height="7" fill="url(#p2)"/>',
  };
  return _cozyDieCutSvg(c, a, body);
}

String _japaneseSvg(String kind, Color c, Color a) {
  final body = switch (kind) {
    'torii' => '<rect x="14" y="20" width="52" height="6.5" rx="3" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<rect x="20" y="31" width="40" height="5" rx="2" fill="url(#p1)" stroke="$_ink" stroke-width="1.8"/>'
        '<rect x="24" y="25" width="6.5" height="39" rx="2" fill="url(#p2)" stroke="$_ink" stroke-width="1.8"/>'
        '<rect x="49.5" y="25" width="6.5" height="39" rx="2" fill="url(#p2)" stroke="$_ink" stroke-width="1.8"/>',
    'fuji' => '<circle cx="53" cy="25" r="10" fill="url(#p2)" stroke="$_ink" stroke-width="1.8"/>'
        '<path d="M10 61 L35 23 L45 23 L70 61 Z" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<path d="M26 36 L35 23 L45 23 L54 36 L47 33 L40 40 L33 33 Z" fill="#FFFFFF"/>',
    'fan' => '<path d="M14 54 Q40 12 66 54 Z" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<path d="M40 54 L23 30 M40 54 L40 21 M40 54 L57 30" stroke="#FFFFFF" stroke-width="2.2" stroke-linecap="round"/>',
    _ => '<path d="M14 50 Q28 24 46 44 T68 38 V62 H14 Z" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<path d="M14 55 Q33 35 52 54 T68 48" stroke="#FFFFFF" stroke-width="2.8" fill="none" stroke-linecap="round"/>',
  };
  return _cozyDieCutSvg(c, a, body);
}

String _sportsSvg(String kind, Color c, Color a) {
  final body = switch (kind) {
    'crown' => '<path d="M15 54 L19 25 L31 39 L40 18 L49 39 L61 25 L65 54 Z" fill="url(#p1)" stroke="$_ink" stroke-width="2" stroke-linejoin="round"/>'
        '<rect x="15" y="51" width="50" height="7" rx="3" fill="url(#p2)" stroke="$_ink" stroke-width="1.8"/>',
    'trophy' => '<path d="M25 18 H55 V35 A15 15 0 0 1 25 35 Z" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<path d="M25 23 C14 23 14 38 25 38" fill="none" stroke="$_ink" stroke-width="3.5" stroke-linecap="round"/>'
        '<path d="M55 23 C66 23 66 38 55 38" fill="none" stroke="$_ink" stroke-width="3.5" stroke-linecap="round"/>'
        '<rect x="36" y="49" width="8" height="9" fill="url(#p2)" stroke="$_ink" stroke-width="1.8"/>'
        '<rect x="26" y="57" width="28" height="7" rx="3" fill="url(#p1)" stroke="$_ink" stroke-width="1.8"/>',
    'music' => '<circle cx="29" cy="52" r="8.5" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>'
        '<circle cx="52" cy="46" r="8.5" fill="url(#p2)" stroke="$_ink" stroke-width="2"/>'
        '<path d="M37 52 V21 L60 15 V46" stroke="$_ink" stroke-width="4.5" fill="none" stroke-linejoin="round" stroke-linecap="round"/>',
    _ => '<path d="M40 61 C16 48 12 27 27 20 C34 17 38 23 40 27 C42 23 46 17 53 20 C68 27 64 48 40 61 Z" fill="url(#p1)" stroke="$_ink" stroke-width="2"/>',
  };
  return _cozyDieCutSvg(c, a, body);
}

const _pastelPalettes = [
  (Color(0xFFF4A6B8), Color(0xFFFFE1E8)), // Blush Pink
  (Color(0xFF9AC5F4), Color(0xFFDCEBFF)), // Pastel Sky
  (Color(0xFFA3D9B1), Color(0xFFDDF5E3)), // Mint Sage
  (Color(0xFFF9D57E), Color(0xFFFFF2C6)), // Soft Butter
  (Color(0xFFC3B1E1), Color(0xFFECE4F9)), // Lavender
  (Color(0xFFF7B787), Color(0xFFFFE6D1)), // Warm Peach
  (Color(0xFF8FD3CE), Color(0xFFD5F3F0)), // Seafoam Teal
  (Color(0xFFF29CA3), Color(0xFFFEE0E3)), // Coral Rose
  (Color(0xFFA9C1E8), Color(0xFFE1EAFA)), // Periwinkle
  (Color(0xFFD9C5A0), Color(0xFFF6EDE0)), // Cozy Sand
];

const _hcNames = <(String en, String ar)>[
  // 15 wholesome cartoon stickers (hc_001..hc_015)
  ('Boy Explorer', 'المستكشف الصغير'),
  ('Girl Inventor', 'المخترعة الصغيرة'),
  ('Blue Puppy', 'جرو أزرق'),
  ('Orange Kitty', 'قطة برتقالية'),
  ('Happy Duck', 'بطة مرحة'),
  ('Baby Dino', 'ديناصور لطيف'),
  ('Baby Dragon', 'تنين صغير'),
  ('Cool Penguin', 'بطريق أنيق'),
  ('Panda Buddy', 'باندا ودود'),
  ('Robot Friend', 'صديق الروبوت'),
  ('Sweet Bunny', 'أرنب لطيف'),
  ('Fun Monkey', 'قرد مرح'),
  ('Honey Bear', 'دب العسل'),
  ('Clever Fox', 'ثعلب ذكي'),
  ('Space Kid', 'رائد فضاء صغير'),
  // 22 wholesome MIT Fluent 3D Emoji (hc_016..hc_037)
  ('Ninja Hero', 'بطل النينجا'),
  ('3D Astronaut', 'رائد فضاء 3D'),
  ('Detective Hero', 'المحقق الذكي'),
  ('Royal Prince', 'أمير شجاع'),
  ('Royal Princess', 'أميرة ذكية'),
  ('3D Robot', 'روبوت 3D'),
  ('Jade Dragon', 'تنين اليشم'),
  ('Dragon Face', 'وجه التنين'),
  ('3D T-Rex', 'تي ريكس 3D'),
  ('Sauropod', 'ديناصور طويل'),
  ('Brave Lion', 'أسد شجاع'),
  ('Tiger Face', 'نمر قوي'),
  ('Gray Wolf', 'ذئب ذكي'),
  ('Red Fox', 'ثعلب أحمر'),
  ('3D Panda', 'باندا 3D'),
  ('Gold Crown', 'تاج ذهبي'),
  ('Hero Shield', 'درع البطل'),
  ('Crossed Swords', 'سيفان'),
  ('Thunder Bolt', 'صاعقة القوة'),
  ('Space Rocket', 'صاروخ الفضاء'),
  ('Magic Wand', 'عصا سحرية'),
  ('Gold Trophy', 'كأس البطولة'),
  // 13 friendly mecha hero bots (hc_038..hc_050)
  ('Azure Mech', 'روبوت أزرق'),
  ('Teal Guard', 'حارس فيروزي'),
  ('Amber Bot', 'روبوت ذهبي'),
  ('Cobalt Mech', 'روبوت كوبالت'),
  ('Emerald Bot', 'روبوت زمردي'),
  ('Crimson Guard', 'حارس قرمزي'),
  ('Indigo Mech', 'روبوت نيلي'),
  ('Sky Guard', 'حارس السماء'),
  ('Mint Mech', 'روبوت نعناع'),
  ('Solar Bot', 'روبوت شمسي'),
  ('Steel Guard', 'حارس فولاذي'),
  ('Turbo Bot', 'روبوت توربو'),
  ('Prime Mech', 'روبوت برايم'),
];

const _studyWebpNames = <(String en, String ar)>[
  ('Book Stack', 'مجموعة كتب'),
  ('Pink Bow', 'فيونكة وردية'),
  ('Kraft Notebook', 'دفتر أنيق'),
  ('Cozy Pencil', 'قلم رصاص'),
  ('Grad Cap', 'قبعة تخرج'),
  ('World Globe', 'كرة أرضية'),
  ('Paper Plane', 'طائرة ورقية'),
  ('Study Mug', 'كوب أقلام'),
  ('Note Page', 'ورقة ملاحظات'),
  ('Alarm Clock', 'منبّه الدراسة'),
  ('Backpack', 'حقيبة مدرسية'),
  ('Open Book', 'كتاب مفتوح'),
  ('Highlighter', 'قلم تحديد'),
  ('Calculator', 'آلة حاسبة'),
  ('Pencil Cup', 'حافظة أقلام'),
  ('Violet Books', 'كتب بنفسجية'),
  ('Science Flask', 'دورق علوم'),
  ('Lilac Pad', 'دفتر لافندر'),
  ('Red Apple', 'تفاحة حمراء'),
  ('Blue Pen', 'قلم حبر'),
  ('Classic Books', 'كتب كلاسيكية'),
  ('Set Square', 'مثلث هندسة'),
  ('Wood Ruler', 'مسطرة خشب'),
  ('Desk Plant', 'نبتة مكتب'),
  ('Mesh Holder', 'سلة أقلام'),
];

List<SorobanSticker> _buildCatalog() {
  final list = <SorobanSticker>[];

  // 1. Merged Heroes & Cartoon (50 wholesome WebP stickers)
  for (var i = 1; i <= 50; i++) {
    final padded = i.toString().padLeft(3, '0');
    final (en, ar) = _hcNames[i - 1];
    final (p, a) = _pastelPalettes[i % _pastelPalettes.length];
    list.add(
      SorobanSticker(
        id: 'hc_$i',
        nameEn: en,
        nameAr: ar,
        category: StickerCategory.heroesCartoon,
        primaryColor: p,
        accentColor: a,
        assetPath: 'assets/stickers/heroes_cartoon/hc_$padded.webp',
      ),
    );
  }

  // 3. Motivation & Scholar Chibi (50 cozy pastel original SVGs — 25 boy + 25 girl!)
  const mottos = <(String tagAr, String tagEn, String en, String ar)>[
    ('أحسنت', 'Bravo!', 'Well Done', 'أحسنت'),
    ('ممتاز', 'Super!', 'Excellent', 'ممتاز'),
    ('إبداع', 'Idea!', 'Creative', 'إبداع'),
    ('بطل', 'Hero!', 'Champion', 'بطل'),
    ('رائع', 'Great!', 'Awesome', 'رائع'),
    ('واصل', 'Go On!', 'Keep Going', 'واصل'),
    ('فكرة', 'Smart!', 'Great Idea', 'فكرة حلوة'),
    ('تركيز', 'Focus!', 'Stay Focused', 'تركيز'),
    ('ذكاء', 'Genius', 'Smart Mind', 'ذكاء'),
    ('نجاح', 'Win!', 'Success', 'نجاح'),
    ('A+', 'A+', 'Grade A+', 'امتياز A+'),
    ('100%', '100%', 'Perfect Score', 'مئة بالمئة'),
    ('نجم', 'Star', 'Star Effort', 'مجهود نجمي'),
    ('قمة', 'Top!', 'Top Level', 'القمة'),
    ('مثابرة', 'Keep Up', 'Persistence', 'مثابرة'),
    ('تقدّم', 'Up!', 'Progress', 'تقدّم مميز'),
    ('عزم', 'Strong', 'Determined', 'عزم قوي'),
    ('ثقة', 'Ready!', 'Confident', 'ثقة'),
    ('سرعة', 'Fast!', 'Fast Brain', 'سرعة'),
    ('دقة', 'Exact!', 'Accurate', 'دقة'),
    ('قراءة', 'Read!', 'Read More', 'قراءة'),
    ('تنظيم', 'Neat!', 'Organized', 'تنظيم'),
    ('تألّق', 'Shine!', 'Shine Bright', 'تألّق'),
    ('تعلّم', 'Learn!', 'Keep Learning', 'تعلّم'),
    ('هدف', 'Goal!', 'Goal Reached', 'هدف محقّق'),
  ];
  for (var i = 0; i < 50; i++) {
    final isGirl = i >= 25;
    final (tagAr, tagEn, en, ar) = mottos[i % 25];
    final (p, a) = _pastelPalettes[i % _pastelPalettes.length];
    final prop = i.isEven
        ? '<polygon points="10,16 12,20 16,20 13,23 14,27 10,25 6,27 7,23 4,20 8,20" fill="#FFD54F" stroke="$_ink" stroke-width="1.2"/>'
        : '<path d="M11 26 C6 23 5 18 8.5 16.5 C10 16 10.7 17.3 11 18.2 C11.3 17.3 12 16 13.5 16.5 C17 18 16 23 11 26 Z" fill="#FF8FA3" stroke="$_ink" stroke-width="1.2"/>';
    list.add(
      SorobanSticker(
        id: 'mot_${i + 1}',
        nameEn: '${isGirl ? "Girl" : "Boy"}: $en',
        nameAr: '${isGirl ? "بطلة" : "بطل"}: $ar',
        category: StickerCategory.motivation,
        primaryColor: p,
        accentColor: a,
        badgeEn: tagEn,
        badgeAr: isGirl && tagAr == 'بطل' ? 'بطلة' : tagAr,
        svgMarkup: _motivationSvg(
          isGirl: isGirl,
          c: p,
          a: a,
          prop: prop,
        ),
      ),
    );
  }

  // 4. Math, Abacus & Study (50 = 25 cozy sliced school WebPs + 25 matching pastel SVGs)
  for (var i = 1; i <= 25; i++) {
    final padded = i.toString().padLeft(3, '0');
    final (en, ar) = _studyWebpNames[i - 1];
    final (p, a) = _pastelPalettes[i % _pastelPalettes.length];
    list.add(
      SorobanSticker(
        id: 'study_$i',
        nameEn: en,
        nameAr: ar,
        category: StickerCategory.mathBrain,
        primaryColor: p,
        accentColor: a,
        assetPath: 'assets/stickers/study/study_$padded.webp',
      ),
    );
  }
  const mathSvgDefs = <(String kind, String lbl, String en, String ar)>[
    ('abacus', '', 'Mini Soroban', 'سوروبان صغير'),
    ('abacus', '', 'Mint Soroban', 'سوروبان نعناع'),
    ('abacus', '', 'Gold Soroban', 'سوروبان ذهبي'),
    ('brain', '', 'Super Brain', 'عقل عبقري'),
    ('brain', '', 'Focus Mind', 'عقل مركز'),
    ('bulb', '', 'Bright Idea', 'فكرة مضيئة'),
    ('bulb', '', 'Math Spark', 'إشراقة رياضيات'),
    ('sym', '+', 'Plus +', 'جمع +'),
    ('sym', '−', 'Minus −', 'طرح −'),
    ('sym', '×', 'Times ×', 'ضرب ×'),
    ('sym', '÷', 'Divide ÷', 'قسمة ÷'),
    ('sym', '=', 'Equals =', 'يساوي ='),
    ('sym', '%', 'Percent %', 'نسبة %'),
    ('sym', 'π', 'Pi π', 'باي π'),
    ('sym', '√', 'Root √', 'جذر √'),
    ('sym', '0', 'Digit 0', 'رقم 0'),
    ('sym', '1', 'Digit 1', 'رقم 1'),
    ('sym', '2', 'Digit 2', 'رقم 2'),
    ('sym', '3', 'Digit 3', 'رقم 3'),
    ('sym', '4', 'Digit 4', 'رقم 4'),
    ('sym', '5', 'Digit 5', 'رقم 5'),
    ('sym', '6', 'Digit 6', 'رقم 6'),
    ('sym', '7', 'Digit 7', 'رقم 7'),
    ('sym', '8', 'Digit 8', 'رقم 8'),
    ('sym', '9', 'Digit 9', 'رقم 9'),
  ];
  for (var i = 0; i < mathSvgDefs.length; i++) {
    final (kind, lbl, en, ar) = mathSvgDefs[i];
    final (p, a) = _pastelPalettes[i % _pastelPalettes.length];
    list.add(
      SorobanSticker(
        id: 'math_${i + 1}',
        nameEn: en,
        nameAr: ar,
        category: StickerCategory.mathBrain,
        primaryColor: p,
        accentColor: a,
        svgMarkup: _mathSvg(kind, p, a, label: lbl),
      ),
    );
  }

  // Helper to generate EXACTLY 50 varied pastel stickers per classic category.
  void addFifty({
    required StickerCategory cat,
    required String prefix,
    required List<(String kind, String en, String ar)> baseKinds,
    required String Function(String kind, Color c, Color a) builder,
  }) {
    const tints = [
      ('Blush', 'وردي'),
      ('Sky', 'سماوي'),
      ('Mint', 'نعناع'),
      ('Butter', 'زبدي'),
      ('Lavender', 'لافندر'),
      ('Peach', 'خوخي'),
      ('Teal', 'فيروزي'),
      ('Coral', 'مرجاني'),
      ('Pearl', 'لؤلؤي'),
      ('Sand', 'رملي'),
    ];
    for (var i = 0; i < 50; i++) {
      final (kind, en, ar) = baseKinds[i % baseKinds.length];
      final (tn, ta) = tints[(i ~/ baseKinds.length) % tints.length];
      final (p, a) = _pastelPalettes[i % _pastelPalettes.length];
      list.add(
        SorobanSticker(
          id: '${prefix}_${i + 1}',
          nameEn: '$tn $en',
          nameAr: '$ar $ta',
          category: cat,
          primaryColor: p,
          accentColor: a,
          svgMarkup: builder(kind, p, a),
        ),
      );
    }
  }

  // 5. Animals (50 cozy pastel)
  addFifty(
    cat: StickerCategory.animals,
    prefix: 'animal',
    builder: _animalSvg,
    baseKinds: const [
      ('cat', 'Cat', 'قطة'),
      ('bunny', 'Bunny', 'أرنب'),
      ('bear', 'Bear', 'دب'),
      ('panda', 'Panda', 'باندا'),
      ('fox', 'Fox', 'ثعلب'),
    ],
  );

  // 6. Nature (50 cozy pastel — ZERO rainbows!)
  addFifty(
    cat: StickerCategory.nature,
    prefix: 'nature',
    builder: _natureSvg,
    baseKinds: const [
      ('flower', 'Flower', 'زهرة'),
      ('sun', 'Sun', 'شمس'),
      ('leaf', 'Leaf', 'ورقة'),
      ('cloud', 'Cloud', 'غيمة'),
      ('tree', 'Pine', 'صنوبر'),
    ],
  );

  // 7. Space (50 cozy pastel)
  addFifty(
    cat: StickerCategory.space,
    prefix: 'space',
    builder: _spaceSvg,
    baseKinds: const [
      ('rocket', 'Rocket', 'صاروخ'),
      ('planet', 'Saturn', 'زحل'),
      ('moon', 'Moon', 'هلال'),
      ('star', 'Star', 'نجمة'),
      ('rocket', 'Shuttle', 'مكوك'),
    ],
  );

  // 8. Sweets (50 cozy pastel)
  addFifty(
    cat: StickerCategory.sweets,
    prefix: 'sweet',
    builder: _sweetsSvg,
    baseKinds: const [
      ('cupcake', 'Cupcake', 'كب كيك'),
      ('donut', 'Donut', 'دونات'),
      ('icecream', 'Cone', 'مثلجات'),
      ('candy', 'Candy', 'حلوى'),
      ('cupcake', 'Muffin', 'مافن'),
    ],
  );

  // 9. Japanese (50 cozy pastel)
  addFifty(
    cat: StickerCategory.japanese,
    prefix: 'jp',
    builder: _japaneseSvg,
    baseKinds: const [
      ('torii', 'Torii', 'بوابة توري'),
      ('fuji', 'Mt. Fuji', 'جبل فوجي'),
      ('fan', 'Fan', 'مروحة'),
      ('wave', 'Wave', 'موجة'),
      ('fuji', 'Summit', 'قمة فوجي'),
    ],
  );

  // 10. Sports & Awards (50 cozy pastel)
  addFifty(
    cat: StickerCategory.sportsAwards,
    prefix: 'award',
    builder: _sportsSvg,
    baseKinds: const [
      ('crown', 'Crown', 'تاج'),
      ('trophy', 'Trophy', 'كأس'),
      ('music', 'Note', 'نغمة'),
      ('heart', 'Heart', 'قلب'),
      ('trophy', 'Cup', 'بطولة'),
    ],
  );

  return list;
}

/// All **450 strictly kid-safe stickers** (`9 × 50` categories).
final List<SorobanSticker> kSorobanStickers = _buildCatalog();

/// Interleaved mixed order across all **9 categories** so the default `"All / Mixed"`
/// gallery view blends Heroes & Cartoon, Motivation, Math/Study, Animals,
/// Nature, Space, Sweets, Japanese, and Awards smoothly.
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
  // Safe migration fallback for legacy V12 hero_*/cartoon_* IDs
  if (id.startsWith('hero_')) {
    final n = int.tryParse(id.substring(5)) ?? 1;
    final mapped = 'hc_${((n - 1) % 50) + 1}';
    return findStickerById(mapped);
  }
  if (id.startsWith('cartoon_')) {
    final n = int.tryParse(id.substring(8)) ?? 1;
    final mapped = 'hc_${((n - 1) % 50) + 1}';
    return findStickerById(mapped);
  }
  if (id.startsWith('anime_')) {
    final n = int.tryParse(id.substring(6)) ?? 1;
    final mapped = 'hc_${((n - 1) % 50) + 1}';
    return findStickerById(mapped);
  }
  return null;
}
