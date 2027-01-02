import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/rewards/sticker_rewards_state.dart';
import '../../core/theme/brand_palette.dart';
import '../../core/theme/stickers_catalog.dart';

/// Shared sleek horizontal sticker category bar matching the Rewards Album
/// design across `RewardsAlbumScreen`, `StickersGalleryView`, and Studio Picker.
class StickerCategoryBar extends StatelessWidget {
  const StickerCategoryBar({
    super.key,
    required this.selectedCategory,
    required this.onSelected,
    this.includeAll = true,
    this.allLabel,
    this.rewards,
    this.keyPrefix = 'sticker_cat',
    this.margin = const EdgeInsets.symmetric(horizontal: 12),
  });

  /// `null` represents the "All / Mixed" pill when [includeAll] is true.
  final StickerCategory? selectedCategory;
  final ValueChanged<StickerCategory?> onSelected;
  final bool includeAll;
  final String? allLabel;
  final StickerRewardsState? rewards;
  final String keyPrefix;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      margin: margin,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: kBrandNavySurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: kBrandNavyOutline.withValues(alpha: 0.65),
        ),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            if (includeAll)
              _CategoryPill(
                pillKey: Key('${keyPrefix}_all'),
                icon: LucideIcons.sparkles,
                label: allLabel ?? (isAr ? 'الكل' : 'All'),
                countText: rewards != null
                    ? '${rewards!.unlockedCount}/${StickerCatalog.totalCount}'
                    : null,
                selected: selectedCategory == null,
                completed: false,
                onTap: () => onSelected(null),
              ),
            for (final meta in StickerCatalog.categoryMetas)
              _CategoryPill(
                pillKey: Key('${keyPrefix}_${meta.category.name}'),
                icon: meta.icon,
                label: isAr ? meta.nameAr : meta.nameEn,
                countText: rewards != null
                    ? '${rewards!.unlockedCountForCategory(meta.category)}/20'
                    : null,
                selected: selectedCategory == meta.category,
                completed: rewards?.isCategoryComplete(meta.category) ?? false,
                onTap: () => onSelected(meta.category),
              ),
          ],
        ),
      ),
    );
  }
}

class _CategoryPill extends StatelessWidget {
  const _CategoryPill({
    this.pillKey,
    required this.icon,
    required this.label,
    required this.selected,
    required this.completed,
    required this.onTap,
    this.countText,
  });

  final Key? pillKey;
  final IconData icon;
  final String label;
  final String? countText;
  final bool selected;
  final bool completed;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final fg = selected ? kBrandGold : Colors.white.withValues(alpha: 0.74);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: selected
            ? kBrandGold.withValues(alpha: 0.22)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          key: pillKey,
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Container(
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: selected
                  ? Border.all(color: kBrandGold.withValues(alpha: 0.65))
                  : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 14, color: fg),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    color: fg,
                    fontSize: selected ? 12 : 11.5,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
                if (countText != null) ...[
                  const SizedBox(width: 5),
                  Text(
                    countText!,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: completed ? const Color(0xFF4ADE80) : fg,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
