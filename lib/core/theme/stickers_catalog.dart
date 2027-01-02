import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import 'stickers_200_data.dart';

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
        stickerId: (json['stickerId'] as String?) ?? 'c01_01_wise_owl',
        x: ((json['x'] as num?)?.toDouble() ?? 0.5).clamp(0.05, 0.95),
        y: ((json['y'] as num?)?.toDouble() ?? 0.5).clamp(0.05, 0.95),
        scale: ((json['scale'] as num?)?.toDouble() ?? 1.0).clamp(0.35, 2.40),
        rotation: ((json['rotation'] as num?)?.toDouble() ?? 0.0)
            .clamp(-math.pi, math.pi),
        opacity: ((json['opacity'] as num?)?.toDouble() ?? 0.92).clamp(0.20, 1.0),
        visible: (json['visible'] as bool?) ?? true,
      );
}

/// **10 original, family-safe sticker categories (200 total WebP stickers, 20 each)**.
enum StickerCategory {
  originalCharacters,
  schoolSupplies,
  mathAbacus,
  scienceHobbies,
  rewardsBadges,
  fantasyHeroes,
  animalsNature,
  spaceVehicles,
  studyEmotions,
  arabicEncouragement,
}

StickerCategory _categoryFromName(String name) {
  for (final c in StickerCategory.values) {
    if (c.name == name) return c;
  }
  return StickerCategory.originalCharacters;
}

/// Metadata & completion reward title for one sticker category.
class StickerCategoryMeta {
  const StickerCategoryMeta({
    required this.category,
    required this.id,
    required this.slug,
    required this.nameAr,
    required this.nameEn,
    required this.completionTitleAr,
    required this.completionTitleEn,
    required this.icon,
    required this.accentColor,
  });

  final StickerCategory category;
  final String id;
  final String slug;
  final String nameAr;
  final String nameEn;
  final String completionTitleAr;
  final String completionTitleEn;
  final IconData icon;
  final Color accentColor;
}

/// Single-source-of-truth sticker model consumed by both the Abacus sticker
/// picker and the gamified Rewards Album.
class StickerModel {
  const StickerModel({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    required this.category,
    required this.categoryId,
    required this.categoryNameAr,
    required this.categoryNameEn,
    required this.categoryIcon,
    required this.primaryColor,
    required this.accentColor,
    required this.isStarter,
    this.svgMarkup,
    this.assetPath,
  });

  final String id;
  final String nameAr;
  final String nameEn;
  final StickerCategory category;
  final String categoryId;
  final String categoryNameAr;
  final String categoryNameEn;
  final IconData categoryIcon;
  final Color primaryColor;
  final Color accentColor;
  final bool isStarter;
  final String? svgMarkup;
  final String? assetPath;
}

/// Backward-compatible alias for existing board/studio widgets.
typedef SorobanSticker = StickerModel;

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

const List<StickerCategoryMeta> _kCategoryMetas = [
  StickerCategoryMeta(
    category: StickerCategory.originalCharacters,
    id: 'original_characters',
    slug: '01_original_characters_20',
    nameAr: 'شخصيات أصلية',
    nameEn: 'Original Characters',
    completionTitleAr: 'صديق الأبطال',
    completionTitleEn: 'Hero Companion',
    icon: LucideIcons.smile,
    accentColor: Color(0xFF38BDF8),
  ),
  StickerCategoryMeta(
    category: StickerCategory.schoolSupplies,
    id: 'school_supplies',
    slug: '02_school_supplies_20',
    nameAr: 'أدوات المدرسة',
    nameEn: 'School Supplies',
    completionTitleAr: 'بطل المدرسة',
    completionTitleEn: 'School Champion',
    icon: LucideIcons.pencilRuler,
    accentColor: Color(0xFFF59E0B),
  ),
  StickerCategoryMeta(
    category: StickerCategory.mathAbacus,
    id: 'math_abacus',
    slug: '03_math_abacus_numbers_20',
    nameAr: 'الحساب والمعداد',
    nameEn: 'Math & Abacus',
    completionTitleAr: 'عبقري الحساب',
    completionTitleEn: 'Math Genius',
    icon: LucideIcons.calculator,
    accentColor: Color(0xFF2DD4BF),
  ),
  StickerCategoryMeta(
    category: StickerCategory.scienceHobbies,
    id: 'science_hobbies',
    slug: '04_science_gear_hobbies_20',
    nameAr: 'العلوم والهوايات',
    nameEn: 'Science & Hobbies',
    completionTitleAr: 'مستكشف العلوم',
    completionTitleEn: 'Science Explorer',
    icon: LucideIcons.telescope,
    accentColor: Color(0xFF818CF8),
  ),
  StickerCategoryMeta(
    category: StickerCategory.rewardsBadges,
    id: 'rewards_badges',
    slug: '05_rewards_badges_20',
    nameAr: 'الجوائز والأوسمة',
    nameEn: 'Rewards & Badges',
    completionTitleAr: 'نجم البطولات',
    completionTitleEn: 'Trophy Legend',
    icon: LucideIcons.trophy,
    accentColor: Color(0xFFE8AD36),
  ),
  StickerCategoryMeta(
    category: StickerCategory.fantasyHeroes,
    id: 'fantasy_heroes',
    slug: '06_3d_fantasy_heroes_20',
    nameAr: 'أبطال الخيال',
    nameEn: 'Fantasy Heroes',
    completionTitleAr: 'حارس الخيال',
    completionTitleEn: 'Fantasy Guardian',
    icon: LucideIcons.shield,
    accentColor: Color(0xFFA78BFA),
  ),
  StickerCategoryMeta(
    category: StickerCategory.animalsNature,
    id: 'animals_nature',
    slug: '07_3d_animals_nature_20',
    nameAr: 'الحيوانات والطبيعة',
    nameEn: 'Animals & Nature',
    completionTitleAr: 'صديق الطبيعة',
    completionTitleEn: 'Nature Friend',
    icon: LucideIcons.pawPrint,
    accentColor: Color(0xFF34D399),
  ),
  StickerCategoryMeta(
    category: StickerCategory.spaceVehicles,
    id: 'space_vehicles',
    slug: '08_3d_space_vehicles_20',
    nameAr: 'الفضاء والمركبات',
    nameEn: 'Space & Vehicles',
    completionTitleAr: 'رائد الفضاء',
    completionTitleEn: 'Space Pioneer',
    icon: LucideIcons.rocket,
    accentColor: Color(0xFF60A5FA),
  ),
  StickerCategoryMeta(
    category: StickerCategory.studyEmotions,
    id: 'study_emotions',
    slug: '09_3d_study_emotions_20',
    nameAr: 'مشاعر التعلم',
    nameEn: 'Study Emotions',
    completionTitleAr: 'روح الحماس',
    completionTitleEn: 'Spirit of Joy',
    icon: LucideIcons.sparkles,
    accentColor: Color(0xFFF472B6),
  ),
  StickerCategoryMeta(
    category: StickerCategory.arabicEncouragement,
    id: 'arabic_encouragement',
    slug: '10_3d_arabic_encouragement_20',
    nameAr: 'عبارات تشجيعية',
    nameEn: 'Encouragement',
    completionTitleAr: 'قدوة التميّز',
    completionTitleEn: 'Excellence Star',
    icon: LucideIcons.award,
    accentColor: Color(0xFFFBBF24),
  ),
];

/// Single Source of Truth catalog for all **200 original WebP stickers**.
class StickerCatalog {
  const StickerCatalog._();

  static const int totalCount = 200;

  static const List<StickerCategoryMeta> categoryMetas = _kCategoryMetas;

  static List<StickerCategory> get categories => StickerCategory.values;

  static final Map<StickerCategory, StickerCategoryMeta> _metaMap = {
    for (final m in _kCategoryMetas) m.category: m,
  };

  static StickerCategoryMeta metaFor(StickerCategory category) =>
      _metaMap[category]!;

  /// All 200 original WebP stickers ordered by category.
  static final List<StickerModel> all = List<StickerModel>.unmodifiable([
    for (var i = 0; i < kStickers200Data.length; i++)
      _buildModel(kStickers200Data[i], i),
  ]);

  static StickerModel _buildModel(StickerSeedEntry entry, int i) {
    final category = _categoryFromName(entry.categoryName);
    final meta = metaFor(category);
    final palette = _accentPalettes[i % _accentPalettes.length];
    return StickerModel(
      id: entry.id,
      nameAr: entry.nameAr,
      nameEn: entry.nameEn,
      category: category,
      categoryId: meta.id,
      categoryNameAr: meta.nameAr,
      categoryNameEn: meta.nameEn,
      categoryIcon: meta.icon,
      primaryColor: palette.$1,
      accentColor: palette.$2,
      isStarter: entry.isStarter,
      assetPath: 'assets/stickers/${entry.categorySlug}/${entry.fileName}',
    );
  }

  /// Interleaved mixed order across all 10 categories for the `"All / Mixed"` view.
  static final List<StickerModel> mixed = List<StickerModel>.unmodifiable(() {
    final buckets = [
      for (final c in StickerCategory.values) byCategory(c),
    ];
    final maxLen =
        buckets.fold<int>(0, (prev, b) => b.length > prev ? b.length : prev);
    final out = <StickerModel>[];
    for (var i = 0; i < maxLen; i++) {
      for (final b in buckets) {
        if (i < b.length) out.add(b[i]);
      }
    }
    return out;
  }());

  /// Starter pack: 1 starter sticker per category (10 unlocked on first launch).
  static final List<StickerModel> starterStickers =
      List<StickerModel>.unmodifiable(
    all.where((s) => s.isStarter).toList(),
  );

  static final Map<String, StickerModel> _byId = {
    for (final s in all) s.id: s,
  };

  static final Map<StickerCategory, List<StickerModel>> _byCategory = {
    for (final c in StickerCategory.values)
      c: List<StickerModel>.unmodifiable(
        all.where((s) => s.category == c).toList(),
      ),
  };

  static List<StickerModel> byCategory(StickerCategory category) =>
      _byCategory[category] ?? const [];

  static StickerModel? findById(String? id) {
    if (id == null || id.isEmpty) return null;
    final exact = _byId[id];
    if (exact != null) return exact;

    // Safe migration fallbacks mapping removed legacy IDs to starter stickers.
    if (id.startsWith('ca_') ||
        id.startsWith('hc_') ||
        id.startsWith('hero_') ||
        id.startsWith('cartoon_') ||
        id.startsWith('anime_')) {
      return byCategory(StickerCategory.originalCharacters).first;
    }
    if (id.startsWith('study_') || id.startsWith('math_')) {
      return byCategory(StickerCategory.mathAbacus).first;
    }
    if (id.startsWith('mot_') ||
        id.startsWith('award_') ||
        id.startsWith('jp_')) {
      return byCategory(StickerCategory.rewardsBadges).first;
    }
    if (id.startsWith('animal_') || id.startsWith('nat_') || id.startsWith('sweet_')) {
      return byCategory(StickerCategory.animalsNature).first;
    }
    if (id.startsWith('space_')) {
      return byCategory(StickerCategory.spaceVehicles).first;
    }
    return null;
  }
}

/// Top-level convenience accessors backed by [StickerCatalog].
List<StickerModel> get kSorobanStickers => StickerCatalog.all;

List<StickerModel> get kMixedStickers => StickerCatalog.mixed;

List<StickerModel> stickersForCategory(StickerCategory category) =>
    StickerCatalog.byCategory(category);

StickerModel? findStickerById(String? id) => StickerCatalog.findById(id);
