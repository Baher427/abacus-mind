import 'package:flutter/foundation.dart';

import '../core/engine/achievements_catalog.dart';
import '../core/engine/soroban_board.dart';
import '../core/engine/soroban_problem_generator.dart';
import '../core/engine/soroban_rule_engine.dart';
import '../core/persistence/app_storage.dart';
import '../core/services/feedback_service.dart';
import '../core/theme/soroban_theme.dart';
import '../core/theme/stickers_catalog.dart';

/// Root application controller holding persisted settings, progress,
/// challenge records, achievements, and live unlock notifications.
class AppController extends ChangeNotifier {
  AppController(this._storage) {
    _settings = _storage.loadSettings();
    _completedTutorialSteps = _storage.loadCompletedTutorialSteps();
    _challengeRecords = _storage.loadChallengeRecords();
    _unlockedAchievements = _storage.loadUnlockedAchievements();
    _flashConfig = _storage.loadFlashConfig();
    _relaxConfig = _storage.loadRelaxConfig();
    _challengeRuleConfig = _storage.loadChallengeRuleConfig();
    _customThemes = _storage.loadCustomThemes();
    _lessonMidProgress = _storage.loadLessonMidProgress();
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
  late final FeedbackService feedback;

  late AppSettings _settings;
  late Set<String> _completedTutorialSteps;
  late Map<String, ChallengeRecord> _challengeRecords;
  late Map<String, String> _unlockedAchievements;
  late FlashSessionConfig _flashConfig;
  late SorobanRuleConfig _relaxConfig;
  late SorobanRuleConfig _challengeRuleConfig;
  late List<SorobanThemeData> _customThemes;
  late Map<String, int> _lessonMidProgress;
  late PlayerStats _stats;

  final List<AchievementDefinition> _pendingBanners = [];

  AppSettings get settings => _settings;
  List<SorobanThemeData> get customThemes => List.unmodifiable(_customThemes);
  SorobanThemeData get activeTheme =>
      findSorobanTheme(_settings.themeId, customThemes: _customThemes);
  FlashSessionConfig get flashConfig => _flashConfig;
  SorobanRuleConfig get relaxConfig => _relaxConfig;
  SorobanRuleConfig get challengeRuleConfig => _challengeRuleConfig;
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
  Map<String, String> get unlockedAchievements =>
      Map.unmodifiable(_unlockedAchievements);
  PlayerStats get stats => _stats;

  AchievementDefinition? popAchievementBanner() {
    if (_pendingBanners.isEmpty) return null;
    return _pendingBanners.removeAt(0);
  }

  bool get hasPendingBanner => _pendingBanners.isNotEmpty;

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
      await _evaluateAchievements();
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
    await _evaluateAchievements();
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
    await _evaluateAchievements();
    notifyListeners();
  }

  Future<void> recordFlashSessionCompleted() async {
    _stats = _stats.copyWith(
      flashSessionsCompleted: _stats.flashSessionsCompleted + 1,
    );
    await _storage.saveStats(_stats);
    await _evaluateAchievements();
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

  Future<void> completeTutorialStep(String stepId) async {
    final added = _completedTutorialSteps.add(stepId);
    if (!added) return;
    _stats = _stats.copyWith(
      completedTutorialSteps: _completedTutorialSteps.length,
    );
    await _storage.saveCompletedTutorialSteps(_completedTutorialSteps);
    await _storage.saveStats(_stats);
    await _evaluateAchievements();
    notifyListeners();
  }

  Future<void> recordFreeTargetSolved() async {
    _stats = _stats.copyWith(
      totalProblemsSolved: _stats.totalProblemsSolved + 1,
      freeTargetSolved: _stats.freeTargetSolved + 1,
    );
    await _storage.saveStats(_stats);
    await _evaluateAchievements();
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
    await _evaluateAchievements();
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

    await _evaluateAchievements();
    notifyListeners();
    return isNewBest;
  }

  Future<void> resetAllProgress() async {
    await _storage.clearProgress();
    _completedTutorialSteps = {};
    _challengeRecords = {};
    _unlockedAchievements = {};
    _pendingBanners.clear();
    _stats = PlayerStats(themesTried: {_settings.themeId});
    await _storage.saveStats(_stats);
    notifyListeners();
  }

  bool _isMult(SorobanOperation op) =>
      op == SorobanOperation.multiplication1Digit ||
      op == SorobanOperation.multiplication2Digit;

  Future<void> _evaluateAchievements() async {
    var changed = false;
    final now = DateTime.now().toIso8601String();
    for (final def in kAchievementsCatalog) {
      if (!_unlockedAchievements.containsKey(def.id) && def.isMet(_stats)) {
        _unlockedAchievements[def.id] = now;
        _pendingBanners.add(def);
        changed = true;
      }
    }
    if (changed) {
      await _storage.saveUnlockedAchievements(_unlockedAchievements);
    }
  }
}
