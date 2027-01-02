import '../theme/stickers_catalog.dart';

/// Source event that triggered a sticker reward unlock.
enum RewardTriggerSource {
  starter,
  lesson,
  challenge,
  flash,
  zen,
  streakBonus,
}

/// Persisted collection state for the 200-sticker Rewards Album.
class StickerRewardsState {
  const StickerRewardsState({
    this.unlockedStickers = const {},
    this.zenCorrectProgress = 0,
    this.practiceDates = const [],
    this.consecutiveDaysStreak = 0,
    this.lastStreakBonusDate,
    this.starterGranted = false,
  });

  /// Map of `stickerId -> ISO-8601 unlock timestamp`.
  final Map<String, String> unlockedStickers;

  /// Correct problems solved in Zen Mode toward the next gift (`0..4`).
  final int zenCorrectProgress;

  /// Unique sorted `YYYY-MM-DD` practice dates used to compute daily streaks.
  final List<String> practiceDates;

  /// Current consecutive days streak ending today (or yesterday if not practiced today).
  final int consecutiveDaysStreak;

  /// `YYYY-MM-DD` date on which the last 3-day streak bonus was awarded.
  final String? lastStreakBonusDate;

  /// Whether the 10-sticker starter pack (1 per category) has been granted.
  final bool starterGranted;

  static const int zenGiftInterval = 5;
  static const int streakBonusIntervalDays = 3;

  int get unlockedCount =>
      StickerCatalog.all.where((s) => unlockedStickers.containsKey(s.id)).length;

  int get zenRemainingForGift =>
      (zenGiftInterval - (zenCorrectProgress % zenGiftInterval))
          .clamp(1, zenGiftInterval);

  bool isUnlocked(String stickerId) => unlockedStickers.containsKey(stickerId);

  String? unlockedAtIso(String stickerId) => unlockedStickers[stickerId];

  int unlockedCountForCategory(StickerCategory category) {
    final items = StickerCatalog.byCategory(category);
    var count = 0;
    for (final s in items) {
      if (unlockedStickers.containsKey(s.id)) count++;
    }
    return count;
  }

  bool isCategoryComplete(StickerCategory category) {
    final items = StickerCatalog.byCategory(category);
    if (items.isEmpty) return false;
    return unlockedCountForCategory(category) >= items.length;
  }

  List<StickerModel> get lockedStickers =>
      StickerCatalog.all.where((s) => !unlockedStickers.containsKey(s.id)).toList();

  StickerRewardsState copyWith({
    Map<String, String>? unlockedStickers,
    int? zenCorrectProgress,
    List<String>? practiceDates,
    int? consecutiveDaysStreak,
    String? lastStreakBonusDate,
    bool clearLastStreakBonusDate = false,
    bool? starterGranted,
  }) =>
      StickerRewardsState(
        unlockedStickers: unlockedStickers ?? this.unlockedStickers,
        zenCorrectProgress: (zenCorrectProgress ?? this.zenCorrectProgress)
            .clamp(0, zenGiftInterval - 1),
        practiceDates: practiceDates ?? this.practiceDates,
        consecutiveDaysStreak:
            (consecutiveDaysStreak ?? this.consecutiveDaysStreak).clamp(0, 9999),
        lastStreakBonusDate: clearLastStreakBonusDate
            ? null
            : (lastStreakBonusDate ?? this.lastStreakBonusDate),
        starterGranted: starterGranted ?? this.starterGranted,
      );

  /// Creates a fresh starter pack unlocking 1 sticker per category (10 total).
  factory StickerRewardsState.withStarterPack({DateTime? now}) {
    final iso = (now ?? DateTime.now()).toIso8601String();
    return StickerRewardsState(
      unlockedStickers: {
        for (final st in StickerCatalog.starterStickers) st.id: iso,
      },
      starterGranted: true,
    );
  }

  /// Formats a [DateTime] into a local calendar key `YYYY-MM-DD`.
  static String dateKey(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Computes consecutive days ending at [today] (inclusive) from sorted unique keys.
  static int computeStreak(List<String> sortedUniqueDates, DateTime today) {
    if (sortedUniqueDates.isEmpty) return 0;
    final set = sortedUniqueDates.toSet();
    var cursor = DateTime(today.year, today.month, today.day);
    if (!set.contains(dateKey(cursor))) {
      cursor = cursor.subtract(const Duration(days: 1));
      if (!set.contains(dateKey(cursor))) return 0;
    }
    var streak = 0;
    while (set.contains(dateKey(cursor))) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return streak;
  }

  Map<String, dynamic> toJson() => {
        'unlockedStickers': unlockedStickers,
        'zenCorrectProgress': zenCorrectProgress,
        'practiceDates': practiceDates,
        'consecutiveDaysStreak': consecutiveDaysStreak,
        'lastStreakBonusDate': lastStreakBonusDate,
        'starterGranted': starterGranted,
      };

  factory StickerRewardsState.fromJson(Map<String, dynamic> json) {
    final rawMap = json['unlockedStickers'];
    final unlocked = <String, String>{};
    if (rawMap is Map) {
      rawMap.forEach((k, v) {
        final key = k.toString();
        if (StickerCatalog.findById(key) != null && key.startsWith('c')) {
          unlocked[key] = v?.toString() ?? '';
        }
      });
    }
    final rawDates = json['practiceDates'];
    final dates = rawDates is List
        ? (rawDates.whereType<String>().toSet().toList()..sort())
        : <String>[];
    return StickerRewardsState(
      unlockedStickers: unlocked,
      zenCorrectProgress:
          ((json['zenCorrectProgress'] as num?)?.toInt() ?? 0)
              .clamp(0, zenGiftInterval - 1),
      practiceDates: dates,
      consecutiveDaysStreak:
          ((json['consecutiveDaysStreak'] as num?)?.toInt() ?? 0)
              .clamp(0, 9999),
      lastStreakBonusDate: json['lastStreakBonusDate'] as String?,
      starterGranted: (json['starterGranted'] as bool?) ?? false,
    );
  }
}

/// Result returned when one or more new stickers are unlocked.
class RewardUnlockResult {
  const RewardUnlockResult({
    required this.newlyUnlocked,
    required this.source,
    required this.includedStreakBonus,
    required this.streakDays,
    this.newlyCompletedCategories = const [],
  });

  final List<StickerModel> newlyUnlocked;
  final RewardTriggerSource source;
  final bool includedStreakBonus;
  final int streakDays;
  final List<StickerCategory> newlyCompletedCategories;

  bool get hasRewards => newlyUnlocked.isNotEmpty;
}
