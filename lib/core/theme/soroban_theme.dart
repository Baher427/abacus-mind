import 'package:flutter/material.dart';

import 'bead_shape.dart';
import 'ceramic_themes.dart';
import 'glass_themes.dart';
import 'wood_themes.dart';

export 'bead_shape.dart';
export 'ceramic_themes.dart';
export 'glass_themes.dart';
export 'wood_themes.dart';

/// Complete visual specification for one Soroban style (Wood, Glass, or Ceramic).
///
/// Supports unmistakable **3-state bead feedback**:
/// 1. **Inactive** (resting away from beam): calm, deeper base color (`heavenBeadTop` / `earthBeadTop`).
/// 2. **Touched / Grabbed** (finger down or sliding): luminous highlight (`touchBeadColor`) on the
///    exact bead(s) being moved.
/// 3. **Active** (engaged against the reckoning beam): vivid, illuminated color
///    (`activeHeavenBead` / `activeEarthBead`).
class SorobanThemeData {
  const SorobanThemeData({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.materialCategory,
    required this.defaultBeadShape,
    required this.brightness,
    required this.primary,
    required this.secondary,
    required this.scaffoldBg,
    required this.surfaceColor,
    required this.boardBackingTop,
    required this.boardBackingBottom,
    required this.frameOuter,
    required this.frameInner,
    required this.beamColor,
    required this.beamHighlight,
    required this.unitDotColor,
    required this.rodColor,
    required this.heavenBeadTop,
    required this.heavenBeadBottom,
    required this.earthBeadTop,
    required this.earthBeadBottom,
    required this.activeHeavenBead,
    required this.activeEarthBead,
    required this.beadBorder,
    required this.activeGlow,
    this.touchBeadColor = const Color(0xFFFFFFFF),
    this.neonActiveCore = false,
    this.woodGrainOpacity = 0.16,
    this.kidsEarthPalette,
    this.numberTextColor,
    this.zeroDigitColor,
    this.placeLabelColor,
    this.unitLabelColor,
    this.boardSurfaceColor,
    this.customBeadShape,
  });

  final String id;
  final String name;
  final String subtitle;
  final MaterialCategory materialCategory;
  final BeadShape defaultBeadShape;
  final Brightness brightness;
  final Color primary;
  final Color secondary;
  final Color scaffoldBg;
  final Color surfaceColor;
  final Color boardBackingTop;
  final Color boardBackingBottom;
  final Color frameOuter;
  final Color frameInner;
  final Color beamColor;
  final Color beamHighlight;
  final Color unitDotColor;
  final Color rodColor;
  final Color heavenBeadTop;
  final Color heavenBeadBottom;
  final Color earthBeadTop;
  final Color earthBeadBottom;
  final Color activeHeavenBead;
  final Color activeEarthBead;
  final Color touchBeadColor;
  final bool neonActiveCore;
  final Color beadBorder;
  final Color activeGlow;
  final double woodGrainOpacity;
  final List<Color>? kidsEarthPalette;

  /// Optional per-board customizable text & outer surface colors (never mutate
  /// the global Material app theme).
  final Color? numberTextColor;
  final Color? zeroDigitColor;
  final Color? placeLabelColor;
  final Color? unitLabelColor;
  final Color? boardSurfaceColor;

  /// Optional saved bead shape persisted with a custom Studio design.
  final BeadShape? customBeadShape;

  bool get isDark => brightness == Brightness.dark;

  Color get effectiveNumberTextColor => numberTextColor ?? primary;
  Color get effectiveZeroDigitColor =>
      zeroDigitColor ?? (isDark ? Colors.white38 : Colors.black38);
  Color get effectivePlaceLabelColor =>
      placeLabelColor ?? (isDark ? Colors.white60 : Colors.black54);
  Color get effectiveUnitLabelColor => unitLabelColor ?? primary;
  Color get effectiveBoardSurfaceColor => boardSurfaceColor ?? scaffoldBg;

  Color get inactiveHeavenTint => heavenBeadTop;

  Color inactiveEarthTint(int beadIndex) {
    final palette = kidsEarthPalette;
    if (palette != null && palette.isNotEmpty) {
      return Color.lerp(palette[beadIndex % palette.length], Colors.black, 0.24)!;
    }
    return earthBeadTop;
  }

  Color activeEarthTint(int beadIndex) {
    final palette = kidsEarthPalette;
    if (palette != null && palette.isNotEmpty) {
      return Color.lerp(palette[beadIndex % palette.length], Colors.white, 0.18)!;
    }
    return activeEarthBead;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'subtitle': subtitle,
        'materialCategory': materialCategory.name,
        'defaultBeadShape': defaultBeadShape.name,
        'isDark': isDark,
        'primary': primary.toARGB32(),
        'secondary': secondary.toARGB32(),
        'scaffoldBg': scaffoldBg.toARGB32(),
        'surfaceColor': surfaceColor.toARGB32(),
        'boardBackingTop': boardBackingTop.toARGB32(),
        'boardBackingBottom': boardBackingBottom.toARGB32(),
        'frameOuter': frameOuter.toARGB32(),
        'frameInner': frameInner.toARGB32(),
        'beamColor': beamColor.toARGB32(),
        'beamHighlight': beamHighlight.toARGB32(),
        'unitDotColor': unitDotColor.toARGB32(),
        'rodColor': rodColor.toARGB32(),
        'heavenBeadTop': heavenBeadTop.toARGB32(),
        'heavenBeadBottom': heavenBeadBottom.toARGB32(),
        'earthBeadTop': earthBeadTop.toARGB32(),
        'earthBeadBottom': earthBeadBottom.toARGB32(),
        'activeHeavenBead': activeHeavenBead.toARGB32(),
        'activeEarthBead': activeEarthBead.toARGB32(),
        'touchBeadColor': touchBeadColor.toARGB32(),
        'beadBorder': beadBorder.toARGB32(),
        'activeGlow': activeGlow.toARGB32(),
        'neonActiveCore': neonActiveCore,
        if (numberTextColor != null)
          'numberTextColor': numberTextColor!.toARGB32(),
        if (zeroDigitColor != null)
          'zeroDigitColor': zeroDigitColor!.toARGB32(),
        if (placeLabelColor != null)
          'placeLabelColor': placeLabelColor!.toARGB32(),
        if (unitLabelColor != null)
          'unitLabelColor': unitLabelColor!.toARGB32(),
        if (boardSurfaceColor != null)
          'boardSurfaceColor': boardSurfaceColor!.toARGB32(),
        if (customBeadShape != null) 'customBeadShape': customBeadShape!.name,
      };

  factory SorobanThemeData.fromJson(Map<String, dynamic> json) {
    Color c(String key, int fallback) =>
        Color((json[key] as num?)?.toInt() ?? fallback);
    Color? cOpt(String key) =>
        json[key] is num ? Color((json[key] as num).toInt()) : null;
    final matName = json['materialCategory'] as String?;
    final mat = MaterialCategory.values.firstWhere(
      (e) => e.name == matName,
      orElse: () => MaterialCategory.wood,
    );
    return SorobanThemeData(
      id: (json['id'] as String?) ?? 'custom_${DateTime.now().millisecondsSinceEpoch}',
      name: (json['name'] as String?) ?? 'Custom Soroban',
      subtitle: (json['subtitle'] as String?) ?? 'Custom Studio Design',
      materialCategory: mat,
      defaultBeadShape: beadShapeFromName(json['defaultBeadShape'] as String?),
      brightness: (json['isDark'] as bool? ?? false)
          ? Brightness.dark
          : Brightness.light,
      primary: c('primary', 0xFF7B4A24),
      secondary: c('secondary', 0xFFC98A3A),
      scaffoldBg: c('scaffoldBg', 0xFFF5EFE5),
      surfaceColor: c('surfaceColor', 0xFFFFFCF7),
      boardBackingTop: c('boardBackingTop', 0xFFEBDFCA),
      boardBackingBottom: c('boardBackingBottom', 0xFFD8C2A1),
      frameOuter: c('frameOuter', 0xFF3E2212),
      frameInner: c('frameInner', 0xFF683B20),
      beamColor: c('beamColor', 0xFF361D0F),
      beamHighlight: c('beamHighlight', 0xFF8C5B3A),
      unitDotColor: c('unitDotColor', 0xFFF7EBD0),
      rodColor: c('rodColor', 0xFFC5A36E),
      heavenBeadTop: c('heavenBeadTop', 0xFF9C6830),
      heavenBeadBottom: c('heavenBeadBottom', 0xFF6E4315),
      earthBeadTop: c('earthBeadTop', 0xFF8E5D2B),
      earthBeadBottom: c('earthBeadBottom', 0xFF5D3812),
      activeHeavenBead: c('activeHeavenBead', 0xFFF5BC52),
      activeEarthBead: c('activeEarthBead', 0xFFEBAC42),
      touchBeadColor: c('touchBeadColor', 0xFFFFFFFF),
      beadBorder: c('beadBorder', 0xFF3B200B),
      activeGlow: c('activeGlow', 0xFFF5B63B),
      neonActiveCore: (json['neonActiveCore'] as bool?) ?? false,
      numberTextColor: cOpt('numberTextColor'),
      zeroDigitColor: cOpt('zeroDigitColor'),
      placeLabelColor: cOpt('placeLabelColor'),
      unitLabelColor: cOpt('unitLabelColor'),
      boardSurfaceColor: cOpt('boardSurfaceColor'),
      customBeadShape: json['customBeadShape'] is String
          ? beadShapeFromName(json['customBeadShape'] as String)
          : null,
    );
  }

  ThemeData toMaterialTheme() {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: primary,
      secondary: secondary,
      brightness: brightness,
      surface: surfaceColor,
    );

    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Roboto',
      brightness: brightness,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: scaffoldBg,
      appBarTheme: AppBarTheme(
        backgroundColor: scaffoldBg,
        foregroundColor: colorScheme.onSurface,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          fontFamily: 'Roboto',
          fontSize: 19,
          fontWeight: FontWeight.w700,
          color: colorScheme.onSurface,
          letterSpacing: -0.2,
        ),
      ),
      cardTheme: CardThemeData(
        color: surfaceColor,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: colorScheme.outlineVariant.withValues(alpha: 0.45),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Roboto',
            fontWeight: FontWeight.w700,
            fontSize: 14.5,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(
            fontFamily: 'Roboto',
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}

/// All **30** handcrafted built-in styles: **Wood (10)** + **Glass (10)** + **Ceramic (10)**.
const List<SorobanThemeData> kSorobanThemes = [
  ...kWoodSorobanThemes,
  ...kGlassSorobanThemes,
  ...kCeramicSorobanThemes,
];

/// Returns all 10 styles belonging to [category].
List<SorobanThemeData> themesForCategory(MaterialCategory category) {
  switch (category) {
    case MaterialCategory.wood:
      return kWoodSorobanThemes;
    case MaterialCategory.glass:
      return kGlassSorobanThemes;
    case MaterialCategory.ceramic:
      return kCeramicSorobanThemes;
  }
}

const Map<String, String> _legacyThemeAliases = {
  'classic_hinoki': 'wood_unshu_tsuge',
  'unshu_tsuge': 'wood_unshu_tsuge',
  'kyoto_rosewood': 'wood_kyoto_rosewood',
  'kids_montessori': 'wood_kids_rainbow',
  'matcha_zen': 'wood_matcha_bamboo',
  'royal_mahogany': 'wood_royal_mahogany',
  'midnight_sumi': 'ceramic_midnight_gold',
  'nordic_ivory': 'ceramic_nordic_ivory',
  'high_contrast': 'ceramic_high_contrast',
  'sakura_wood': 'ceramic_sakura',
};

SorobanThemeData findSorobanTheme(
  String id, {
  List<SorobanThemeData> customThemes = const [],
}) {
  for (final ct in customThemes) {
    if (ct.id == id) return ct;
  }
  final resolved = _legacyThemeAliases[id] ?? id;
  for (final theme in kSorobanThemes) {
    if (theme.id == resolved) return theme;
  }
  return kWoodSorobanThemes[1]; // Default Unshu Tsuge Boxwood
}
