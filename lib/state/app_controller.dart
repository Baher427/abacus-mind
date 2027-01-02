import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../core/engine/player_stats.dart';
import '../core/engine/soroban_board.dart';
import '../core/engine/soroban_problem_generator.dart';
import '../core/engine/soroban_rule_engine.dart';
import '../core/persistence/app_storage.dart';
import '../core/rewards/sticker_rewards_state.dart';
import '../core/services/feedback_service.dart';
import '../core/theme/soroban_theme.dart';
import '../core/theme/stickers_catalog.dart';

/// Root application controller holding persisted settings, progress,
/// and challenge records.
class AppController extends ChangeNotifier {
  AppController(this._storage) {
    _settings = _storage.loadSettings();
    _completedTutorialSteps = _storage.loadCompletedTutorialSteps();
    _challengeRecords = _storage.loadChallengeRecords();
    _flashConfig = _storage.loadFlashConfig();
    _relaxConfig = _storage.loadRelaxConfig();
    _challengeRuleConfig = _storage.loadChallengeRuleConfig();
    _relaxMultDivConfig = _storage.loadRelaxMultDivConfig();
    _challengeMultDivConfig = _storage.loadChallengeMultDivConfig();
    _customThemes = _storage.loadCustomThemes();
    _lessonMidProgress = _storage.loadLessonMidProgress();
    _rewards = _storage.loadStickerRewards();
    if (!_rewards.starterGranted || _rewards.unlockedStickers.isEmpty) {
      _rewards = StickerRewardsState.withStarterPack();
      _storage.saveStickerRewards(_rewards);
    }
    _stats = _storage.loadStats().copyWith(
          completedTutorialSteps: _completedTutorialSteps.length,
        );
    feedback = FeedbackService(
      soundEnabled: _settings.soundEnabled,
      hapticsEnabled: _settings.hapticsEnabled,
      beadVolume: _settings.beadVolume,
      flashVolume: _settings.flashVolume,
      hapticIntensity: _settings.hapticIntensity,
    );
    feedback.initCapabilities().then((_) => notifyListeners());
  }

  final AppStorage _storage;
  final math.Random _rewardRng = math.Random();
  late final FeedbackService feedback;

  late AppSettings _settings;
  late Set<String> _completedTutorialSteps;
  late Map<String, ChallengeRecord> _challengeRecords;
  late FlashSessionConfig _flashConfig;
  late SorobanRuleConfig _relaxConfig;
  late SorobanRuleConfig _challengeRuleConfig;
  late MultDivConfig _relaxMultDivConfig;
  late MultDivConfig _challengeMultDivConfig;
  late List<SorobanThemeData> _customThemes;
  late Map<String, int> _lessonMidProgress;
  late StickerRewardsState _rewards;
  late PlayerStats _stats;

  AppSettings get settings => _settings;
  StickerRewardsState get rewards => _rewards;

  bool isStickerUnlocked(String stickerId) {
    final resolved = StickerCatalog.findById(stickerId);
    if (resolved == null) return false;
    return _rewards.isUnlocked(resolved.id);
  }
  List<SorobanThemeData> get customThemes => List.unmodifiable(_customThemes);
  SorobanThemeData get activeTheme =>
      findSorobanTheme(_settings.themeId, customThemes: _customThemes);
  FlashSessionConfig get flashConfig => _flashConfig;
  SorobanRuleConfig get relaxConfig => _relaxConfig;
  SorobanRuleConfig get challengeRuleConfig => _challengeRuleConfig;
  MultDivConfig get relaxMultDivConfig => _relaxMultDivConfig;
  MultDivConfig get challengeMultDivConfig => _challengeMultDivConfig;
  Map<String, int> get lessonMidProgress => Map.unmodifiable(_lessonMidProgress);

  int lessonSavedProgress(String lessonId) => _lessonMidProgress[lessonId] ?? 0;

  Future<void> saveLessonMidProgress(String lessonId, int solvedCount) async {
    if (solvedCount <= 0) {
      _lessonMidProgress.remove(lessonId);
    } else {
      _lessonMidProgress[lessonId] = solvedCount;
    }
    await _storage.saveLessonMidProgress(_lessonMidProgress);
    notifyListeners();
  }

  Future<void> setLessonQuestionCount(int count) =>
      updateSettings(_settings.copyWith(lessonQuestionCount: count));

  Future<void> setSticker(String? stickerId) => updateSettings(
        stickerId == null
            ? _settings.copyWith(clearSticker: true)
            : _settings.copyWith(activeStickerId: stickerId),
      );

  Future<void> setStickerPlacement(StickerPlacement placement) =>
      updateSettings(_settings.copyWith(stickerPlacement: placement));

  Future<void> setStickerOpacity(double opacity) =>
      updateSettings(_settings.copyWith(stickerOpacity: opacity));

  Future<void> setPlacedStickers(List<PlacedSticker> items) =>
      updateSettings(_settings.copyWith(placedStickers: List.of(items)));

  Future<void> addPlacedSticker(PlacedSticker item) => setPlacedStickers([
        ..._settings.placedStickers,
        item,
      ]);

  Future<void> updatePlacedSticker(PlacedSticker updated) => setPlacedStickers([
        for (final s in _settings.placedStickers)
          if (s.instanceId == updated.instanceId) updated else s,
      ]);

  Future<void> removePlacedSticker(String instanceId) => setPlacedStickers(
        _settings.placedStickers
            .where((s) => s.instanceId != instanceId)
            .toList(),
      );

  Future<void> clearPlacedStickers() =>
      updateSettings(_settings.copyWith(placedStickers: const [], clearSticker: true));

  Future<void> updateCustomStudioPalette(List<int> palette) =>
      updateSettings(_settings.copyWith(customStudioPalette: List.of(palette)));

  Future<void> saveCustomTheme(SorobanThemeData theme, {bool activate = true}) async {
    final idx = _customThemes.indexWhere((t) => t.id == theme.id);
    if (idx >= 0) {
      _customThemes[idx] = theme;
    } else {
      _customThemes.add(theme);
    }
    await _storage.saveCustomThemes(_customThemes);
    if (activate) {
      await setTheme(theme.id);
    } else {
      notifyListeners();
    }
  }

  Future<void> deleteCustomTheme(String id) async {
    _customThemes.removeWhere((t) => t.id == id);
    await _storage.saveCustomThemes(_customThemes);
    if (_settings.themeId == id) {
      await setTheme('wood_unshu_tsuge');
    } else {
      notifyListeners();
    }
  }
  Set<String> get completedTutorialSteps =>
      Set.unmodifiable(_completedTutorialSteps);
  Map<String, ChallengeRecord> get challengeRecords =>
      Map.unmodifiable(_challengeRecords);
  PlayerStats get stats => _stats;

  Future<void> setOnboardingStep(int step) =>
      updateSettings(_settings.copyWith(onboardingStep: step.clamp(0, 2)));

  Future<void> completeOnboarding() => updateSettings(
        _settings.copyWith(
          hasCompletedOnboarding: true,
          onboardingStep: 0,
        ),
      );

  String challengeKey(SorobanOperation op, Difficulty difficulty) =>
      '${op.name}_${difficulty.name}';

  ChallengeRecord? bestRecordFor(SorobanOperation op, Difficulty difficulty) =>
      _challengeRecords[challengeKey(op, difficulty)];

  Future<void> updateSettings(AppSettings next) async {
    _settings = next;
    feedback.soundEnabled = next.soundEnabled;
    feedback.hapticsEnabled = next.hapticsEnabled;
    feedback.beadVolume = next.beadVolume;
    feedback.flashVolume = next.flashVolume;
    feedback.hapticIntensity = next.hapticIntensity;
    await _storage.saveSettings(next);

    if (!_stats.themesTried.contains(next.themeId)) {
      _stats = _stats.copyWith(
        themesTried: {..._stats.themesTried, next.themeId},
      );
      await _storage.saveStats(_stats);
    }
    notifyListeners();
  }

  Future<void> setUiTextScale(double scale) =>
      updateSettings(_settings.copyWith(uiTextScale: scale));

  Future<void> setAppThemeMode(AppThemeMode mode) =>
      updateSettings(_settings.copyWith(appThemeMode: mode));

  Future<void> setAppAccentColor(int colorValue) =>
      updateSettings(_settings.copyWith(appAccentColorValue: colorValue));

  Future<void> setBeadVolume(double volume) =>
      updateSettings(_settings.copyWith(beadVolume: volume));

  Future<void> setFlashVolume(double volume) =>
      updateSettings(_settings.copyWith(flashVolume: volume));

  Future<void> setHapticIntensity(double intensity) =>
      updateSettings(_settings.copyWith(hapticIntensity: intensity));

  Future<void> updateFlashConfig(FlashSessionConfig config) async {
    _flashConfig = config;
    await _storage.saveFlashConfig(config);
    notifyListeners();
  }

  Future<void> updateRelaxConfig(SorobanRuleConfig config) async {
    _relaxConfig = config;
    await _storage.saveRelaxConfig(config);
    notifyListeners();
  }

  Future<void> updateChallengeRuleConfig(SorobanRuleConfig config) async {
    _challengeRuleConfig = config;
    await _storage.saveChallengeRuleConfig(config);
    notifyListeners();
  }

  Future<void> updateRelaxMultDivConfig(MultDivConfig config) async {
    _relaxMultDivConfig = config;
    await _storage.saveRelaxMultDivConfig(config);
    notifyListeners();
  }

  Future<void> updateChallengeMultDivConfig(MultDivConfig config) async {
    _challengeMultDivConfig = config;
    await _storage.saveChallengeMultDivConfig(config);
    notifyListeners();
  }

  Future<void> recordRuleSolved(SorobanRuleMode ruleMode, {int count = 1}) async {
    if (count <= 0) return;
    _stats = _stats.copyWith(
      ruleDirectSolved: ruleMode == SorobanRuleMode.directOnly
          ? _stats.ruleDirectSolved + count
          : _stats.ruleDirectSolved,
      ruleSmall5Solved: ruleMode == SorobanRuleMode.smallFriends5
          ? _stats.ruleSmall5Solved + count
          : _stats.ruleSmall5Solved,
      ruleBig10Solved: ruleMode == SorobanRuleMode.bigFriends10
          ? _stats.ruleBig10Solved + count
          : _stats.ruleBig10Solved,
    );
    await _storage.saveStats(_stats);
    notifyListeners();
  }

  Future<void> recordFlashSolved({
    required int currentStreak,
    required int speedMs,
    required SorobanRuleMode ruleMode,
    bool sessionCompleted = false,
  }) async {
    _stats = _stats.copyWith(
      totalProblemsSolved: _stats.totalProblemsSolved + 1,
      flashSolved: _stats.flashSolved + 1,
      bestFlashStreak: currentStreak > _stats.bestFlashStreak
          ? currentStreak
          : _stats.bestFlashStreak,
      fastFlashSolved:
          speedMs <= 500 ? _stats.fastFlashSolved + 1 : _stats.fastFlashSolved,
      flashSessionsCompleted: sessionCompleted
          ? _stats.flashSessionsCompleted + 1
          : _stats.flashSessionsCompleted,
      ruleDirectSolved: ruleMode == SorobanRuleMode.directOnly
          ? _stats.ruleDirectSolved + 1
          : _stats.ruleDirectSolved,
      ruleSmall5Solved: ruleMode == SorobanRuleMode.smallFriends5
          ? _stats.ruleSmall5Solved + 1
          : _stats.ruleSmall5Solved,
      ruleBig10Solved: ruleMode == SorobanRuleMode.bigFriends10
          ? _stats.ruleBig10Solved + 1
          : _stats.ruleBig10Solved,
    );
    await _storage.saveStats(_stats);
    notifyListeners();
  }

  Future<void> recordFlashSessionCompleted() async {
    _stats = _stats.copyWith(
      flashSessionsCompleted: _stats.flashSessionsCompleted + 1,
    );
    await _storage.saveStats(_stats);
    notifyListeners();
  }

  Future<void> setTheme(String themeId) {
    final target = findSorobanTheme(themeId, customThemes: _customThemes);
    final prevCategory = activeTheme.materialCategory;
    final nextShape = target.customBeadShape ??
        ((prevCategory != target.materialCategory ||
                target.kidsEarthPalette != null)
            ? target.defaultBeadShape
            : _settings.beadShape);
    return updateSettings(
      _settings.copyWith(themeId: target.id, beadShape: nextShape),
    );
  }

  Future<void> setBeadShape(BeadShape shape) =>
      updateSettings(_settings.copyWith(beadShape: shape));

  Future<void> setLocale(String localeCode) =>
      updateSettings(_settings.copyWith(localeCode: localeCode));

  Future<void> setQuestionSide(QuestionSide side) =>
      updateSettings(_settings.copyWith(questionSide: side));

  Future<void> toggleQuestionSide() => setQuestionSide(
        _settings.questionSide == QuestionSide.right
            ? QuestionSide.left
            : QuestionSide.right,
      );

  Future<void> setRowHighlight(bool enabled) =>
      updateSettings(_settings.copyWith(rowHighlightEnabled: enabled));

  Future<void> setConfirmAnswerWithButton(bool enabled) =>
      updateSettings(_settings.copyWith(confirmAnswerWithButton: enabled));

  Future<void> setWalkthroughSpeed(double speed) =>
      updateSettings(_settings.copyWith(walkthroughSpeed: speed));

  int _rollNextThreshold() =>
      StickerRewardsState.minUnlockThreshold +
      _rewardRng.nextInt(
        StickerRewardsState.maxUnlockThreshold -
            StickerRewardsState.minUnlockThreshold +
            1,
      );

  /// Records a completed tutorial lesson and returns a [RewardUnlockResult]
  /// when this is a newly completed lesson unlocking a sticker (plus any 3-day streak bonus).
  Future<RewardUnlockResult?> completeTutorialStep(
    String stepId, {
    DateTime? now,
  }) async {
    final added = _completedTutorialSteps.add(stepId);
    if (!added) return null;
    _stats = _stats.copyWith(
      completedTutorialSteps: _completedTutorialSteps.length,
    );
    await _storage.saveCompletedTutorialSteps(_completedTutorialSteps);
    await _storage.saveStats(_stats);
    final reward = await _grantStickers(
      source: RewardTriggerSource.lesson,
      baseCount: 1,
      now: now,
    );
    notifyListeners();
    return reward;
  }

  /// Evaluates a finished Challenge round:
  /// - `50+` questions at `>= 75%` accuracy awards a **Big Random Reward (2–4 stickers)**!
  /// - Otherwise accumulates `correctCount` toward the randomized `[15, 20]` threshold.
  Future<RewardUnlockResult?> evaluateChallengeRoundReward({
    required int correctCount,
    required int totalQuestions,
    DateTime? now,
  }) async {
    if (correctCount <= 0) return null;
    final qualifies =
        totalQuestions > 0 && (correctCount / totalQuestions) >= 0.75;
    final isBig =
        qualifies && totalQuestions >= StickerRewardsState.bigRewardMinQuestions;
    final reward = await _recordCorrectProgressAndGrant(
      correctDelta: correctCount,
      source: isBig ? RewardTriggerSource.bigSession : RewardTriggerSource.challenge,
      bonusStickers: isBig ? (2 + _rewardRng.nextInt(3)) : 0,
      isBigReward: isBig,
      now: now,
    );
    notifyListeners();
    return reward;
  }

  /// Evaluates a finished Flash Challenge session:
  /// - `50+` questions at `>= 75%` accuracy awards a **Big Random Reward (2–4 stickers)**!
  /// - Otherwise accumulates `correctCount` toward the randomized `[15, 20]` threshold.
  Future<RewardUnlockResult?> evaluateFlashRoundReward({
    required int correctCount,
    required int totalQuestions,
    DateTime? now,
  }) async {
    if (correctCount <= 0) return null;
    final qualifies =
        totalQuestions > 0 && (correctCount / totalQuestions) >= 0.75;
    final isBig =
        qualifies && totalQuestions >= StickerRewardsState.bigRewardMinQuestions;
    final reward = await _recordCorrectProgressAndGrant(
      correctDelta: correctCount,
      source: isBig ? RewardTriggerSource.bigSession : RewardTriggerSource.flash,
      bonusStickers: isBig ? (2 + _rewardRng.nextInt(3)) : 0,
      isBigReward: isBig,
      now: now,
    );
    notifyListeners();
    return reward;
  }

  /// Records 1 correctly solved problem in Zen Mode toward the randomized
  /// `[15, 20]` correct-answer reward threshold.
  Future<RewardUnlockResult?> recordZenProblemReward({DateTime? now}) async {
    final reward = await _recordCorrectProgressAndGrant(
      correctDelta: 1,
      source: RewardTriggerSource.zen,
      now: now,
    );
    notifyListeners();
    return reward;
  }

  /// Checks elapsed days since last practice:
  /// - `4..6` days away -> returns [InactivityCheckStatus.warningAfter4Days] once per day.
  /// - `7+` days away -> resets earned stickers back to the **10-sticker starter pack**
  ///   and returns [InactivityCheckStatus.resetAfter7Days].
  Future<InactivityCheckStatus> evaluateInactivityStatus({DateTime? now}) async {
    final lastKey = _rewards.effectiveLastPracticeDate;
    final lastDate = StickerRewardsState.parseDateKey(lastKey);
    if (lastDate == null) return InactivityCheckStatus.active;

    final dt = now ?? DateTime.now();
    final todayDate = DateTime(dt.year, dt.month, dt.day);
    final todayKey = StickerRewardsState.dateKey(todayDate);
    final diffDays = todayDate.difference(lastDate).inDays;

    if (diffDays >= StickerRewardsState.resetInactivityDays) {
      final hadEarned = _rewards.hasEarnedStickersBeyondStarter ||
          _rewards.consecutiveDaysStreak > 0;
      if (hadEarned) {
        final iso = dt.toIso8601String();
        _rewards = StickerRewardsState(
          unlockedStickers: {
            for (final st in StickerCatalog.starterStickers) st.id: iso,
          },
          correctProgress: 0,
          zenCorrectProgress: 0,
          nextUnlockThreshold: _rollNextThreshold(),
          practiceDates: const [],
          consecutiveDaysStreak: 0,
          lastPracticeDate: todayKey,
          starterGranted: true,
        );
        await _storage.saveStickerRewards(_rewards);
        notifyListeners();
        return InactivityCheckStatus.resetAfter7Days;
      }
      _rewards = _rewards.copyWith(lastPracticeDate: todayKey);
      await _storage.saveStickerRewards(_rewards);
      return InactivityCheckStatus.active;
    }

    if (diffDays >= StickerRewardsState.warningInactivityDays &&
        _rewards.lastInactivityWarningDate != todayKey) {
      _rewards = _rewards.copyWith(lastInactivityWarningDate: todayKey);
      await _storage.saveStickerRewards(_rewards);
      return InactivityCheckStatus.warningAfter4Days;
    }

    return InactivityCheckStatus.active;
  }

  /// Accumulates [correctDelta] toward the variable `[15, 20]` threshold, rolls
  /// a fresh threshold on every unlock, and grants any [bonusStickers] too.
  Future<RewardUnlockResult?> _recordCorrectProgressAndGrant({
    required int correctDelta,
    required RewardTriggerSource source,
    int bonusStickers = 0,
    bool isBigReward = false,
    DateTime? now,
  }) async {
    var progress = _rewards.correctProgress + correctDelta;
    var threshold = _rewards.nextUnlockThreshold.clamp(
      StickerRewardsState.minUnlockThreshold,
      StickerRewardsState.maxUnlockThreshold,
    );
    var earned = 0;
    while (progress >= threshold) {
      progress -= threshold;
      earned++;
      threshold = _rollNextThreshold();
    }
    _rewards = _rewards.copyWith(
      correctProgress: progress,
      zenCorrectProgress: progress,
      nextUnlockThreshold: threshold,
    );
    return _grantStickers(
      source: source,
      baseCount: earned + bonusStickers,
      isBigReward: isBigReward,
      now: now,
    );
  }

  /// Debug/test helper to inject custom [StickerRewardsState] cleanly.
  @visibleForTesting
  Future<void> setRewardsForTesting(StickerRewardsState next) async {
    _rewards = next;
    await _storage.saveStickerRewards(_rewards);
    notifyListeners();
  }

  Future<RewardUnlockResult?> _grantStickers({
    required RewardTriggerSource source,
    required int baseCount,
    bool isBigReward = false,
    DateTime? now,
  }) async {
    final dt = now ?? DateTime.now();
    final today = StickerRewardsState.dateKey(dt);
    final updatedDates = <String>{..._rewards.practiceDates, today}.toList()
      ..sort();
    final streak = StickerRewardsState.computeStreak(updatedDates, dt);
    final streakBonusTriggered = streak >=
            StickerRewardsState.streakBonusIntervalDays &&
        streak % StickerRewardsState.streakBonusIntervalDays == 0 &&
        _rewards.lastStreakBonusDate != today;

    final totalToUnlock = baseCount + (streakBonusTriggered ? 2 : 0);
    final nextUnlocked = Map<String, String>.from(_rewards.unlockedStickers);
    final newlyUnlocked = <StickerModel>[];
    final previouslyComplete = {
      for (final c in StickerCatalog.categories)
        if (_rewards.isCategoryComplete(c)) c,
    };

    if (totalToUnlock > 0) {
      final pool = StickerCatalog.all
          .where((s) => !nextUnlocked.containsKey(s.id))
          .toList();
      final iso = dt.toIso8601String();
      for (var i = 0; i < totalToUnlock && pool.isNotEmpty; i++) {
        final pickIdx = _rewardRng.nextInt(pool.length);
        final picked = pool.removeAt(pickIdx);
        nextUnlocked[picked.id] = iso;
        newlyUnlocked.add(picked);
      }
    }

    _rewards = _rewards.copyWith(
      unlockedStickers: nextUnlocked,
      practiceDates: updatedDates,
      consecutiveDaysStreak: streak,
      lastPracticeDate: today,
      lastStreakBonusDate:
          streakBonusTriggered ? today : _rewards.lastStreakBonusDate,
    );
    await _storage.saveStickerRewards(_rewards);

    if (newlyUnlocked.isEmpty) return null;

    final newlyCompletedCats = [
      for (final c in StickerCatalog.categories)
        if (!previouslyComplete.contains(c) && _rewards.isCategoryComplete(c)) c,
    ];

    return RewardUnlockResult(
      newlyUnlocked: newlyUnlocked,
      source: (baseCount == 0 && streakBonusTriggered)
          ? RewardTriggerSource.streakBonus
          : source,
      includedStreakBonus: streakBonusTriggered,
      streakDays: streak,
      isBigReward: isBigReward,
      newlyCompletedCategories: newlyCompletedCats,
    );
  }

  Future<void> recordFreeTargetSolved() async {
    _stats = _stats.copyWith(
      totalProblemsSolved: _stats.totalProblemsSolved + 1,
      freeTargetSolved: _stats.freeTargetSolved + 1,
    );
    await _storage.saveStats(_stats);
    notifyListeners();
  }

  Future<void> recordRelaxSolved({
    required SorobanOperation operation,
    required int currentStreak,
  }) async {
    _stats = _stats.copyWith(
      totalProblemsSolved: _stats.totalProblemsSolved + 1,
      relaxSolved: _stats.relaxSolved + 1,
      bestRelaxStreak: currentStreak > _stats.bestRelaxStreak
          ? currentStreak
          : _stats.bestRelaxStreak,
      multiplicationSolved: _isMult(operation)
          ? _stats.multiplicationSolved + 1
          : _stats.multiplicationSolved,
      divisionSolved: operation == SorobanOperation.division
          ? _stats.divisionSolved + 1
          : _stats.divisionSolved,
    );
    await _storage.saveStats(_stats);
    notifyListeners();
  }

  /// Records a completed Challenge session and returns `true` if a new best
  /// time/score record was set for the standard category key.
  Future<bool> recordChallengeCompleted({
    required SorobanOperation? standardOperation,
    required Difficulty difficulty,
    required int correctCount,
    required int totalQuestions,
    required int elapsedSeconds,
    required int multSolved,
    required int divSolved,
  }) async {
    final isPerfect = correctCount == totalQuestions && totalQuestions > 0;
    final fastest = _stats.fastestChallengeSeconds;
    final nextFastest = (isPerfect && (fastest == 0 || elapsedSeconds < fastest))
        ? elapsedSeconds
        : fastest;

    _stats = _stats.copyWith(
      totalProblemsSolved: _stats.totalProblemsSolved + correctCount,
      challengesCompleted: _stats.challengesCompleted + 1,
      easyChallengesWon: difficulty == Difficulty.easy
          ? _stats.easyChallengesWon + 1
          : _stats.easyChallengesWon,
      mediumChallengesWon: difficulty == Difficulty.medium
          ? _stats.mediumChallengesWon + 1
          : _stats.mediumChallengesWon,
      hardChallengesWon: difficulty == Difficulty.hard
          ? _stats.hardChallengesWon + 1
          : _stats.hardChallengesWon,
      perfectChallenges:
          isPerfect ? _stats.perfectChallenges + 1 : _stats.perfectChallenges,
      fastestChallengeSeconds: nextFastest,
      multiplicationSolved: _stats.multiplicationSolved + multSolved,
      divisionSolved: _stats.divisionSolved + divSolved,
    );
    await _storage.saveStats(_stats);

    var isNewBest = false;
    if (standardOperation != null) {
      final key = challengeKey(standardOperation, difficulty);
      final prev = _challengeRecords[key];
      if (prev == null ||
          correctCount > prev.bestCorrect ||
          (correctCount == prev.bestCorrect &&
              elapsedSeconds < prev.bestTimeSeconds)) {
        isNewBest = true;
        _challengeRecords[key] = ChallengeRecord(
          bestTimeSeconds: elapsedSeconds,
          bestCorrect: correctCount,
          totalQuestions: totalQuestions,
          achievedAtIso: DateTime.now().toIso8601String(),
        );
        await _storage.saveChallengeRecords(_challengeRecords);
      }
    }

    notifyListeners();
    return isNewBest;
  }

  Future<void> resetAllProgress() async {
    await _storage.clearProgress();
    _completedTutorialSteps = {};
    _challengeRecords = {};
    _rewards = StickerRewardsState.withStarterPack();
    _stats = PlayerStats(themesTried: {_settings.themeId});
    await _storage.saveStickerRewards(_rewards);
    await _storage.saveStats(_stats);
    notifyListeners();
  }

  bool _isMult(SorobanOperation op) =>
      op == SorobanOperation.multiplication1Digit ||
      op == SorobanOperation.multiplication2Digit;
}
