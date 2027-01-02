import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/rewards/sticker_rewards_state.dart';
import '../../core/theme/brand_palette.dart';
import '../../core/theme/stickers_catalog.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/sticker_picture.dart';
import 'rewards_album_screen.dart';

/// Fast, joyful, non-intrusive celebration dialog revealing newly unlocked
/// sticker(s) when earned via Lessons, Challenge, Flash, Zen, or a 3-day Streak.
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
      final isStreak = result.includedStreakBonus;
      final headline = isStreak
          ? (isAr
              ? 'مكافأة ${result.streakDays} أيام متتالية!'
              : '${result.streakDays}-Day Streak Bonus!')
          : (isAr ? 'مفاجأة! ملصق جديد!' : 'Surprise! New Sticker!');
      final subtitle = isStreak
          ? (isAr
              ? 'حصلت على ${result.newlyUnlocked.length} ملصقات جديدة دفعة واحدة!'
              : 'You unlocked ${result.newlyUnlocked.length} new stickers!')
          : (isAr
              ? 'أصبح الملصق متاحاً الآن لتزيين المعداد'
              : 'Now ready to place on your Abacus');

      return Dialog(
        key: const Key('sticker_gift_dialog'),
        backgroundColor: kBrandNavySurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
          side: BorderSide(
            color: kBrandGold.withValues(alpha: 0.72),
            width: 1.6,
          ),
        ),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.86, end: 1.0),
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutBack,
          builder: (context, scale, child) => Transform.scale(
            scale: scale,
            child: child,
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 380),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: kBrandGold.withValues(alpha: 0.18),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: kBrandGold.withValues(alpha: 0.65),
                      ),
                    ),
                    child: Icon(
                      isStreak ? LucideIcons.flame : LucideIcons.gift,
                      color: kBrandGold,
                      size: 24,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    headline,
                    style: const TextStyle(
                      color: kBrandGold,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.78),
                      fontSize: 12.5,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final st in result.newlyUnlocked)
                        Container(
                          width: result.newlyUnlocked.length == 1 ? 148 : 108,
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: kBrandNavyElevated,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: kBrandTeal.withValues(alpha: 0.55),
                            ),
                          ),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                height:
                                    result.newlyUnlocked.length == 1 ? 96 : 68,
                                child: StickerPicture(
                                  sticker: st,
                                  cacheSize: 220,
                                  fit: BoxFit.contain,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                isAr ? st.nameAr : st.nameEn,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 11.5,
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
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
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
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 12),
                  Directionality(
                    textDirection: TextDirection.ltr,
                    child: Text(
                      '$unlockedTotal / ${StickerCatalog.totalCount}',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: const BorderSide(color: kBrandNavyOutline),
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
                          ),
                          onPressed: () => Navigator.of(ctx).pop(),
                          child: Text(
                            isAr ? 'رائع!' : 'Awesome!',
                            style: const TextStyle(fontWeight: FontWeight.w900),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    },
  );
}
