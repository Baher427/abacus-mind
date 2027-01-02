import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/rewards/sticker_rewards_state.dart';
import '../../core/theme/brand_palette.dart';
import '../../core/theme/stickers_catalog.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/sticker_picture.dart';
import 'rewards_album_screen.dart';

/// Responsive celebration dialog revealing 1 or 2–4 newly unlocked stickers.
///
/// Always keeps action buttons (`افتح الألبوم` / `رائع!`) strictly inside the
/// rounded gold-bordered dialog frame on both tall Portrait phones and short
/// Landscape screens (`844×390`, `640×360`).
Future<void> showStickerGiftDialog(
  BuildContext context,
  RewardUnlockResult result,
) async {
  if (!result.hasRewards) return;
  final controller = AppScope.of(context);
  final isAr = Localizations.localeOf(context).languageCode == 'ar';
  final unlockedTotal = controller.rewards.unlockedCount;

  await showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) {
      final mq = MediaQuery.of(ctx);
      final isShort = mq.size.height < 480 || mq.size.width > mq.size.height;
      final isBig = result.isBigReward;
      final isStreak = result.includedStreakBonus;
      final count = result.newlyUnlocked.length;

      final headline = isBig
          ? (isAr
              ? 'مكافأة كبرى! $count ملصقات جديدة!'
              : 'Big Reward! $count New Stickers!')
          : isStreak
              ? (isAr
                  ? 'مكافأة ${result.streakDays} أيام متتالية!'
                  : '${result.streakDays}-Day Streak Bonus!')
              : (count > 1
                  ? (isAr
                      ? 'رائع! حصلت على $count ملصقات!'
                      : 'Awesome! $count New Stickers!')
                  : (isAr ? 'مفاجأة! ملصق جديد!' : 'Surprise! New Sticker!'));
      final subtitle = (isBig || isStreak || count > 1)
          ? (isAr
              ? 'كلما حللت أكثر، كسبت ملصقات أكثر لتزيين المعداد!'
              : 'The more you solve, the more stickers you unlock!')
          : (isAr
              ? 'أصبح الملصق متاحاً الآن لتزيين المعداد'
              : 'Now ready to place on your Abacus');

      final tileW = isShort
          ? (count == 1 ? 112.0 : 94.0)
          : (count == 1 ? 144.0 : 108.0);
      final imgH = isShort
          ? (count == 1 ? 58.0 : 48.0)
          : (count == 1 ? 92.0 : 66.0);

      return Dialog(
        key: const Key('sticker_gift_dialog'),
        backgroundColor: kBrandNavySurface,
        clipBehavior: Clip.antiAlias,
        insetPadding: EdgeInsets.symmetric(
          horizontal: isShort ? 20 : 24,
          vertical: isShort ? 10 : 24,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: kBrandGold.withValues(alpha: 0.72),
            width: 1.6,
          ),
        ),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.88, end: 1.0),
          duration: const Duration(milliseconds: 340),
          curve: Curves.easeOutBack,
          builder: (context, scale, child) => Transform.scale(
            scale: scale,
            child: child,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: isShort ? 520 : 380,
              maxHeight: mq.size.height * 0.88,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.fromLTRB(
                      isShort ? 16 : 18,
                      isShort ? 12 : 18,
                      isShort ? 16 : 18,
                      isShort ? 8 : 10,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: isShort ? 38 : 48,
                          height: isShort ? 38 : 48,
                          decoration: BoxDecoration(
                            color: kBrandGold.withValues(alpha: 0.18),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: kBrandGold.withValues(alpha: 0.65),
                            ),
                          ),
                          child: Icon(
                            isBig
                                ? LucideIcons.sparkles
                                : (isStreak
                                    ? LucideIcons.flame
                                    : LucideIcons.gift),
                            color: kBrandGold,
                            size: isShort ? 20 : 24,
                          ),
                        ),
                        SizedBox(height: isShort ? 6 : 10),
                        Text(
                          headline,
                          style: TextStyle(
                            color: kBrandGold,
                            fontSize: isShort ? 16 : 18,
                            fontWeight: FontWeight.w900,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.80),
                            fontSize: isShort ? 11.5 : 12.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: isShort ? 8 : 12),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: isShort ? 8 : 10,
                          runSpacing: isShort ? 8 : 10,
                          children: [
                            for (final st in result.newlyUnlocked)
                              Container(
                                width: tileW,
                                padding: EdgeInsets.all(isShort ? 7 : 10),
                                decoration: BoxDecoration(
                                  color: kBrandNavyElevated,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: kBrandTeal.withValues(alpha: 0.55),
                                  ),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SizedBox(
                                      height: imgH,
                                      child: StickerPicture(
                                        sticker: st,
                                        cacheSize: 220,
                                        fit: BoxFit.contain,
                                      ),
                                    ),
                                    SizedBox(height: isShort ? 4 : 6),
                                    Text(
                                      isAr ? st.nameAr : st.nameEn,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: isShort ? 10.5 : 11.5,
                                        fontWeight: FontWeight.w800,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                        if (result.newlyCompletedCategories.isNotEmpty) ...[
                          SizedBox(height: isShort ? 6 : 10),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: kBrandGold.withValues(alpha: 0.16),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: kBrandGold),
                            ),
                            child: Text(
                              isAr
                                  ? '🏆 اكتمل قسم: ${StickerCatalog.metaFor(result.newlyCompletedCategories.first).completionTitleAr}'
                                  : '🏆 Completed: ${StickerCatalog.metaFor(result.newlyCompletedCategories.first).completionTitleEn}',
                              style: const TextStyle(
                                color: kBrandGold,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                        SizedBox(height: isShort ? 6 : 10),
                        Directionality(
                          textDirection: TextDirection.ltr,
                          child: Text(
                            '$unlockedTotal / ${StickerCatalog.totalCount}',
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.68),
                              fontSize: isShort ? 11.5 : 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Pinned button bar strictly inside the rounded dialog frame
                Container(
                  padding: EdgeInsets.fromLTRB(
                    isShort ? 14 : 18,
                    isShort ? 6 : 8,
                    isShort ? 14 : 18,
                    isShort ? 10 : 14,
                  ),
                  decoration: BoxDecoration(
                    color: kBrandNavy.withValues(alpha: 0.45),
                    border: Border(
                      top: BorderSide(
                        color: kBrandNavyOutline.withValues(alpha: 0.55),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: kBrandNavyOutline),
                            minimumSize: Size(0, isShort ? 38 : 44),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: () {
                            Navigator.of(ctx).pop();
                            Navigator.of(context).push(
                              MaterialPageRoute(
                                builder: (_) => const RewardsAlbumScreen(),
                              ),
                            );
                          },
                          child: Text(
                            isAr ? 'افتح الألبوم' : 'Open Album',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          key: const Key('gift_dialog_dismiss'),
                          style: FilledButton.styleFrom(
                            backgroundColor: kBrandGold,
                            foregroundColor: kBrandNavy,
                            minimumSize: Size(0, isShort ? 38 : 44),
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                          ),
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: Text(
                            isAr ? 'رائع!' : 'Awesome!',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );
}
