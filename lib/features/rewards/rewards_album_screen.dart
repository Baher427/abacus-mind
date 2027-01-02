import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/rewards/sticker_rewards_state.dart';
import '../../core/theme/brand_palette.dart';
import '../../core/theme/stickers_catalog.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/sticker_picture.dart';
import '../themes/abacus_studio_screen.dart';

/// Full-screen Dark Navy/Gold gamified **Rewards & Stickers Album** displaying
/// all **200 original WebP stickers** across 10 category shelves with locked
/// silhouettes, unlocked previews, daily streak tracker, and category trophies.
class RewardsAlbumScreen extends StatefulWidget {
  const RewardsAlbumScreen({super.key, this.initialCategoryIndex = 0});

  final int initialCategoryIndex;

  @override
  State<RewardsAlbumScreen> createState() => _RewardsAlbumScreenState();
}

class _RewardsAlbumScreenState extends State<RewardsAlbumScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: StickerCatalog.categories.length,
      vsync: this,
      initialIndex: widget.initialCategoryIndex
          .clamp(0, StickerCatalog.categories.length - 1),
    );
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  String _formatDate(String iso, bool isAr) {
    final parsed = DateTime.tryParse(iso);
    if (parsed == null) return isAr ? 'مفتوح' : 'Unlocked';
    final y = parsed.year;
    final m = parsed.month.toString().padLeft(2, '0');
    final d = parsed.day.toString().padLeft(2, '0');
    return '$y/$m/$d';
  }

  Future<void> _showUnlockedPreview(
    BuildContext context,
    StickerModel sticker,
    String? unlockedIso,
    bool isAr,
  ) async {
    final dateStr = unlockedIso != null && unlockedIso.isNotEmpty
        ? _formatDate(unlockedIso, isAr)
        : (isAr ? 'هدية البداية' : 'Starter Gift');
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        key: const Key('sticker_preview_dialog'),
        backgroundColor: kBrandNavySurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(color: kBrandGold.withValues(alpha: 0.55), width: 1.4),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 156,
                height: 156,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      kBrandGold.withValues(alpha: 0.24),
                      kBrandNavyElevated.withValues(alpha: 0.35),
                    ],
                  ),
                  border: Border.all(
                    color: kBrandGold.withValues(alpha: 0.45),
                    width: 1.5,
                  ),
                ),
                child: StickerPicture(
                  sticker: sticker,
                  cacheSize: 256,
                  fit: BoxFit.contain,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                isAr ? sticker.nameAr : sticker.nameEn,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: kBrandTeal.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: kBrandTeal.withValues(alpha: 0.4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(sticker.categoryIcon, size: 13.5, color: kBrandTeal),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        isAr ? sticker.categoryNameAr : sticker.categoryNameEn,
                        style: const TextStyle(
                          color: kBrandTeal,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(LucideIcons.circleCheck, size: 15, color: Color(0xFF4ADE80)),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      isAr ? 'مفتوح ومتاح على المعداد' : 'Unlocked for your Abacus',
                      style: const TextStyle(
                        color: Color(0xFF4ADE80),
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                      maxLines: 2,
                      textAlign: TextAlign.center,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                isAr ? 'تاريخ الفتح: $dateStr' : 'Unlocked on: $dateStr',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.65),
                  fontSize: 11.5,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: const BorderSide(color: kBrandNavyOutline),
                      ),
                      onPressed: () => Navigator.of(ctx).pop(),
                      child: Text(isAr ? 'إغلاق' : 'Close'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: kBrandGold,
                        foregroundColor: kBrandNavy,
                      ),
                      onPressed: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const AbacusStudioScreen(
                              openStickersTabOnStart: true,
                            ),
                          ),
                        );
                      },
                      icon: const Icon(LucideIcons.sparkles, size: 15),
                      label: Text(
                        isAr ? 'المعداد' : 'Studio',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLockedHint(BuildContext context, bool isAr) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          isAr
              ? 'اجمعها من الدروس والتحديات والوضع الهادئ والفلاش!'
              : 'Earn stickers from lessons, challenges, Zen & Flash!',
        ),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final rewards = controller.rewards;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final rm = ResponsiveMetrics.of(context);
    final unlockedTotal = rewards.unlockedCount;
    final total = StickerCatalog.totalCount;
    final pct = (unlockedTotal / total).clamp(0.0, 1.0);
    final streak = rewards.consecutiveDaysStreak;
    final zenProg = rewards.zenCorrectProgress;

    return Theme(
      data: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F1522),
        colorScheme: const ColorScheme.dark(
          primary: kBrandGold,
          secondary: kBrandTeal,
          surface: kBrandNavySurface,
          onSurface: kBrandCream,
        ),
      ),
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: kBrandNavy,
          surfaceTintColor: Colors.transparent,
          title: Text(
            isAr ? 'ألبوم الجوائز والملصقات' : 'Rewards & Stickers Album',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18),
          ),
          actions: [
            IconButton(
              tooltip: isAr ? 'استوديو المعداد' : 'Abacus Studio',
              icon: const Icon(LucideIcons.paintbrush, color: kBrandTeal),
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const AbacusStudioScreen(
                    openStickersTabOnStart: true,
                  ),
                ),
              ),
            ),
          ],
        ),
        body: AdaptivePageContainer(
          maxWidth: 920,
          child: Column(
            children: [
              // Overall summary hero card
              Padding(
                padding: EdgeInsets.fromLTRB(
                  rm.horizontalPadding,
                  10,
                  rm.horizontalPadding,
                  8,
                ),
                child: Container(
                  key: const Key('rewards_album_summary'),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [kBrandNavyLight, kBrandNavy],
                    ),
                    border: Border.all(
                      color: kBrandGold.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: kBrandGold.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: kBrandGold.withValues(alpha: 0.45),
                              ),
                            ),
                            child: const Icon(
                              LucideIcons.trophy,
                              color: kBrandGold,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Directionality(
                                  textDirection: TextDirection.ltr,
                                  child: Align(
                                    alignment: isAr
                                        ? Alignment.centerRight
                                        : Alignment.centerLeft,
                                    child: Text(
                                      '$unlockedTotal / $total',
                                      key: const Key('rewards_album_total_count'),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w900,
                                        fontFeatures: [
                                          FontFeature.tabularFigures(),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                Text(
                                  isAr
                                      ? 'أكمل كل قسم لفتح كأس التميّز الخاص به!'
                                      : 'Complete every category to earn its Trophy!',
                                  style: TextStyle(
                                    color: Colors.white.withValues(alpha: 0.72),
                                    fontSize: 11.5,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: kBrandGold.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              '${(pct * 100).round()}%',
                              style: const TextStyle(
                                color: kBrandGold,
                                fontSize: 13,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: pct,
                          minHeight: 8,
                          backgroundColor: Colors.white.withValues(alpha: 0.10),
                          valueColor:
                              const AlwaysStoppedAnimation<Color>(kBrandGold),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          _MiniRewardPill(
                            icon: LucideIcons.flame,
                            color: const Color(0xFFFB923C),
                            label: isAr
                                ? 'تتابع التدريب: $streak/${StickerRewardsState.streakBonusIntervalDays} أيام'
                                : 'Streak: $streak/${StickerRewardsState.streakBonusIntervalDays}d',
                          ),
                          _MiniRewardPill(
                            icon: LucideIcons.gift,
                            color: kBrandTeal,
                            label: isAr
                                ? 'هدية الهادئ: $zenProg/${StickerRewardsState.zenGiftInterval}'
                                : 'Zen Gift: $zenProg/${StickerRewardsState.zenGiftInterval}',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              // Scrollable 10-category tabs
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 12),
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: kBrandNavySurface,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: kBrandNavyOutline.withValues(alpha: 0.65),
                  ),
                ),
                child: TabBar(
                  controller: _tabController,
                  isScrollable: true,
                  tabAlignment: TabAlignment.start,
                  dividerColor: Colors.transparent,
                  indicatorSize: TabBarIndicatorSize.tab,
                  indicator: BoxDecoration(
                    color: kBrandGold.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: kBrandGold.withValues(alpha: 0.65),
                    ),
                  ),
                  labelColor: kBrandGold,
                  unselectedLabelColor: Colors.white70,
                  labelStyle: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                  unselectedLabelStyle: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                  labelPadding: const EdgeInsets.symmetric(horizontal: 12),
                  tabs: [
                    for (final meta in StickerCatalog.categoryMetas)
                      Tab(
                        key: Key('album_tab_${meta.category.name}'),
                        height: 36,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(meta.icon, size: 14),
                            const SizedBox(width: 5),
                            Text(isAr ? meta.nameAr : meta.nameEn),
                            const SizedBox(width: 5),
                            Text(
                              '${rewards.unlockedCountForCategory(meta.category)}/20',
                              style: TextStyle(
                                fontSize: 10.5,
                                color: rewards.isCategoryComplete(meta.category)
                                    ? const Color(0xFF4ADE80)
                                    : null,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              // Tab shelves
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    for (final meta in StickerCatalog.categoryMetas)
                      _CategoryShelf(
                        meta: meta,
                        rewards: rewards,
                        isAr: isAr,
                        onTapUnlocked: (st) => _showUnlockedPreview(
                          context,
                          st,
                          rewards.unlockedAtIso(st.id),
                          isAr,
                        ),
                        onTapLocked: () => _showLockedHint(context, isAr),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MiniRewardPill extends StatelessWidget {
  const _MiniRewardPill({
    required this.icon,
    required this.color,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: color),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryShelf extends StatelessWidget {
  const _CategoryShelf({
    required this.meta,
    required this.rewards,
    required this.isAr,
    required this.onTapUnlocked,
    required this.onTapLocked,
  });

  final StickerCategoryMeta meta;
  final StickerRewardsState rewards;
  final bool isAr;
  final ValueChanged<StickerModel> onTapUnlocked;
  final VoidCallback onTapLocked;

  @override
  Widget build(BuildContext context) {
    final items = StickerCatalog.byCategory(meta.category);
    final unlockedCount = rewards.unlockedCountForCategory(meta.category);
    final isComplete = unlockedCount >= items.length && items.isNotEmpty;
    final progress = items.isEmpty ? 0.0 : unlockedCount / items.length;
    final titleBadge = isAr ? meta.completionTitleAr : meta.completionTitleEn;

    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
          sliver: SliverToBoxAdapter(
            child: Container(
              key: Key('album_trophy_banner_${meta.category.name}'),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: isComplete
                    ? kBrandGold.withValues(alpha: 0.14)
                    : kBrandNavySurface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: isComplete
                      ? kBrandGold
                      : kBrandNavyOutline.withValues(alpha: 0.7),
                  width: isComplete ? 1.5 : 1.0,
                ),
                boxShadow: isComplete
                    ? [
                        BoxShadow(
                          color: kBrandGold.withValues(alpha: 0.28),
                          blurRadius: 16,
                          spreadRadius: 1,
                        ),
                      ]
                    : null,
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: isComplete
                              ? kBrandGold.withValues(alpha: 0.24)
                              : meta.accentColor.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: isComplete
                                ? kBrandGold
                                : meta.accentColor.withValues(alpha: 0.4),
                          ),
                        ),
                        child: Icon(
                          isComplete ? LucideIcons.trophy : meta.icon,
                          color: isComplete ? kBrandGold : meta.accentColor,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isComplete
                                  ? (isAr
                                      ? '🎉 تم فتح لقب: $titleBadge'
                                      : '🎉 Unlocked Title: $titleBadge')
                                  : (isAr
                                      ? 'لقب إكمال القسم: $titleBadge'
                                      : 'Completion Title: $titleBadge'),
                              style: TextStyle(
                                color: isComplete ? kBrandGold : Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isAr
                                  ? 'المفتوح: $unlockedCount من ${items.length}'
                                  : 'Unlocked: $unlockedCount of ${items.length}',
                              style: TextStyle(
                                color: Colors.white.withValues(alpha: 0.68),
                                fontSize: 11.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (isComplete)
                        const Icon(
                          LucideIcons.badgeCheck,
                          color: kBrandGold,
                          size: 22,
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 6,
                      backgroundColor: Colors.white.withValues(alpha: 0.09),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        isComplete ? kBrandGold : meta.accentColor,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 0, 12, 24),
          sliver: SliverGrid(
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 120,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 0.86,
            ),
            delegate: SliverChildBuilderDelegate(
              (context, index) {
                final st = items[index];
                final unlocked = rewards.isUnlocked(st.id);
                return InkWell(
                  key: Key('album_sticker_${st.id}'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: unlocked ? () => onTapUnlocked(st) : onTapLocked,
                  child: Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: unlocked
                          ? kBrandNavyElevated
                          : kBrandNavy.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: unlocked
                            ? meta.accentColor.withValues(alpha: 0.55)
                            : kBrandNavyOutline.withValues(alpha: 0.45),
                        width: unlocked ? 1.3 : 0.9,
                      ),
                    ),
                    child: Column(
                      children: [
                        Expanded(
                          child: unlocked
                              ? StickerPicture(
                                  sticker: st,
                                  fit: BoxFit.contain,
                                )
                              : Stack(
                                  alignment: Alignment.center,
                                  children: [
                                    Opacity(
                                      opacity: 0.42,
                                      child: ColorFiltered(
                                        colorFilter: const ColorFilter.mode(
                                          Color(0xFF0A0F1A),
                                          BlendMode.srcIn,
                                        ),
                                        child: StickerPicture(
                                          sticker: st,
                                          fit: BoxFit.contain,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      width: 26,
                                      height: 26,
                                      decoration: BoxDecoration(
                                        color: kBrandNavy.withValues(alpha: 0.82),
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: Colors.white24,
                                        ),
                                      ),
                                      child: const Icon(
                                        LucideIcons.lock,
                                        size: 13,
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ],
                                ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          unlocked
                              ? (isAr ? st.nameAr : st.nameEn)
                              : (isAr ? 'مغلق' : 'Locked'),
                          style: TextStyle(
                            color: unlocked ? Colors.white : Colors.white38,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                );
              },
              childCount: items.length,
            ),
          ),
        ),
      ],
    );
  }
}
