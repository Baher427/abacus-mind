import '../theme/stickers_catalog.dart';

/// Source event that triggered a sticker reward unlock.
enum RewardTriggerSource {
  starter,
  lesson,
  challenge,
  flash,
  zen,
  streakBonus,
  bigSession,
}

/// Result of checking how many days passed since the learner's last session.
enum InactivityCheckStatus {
  active,
  warningAfter4Days,
  resetAfter7Days,
}

/// Persisted collection state for the 200-sticker Rewards Album.
class StickerRewardsState {
  const StickerRewardsState({
    this.unlockedStickers = const {},
    this.zenCorrectProgress = 0,
    this.correctProgress = 0,
    this.nextUnlockThreshold = defaultUnlockThreshold,
    this.practiceDates = const [],
    this.consecutiveDaysStreak = 0,
    this.lastStreakBonusDate,
    this.lastPracticeDate,
    this.lastInactivityWarningDate,
    this.starterGranted = false,
  });

  /// Map of `stickerId -> ISO-8601 unlock timestamp`.
  final Map<String, String> unlockedStickers;

  /// Legacy Zen progress counter kept synced for UI pills.
  final int zenCorrectProgress;

  /// Shared running count of correct answers toward the next random unlock.
  final int correctProgress;

  /// Current randomized unlock threshold strictly inside `[15, 20]`.
  final int nextUnlockThreshold;

  /// Unique sorted `YYYY-MM-DD` practice dates used to compute daily streaks.
  final List<String> practiceDates;

  /// Current consecutive days streak ending today (or yesterday if not practiced today).
  final int consecutiveDaysStreak;

  /// `YYYY-MM-DD` date on which the last 3-day streak bonus was awarded.
  final String? lastStreakBonusDate;

  /// `YYYY-MM-DD` date of the most recent recorded practice activity.
  final String? lastPracticeDate;

  /// `YYYY-MM-DD` date on which the 4-day inactivity warning was last shown.
  final String? lastInactivityWarningDate;

  /// Whether the 10-sticker starter pack (1 per category) has been granted.
  final bool starterGranted;

  static const int minUnlockThreshold = 15;
  static const int maxUnlockThreshold = 20;
  static const int defaultUnlockThreshold = 17;
  static const int bigRewardMinQuestions = 50;
  static const int warningInactivityDays = 4;
  static const int resetInactivityDays = 7;

  static const int zenGiftInterval = 5;
  static const int streakBonusIntervalDays = 3;

  int get unlockedCount =>
      StickerCatalog.all.where((s) => unlockedStickers.containsKey(s.id)).length;

  int get remainingForNextSticker =>
      (nextUnlockThreshold - correctProgress).clamp(1, maxUnlockThreshold);

  int get zenRemainingForGift =>
      (nextUnlockThreshold - correctProgress).clamp(1, maxUnlockThreshold);

  /// Most recent practice calendar date (falls back to `practiceDates.last`).
  String? get effectiveLastPracticeDate {
    if (lastPracticeDate != null && lastPracticeDate!.isNotEmpty) {
      return lastPracticeDate;
    }
    if (practiceDates.isNotEmpty) return practiceDates.last;
    return null;
  }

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

  /// Returns `true` if the user owns any stickers beyond the 10-sticker starter pack.
  bool get hasEarnedStickersBeyondStarter {
    final starterIds = {for (final s in StickerCatalog.starterStickers) s.id};
    return unlockedStickers.keys.any((id) => !starterIds.contains(id));
  }

  StickerRewardsState copyWith({
    Map<String, String>? unlockedStickers,
    int? zenCorrectProgress,
    int? correctProgress,
    int? nextUnlockThreshold,
    List<String>? practiceDates,
    int? consecutiveDaysStreak,
    String? lastStreakBonusDate,
    bool clearLastStreakBonusDate = false,
    String? lastPracticeDate,
    bool clearLastPracticeDate = false,
    String? lastInactivityWarningDate,
    bool clearLastInactivityWarningDate = false,
    bool? starterGranted,
  }) =>
      StickerRewardsState(
        unlockedStickers: unlockedStickers ?? this.unlockedStickers,
        zenCorrectProgress:
            (zenCorrectProgress ?? this.zenCorrectProgress).clamp(0, 100),
        correctProgress:
            (correctProgress ?? this.correctProgress).clamp(0, 10000),
        nextUnlockThreshold: (nextUnlockThreshold ?? this.nextUnlockThreshold)
            .clamp(minUnlockThreshold, maxUnlockThreshold),
        practiceDates: practiceDates ?? this.practiceDates,
        consecutiveDaysStreak:
            (consecutiveDaysStreak ?? this.consecutiveDaysStreak).clamp(0, 9999),
        lastStreakBonusDate: clearLastStreakBonusDate
            ? null
            : (lastStreakBonusDate ?? this.lastStreakBonusDate),
        lastPracticeDate: clearLastPracticeDate
            ? null
            : (lastPracticeDate ?? this.lastPracticeDate),
        lastInactivityWarningDate: clearLastInactivityWarningDate
            ? null
            : (lastInactivityWarningDate ?? this.lastInactivityWarningDate),
        starterGranted: starterGranted ?? this.starterGranted,
      );

  /// Creates a fresh starter pack unlocking 1 sticker per category (10 total).
  factory StickerRewardsState.withStarterPack({DateTime? now}) {
    final dt = now ?? DateTime.now();
    final iso = dt.toIso8601String();
    return StickerRewardsState(
      unlockedStickers: {
        for (final st in StickerCatalog.starterStickers) st.id: iso,
      },
      correctProgress: 0,
      nextUnlockThreshold: defaultUnlockThreshold,
      lastPracticeDate: dateKey(dt),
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

  /// Parses a `YYYY-MM-DD` key into a local midnight [DateTime].
  static DateTime? parseDateKey(String? key) {
    if (key == null || key.length < 10) return null;
    final parts = key.substring(0, 10).split('-');
    if (parts.length != 3) return null;
    final y = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final d = int.tryParse(parts[2]);
    if (y == null || m == null || d == null) return null;
    return DateTime(y, m, d);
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
        'correctProgress': correctProgress,
        'nextUnlockThreshold': nextUnlockThreshold,
        'practiceDates': practiceDates,
        'consecutiveDaysStreak': consecutiveDaysStreak,
        'lastStreakBonusDate': lastStreakBonusDate,
        'lastPracticeDate': lastPracticeDate,
        'lastInactivityWarningDate': lastInactivityWarningDate,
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
    final legacyZen = ((json['zenCorrectProgress'] as num?)?.toInt() ?? 0)
        .clamp(0, 100);
    return StickerRewardsState(
      unlockedStickers: unlocked,
      zenCorrectProgress: legacyZen,
      correctProgress:
          ((json['correctProgress'] as num?)?.toInt() ?? legacyZen)
              .clamp(0, 10000),
      nextUnlockThreshold:
          ((json['nextUnlockThreshold'] as num?)?.toInt() ??
                  defaultUnlockThreshold)
              .clamp(minUnlockThreshold, maxUnlockThreshold),
      practiceDates: dates,
      consecutiveDaysStreak:
          ((json['consecutiveDaysStreak'] as num?)?.toInt() ?? 0)
              .clamp(0, 9999),
      lastStreakBonusDate: json['lastStreakBonusDate'] as String?,
      lastPracticeDate: json['lastPracticeDate'] as String? ??
          (dates.isNotEmpty ? dates.last : null),
      lastInactivityWarningDate: json['lastInactivityWarningDate'] as String?,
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
    this.isBigReward = false,
    this.newlyCompletedCategories = const [],
  });

  final List<StickerModel> newlyUnlocked;
  final RewardTriggerSource source;
  final bool includedStreakBonus;
  final int streakDays;
  final bool isBigReward;
  final List<StickerCategory> newlyCompletedCategories;

  bool get hasRewards => newlyUnlocked.isNotEmpty;
}
