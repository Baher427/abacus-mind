import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../engine/player_stats.dart';
import '../engine/soroban_board.dart';
import '../engine/soroban_problem_generator.dart';
import '../engine/soroban_rule_engine.dart';
import '../rewards/sticker_rewards_state.dart';
import '../theme/soroban_theme.dart';
import '../theme/stickers_catalog.dart';

/// Global application brightness mode (independent from Abacus board themes).
enum AppThemeMode {
  system,
  light,
  dark,
}

AppThemeMode appThemeModeFromName(String? name) =>
    AppThemeMode.values.firstWhere(
      (e) => e.name == name,
      orElse: () => AppThemeMode.light,
    );

/// Curated global Material 3 accent colors led by the official Abacus Mind
/// logo palette (midnight navy, accent teal, warm gold).
const List<int> kGlobalAppAccentSwatches = [
  0xFF141A28, // Brand Midnight Navy
  0xFF1D8A77, // Brand Teal
  0xFFB87D14, // Brand Warm Gold
  0xFF1F3A5F, // Steel Navy
  0xFF334155, // Slate
  0xFF2E7D32, // Emerald
  0xFFC85A32, // Terracotta
  0xFF6A1B9A, // Plum
];

/// User-configurable preferences persisted locally on device.
class AppSettings {
  const AppSettings({
    this.soundEnabled = true,
    this.hapticsEnabled = true,
    this.beadVolume = 0.90,
    this.flashVolume = 0.85,
    this.hapticIntensity = 0.70,
    this.appThemeMode = AppThemeMode.light,
    this.appAccentColorValue = 0xFF141A28,
    this.showNumericReadout = true,
    this.showPlaceValues = true,
    this.rodCount = kDefaultSorobanRods,
    this.themeId = 'wood_unshu_tsuge',
    this.localeCode = 'en',
    this.questionSide = QuestionSide.left,
    this.rowHighlightEnabled = true,
    this.confirmAnswerWithButton = false,
    this.beadShape = BeadShape.biconical,
    this.uiTextScale = 1.0,
    this.activeStickerId,
    this.stickerPlacement = StickerPlacement.backingCenter,
    this.stickerOpacity = 0.65,
    this.placedStickers = const [],
    this.lessonQuestionCount = 25,
    this.customStudioPalette = const [],
    this.hasCompletedOnboarding = false,
    this.onboardingStep = 0,
    this.walkthroughSpeed = 1.0,
  });

  /// Supported playback speed multipliers for the Soroban walkthrough player.
  static const List<double> walkthroughSpeedSteps = [0.5, 0.75, 1.0, 1.25, 1.5];

  static double snapWalkthroughSpeed(double raw) {
    var best = 1.0;
    var bestDist = double.infinity;
    for (final s in walkthroughSpeedSteps) {
      final d = (raw - s).abs();
      if (d < bestDist) {
        bestDist = d;
        best = s;
      }
    }
    return best;
  }

  final bool soundEnabled;
  final bool hapticsEnabled;
  final double beadVolume;
  final double flashVolume;
  final double hapticIntensity;
  final AppThemeMode appThemeMode;
  final int appAccentColorValue;
  final bool showNumericReadout;
  final bool showPlaceValues;
  final int rodCount;
  final String themeId;
  final String localeCode;
  final QuestionSide questionSide;
  final bool rowHighlightEnabled;
  final bool confirmAnswerWithButton;
  final BeadShape beadShape;
  final double uiTextScale;
  final String? activeStickerId;
  final StickerPlacement stickerPlacement;
  final double stickerOpacity;
  final List<PlacedSticker> placedStickers;
  final int lessonQuestionCount;
  final List<int> customStudioPalette;
  final bool hasCompletedOnboarding;
  final int onboardingStep;
  final double walkthroughSpeed;

  AppSettings copyWith({
    bool? soundEnabled,
    bool? hapticsEnabled,
    double? beadVolume,
    double? flashVolume,
    double? hapticIntensity,
    AppThemeMode? appThemeMode,
    int? appAccentColorValue,
    bool? showNumericReadout,
    bool? showPlaceValues,
    int? rodCount,
    String? themeId,
    String? localeCode,
    QuestionSide? questionSide,
    bool? rowHighlightEnabled,
    bool? confirmAnswerWithButton,
    BeadShape? beadShape,
    double? uiTextScale,
    String? activeStickerId,
    bool clearSticker = false,
    StickerPlacement? stickerPlacement,
    double? stickerOpacity,
    List<PlacedSticker>? placedStickers,
    int? lessonQuestionCount,
    List<int>? customStudioPalette,
    bool? hasCompletedOnboarding,
    int? onboardingStep,
    double? walkthroughSpeed,
  }) =>
      AppSettings(
        soundEnabled: soundEnabled ?? this.soundEnabled,
        hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
        beadVolume: (beadVolume ?? this.beadVolume).clamp(0.0, 1.0),
        flashVolume: (flashVolume ?? this.flashVolume).clamp(0.0, 1.0),
        hapticIntensity: (hapticIntensity ?? this.hapticIntensity).clamp(0.2, 1.0),
        appThemeMode: appThemeMode ?? this.appThemeMode,
        appAccentColorValue: appAccentColorValue ?? this.appAccentColorValue,
        showNumericReadout: showNumericReadout ?? this.showNumericReadout,
        showPlaceValues: showPlaceValues ?? this.showPlaceValues,
        rodCount: rodCount ?? this.rodCount,
        themeId: themeId ?? this.themeId,
        localeCode: localeCode ?? this.localeCode,
        questionSide: questionSide ?? this.questionSide,
        rowHighlightEnabled: rowHighlightEnabled ?? this.rowHighlightEnabled,
        confirmAnswerWithButton:
            confirmAnswerWithButton ?? this.confirmAnswerWithButton,
        beadShape: beadShape ?? this.beadShape,
        uiTextScale: (uiTextScale ?? this.uiTextScale).clamp(0.85, 1.35),
        activeStickerId:
            clearSticker ? null : (activeStickerId ?? this.activeStickerId),
        stickerPlacement: stickerPlacement ?? this.stickerPlacement,
        stickerOpacity: (stickerOpacity ?? this.stickerOpacity).clamp(0.1, 0.95),
        placedStickers: placedStickers ?? this.placedStickers,
        lessonQuestionCount:
            (lessonQuestionCount ?? this.lessonQuestionCount).clamp(10, 30),
        customStudioPalette: customStudioPalette ?? this.customStudioPalette,
        hasCompletedOnboarding:
            hasCompletedOnboarding ?? this.hasCompletedOnboarding,
        onboardingStep: (onboardingStep ?? this.onboardingStep).clamp(0, 2),
        walkthroughSpeed: walkthroughSpeed != null
            ? snapWalkthroughSpeed(walkthroughSpeed)
            : this.walkthroughSpeed,
      );

  Map<String, dynamic> toJson() => {
        'soundEnabled': soundEnabled,
        'hapticsEnabled': hapticsEnabled,
        'beadVolume': beadVolume,
        'flashVolume': flashVolume,
        'hapticIntensity': hapticIntensity,
        'appThemeMode': appThemeMode.name,
        'appAccentColorValue': appAccentColorValue,
        'showNumericReadout': showNumericReadout,
        'showPlaceValues': showPlaceValues,
        'rodCount': rodCount,
        'themeId': themeId,
        'localeCode': localeCode,
        'questionSide': questionSide.name,
        'rowHighlightEnabled': rowHighlightEnabled,
        'confirmAnswerWithButton': confirmAnswerWithButton,
        'beadShape': beadShape.name,
        'uiTextScale': uiTextScale,
        'activeStickerId': activeStickerId,
        'stickerPlacement': stickerPlacement.name,
        'stickerOpacity': stickerOpacity,
        'placedStickers': placedStickers.map((s) => s.toJson()).toList(),
        'lessonQuestionCount': lessonQuestionCount,
        'customStudioPalette': customStudioPalette,
        'hasCompletedOnboarding': hasCompletedOnboarding,
        'onboardingStep': onboardingStep,
        'walkthroughSpeed': walkthroughSpeed,
      };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final rawRods = (json['rodCount'] as num?)?.toInt() ?? kDefaultSorobanRods;
    final clampedRods = rawRods.clamp(kMinSorobanRods, kMaxSorobanRods);
    final rawLocale = (json['localeCode'] as String?) ?? 'en';
    const supported = {'en', 'ar', 'fr', 'de'};
    final safeLocale = supported.contains(rawLocale) ? rawLocale : 'en';
    final rawScale = (json['uiTextScale'] as num?)?.toDouble() ?? 1.0;
    final rawSide = json['questionSide'] as String?;
    final rawStickerId = json['activeStickerId'] as String?;
    final rawPlaced = json['placedStickers'];
    List<PlacedSticker> placed = const [];
    if (rawPlaced is List) {
      placed = rawPlaced
          .whereType<Map<String, dynamic>>()
          .map(PlacedSticker.fromJson)
          .toList();
    } else if (rawStickerId != null && rawStickerId.isNotEmpty) {
      placed = [
        PlacedSticker(
          instanceId: 'migrated_1',
          stickerId: rawStickerId,
          x: 0.5,
          y: 0.5,
          scale: 1.0,
          opacity: ((json['stickerOpacity'] as num?)?.toDouble() ?? 0.75)
              .clamp(0.2, 1.0),
        ),
      ];
    }
    final rawPalette = json['customStudioPalette'];
    final savedPalette = rawPalette is List
        ? rawPalette.whereType<num>().map((n) => n.toInt()).toList()
        : const <int>[];
    return AppSettings(
      soundEnabled: (json['soundEnabled'] as bool?) ?? true,
      hapticsEnabled: (json['hapticsEnabled'] as bool?) ?? true,
      beadVolume: ((json['beadVolume'] as num?)?.toDouble() ?? 0.90).clamp(0.0, 1.0),
      flashVolume: ((json['flashVolume'] as num?)?.toDouble() ?? 0.85).clamp(0.0, 1.0),
      hapticIntensity:
          ((json['hapticIntensity'] as num?)?.toDouble() ?? 0.70).clamp(0.2, 1.0),
      appThemeMode: appThemeModeFromName(json['appThemeMode'] as String?),
      appAccentColorValue:
          (json['appAccentColorValue'] as num?)?.toInt() == 0xFF3F51B5
              ? 0xFF141A28
              : ((json['appAccentColorValue'] as num?)?.toInt() ?? 0xFF141A28),
      showNumericReadout: (json['showNumericReadout'] as bool?) ?? true,
      showPlaceValues: (json['showPlaceValues'] as bool?) ?? true,
      rodCount: clampedRods,
      themeId: (json['themeId'] as String?) ?? 'wood_unshu_tsuge',
      localeCode: safeLocale,
      questionSide: rawSide == null
          ? QuestionSide.left
          : questionSideFromName(rawSide),
      rowHighlightEnabled: (json['rowHighlightEnabled'] as bool?) ?? true,
      confirmAnswerWithButton:
          (json['confirmAnswerWithButton'] as bool?) ?? false,
      beadShape: beadShapeFromName(json['beadShape'] as String?),
      uiTextScale: rawScale.clamp(0.85, 1.35),
      activeStickerId: rawStickerId,
      stickerPlacement:
          stickerPlacementFromName(json['stickerPlacement'] as String?),
      stickerOpacity:
          ((json['stickerOpacity'] as num?)?.toDouble() ?? 0.65).clamp(0.1, 0.95),
      placedStickers: placed,
      lessonQuestionCount:
          ((json['lessonQuestionCount'] as num?)?.toInt() ?? 25).clamp(10, 30),
      customStudioPalette: savedPalette,
      hasCompletedOnboarding: (json['hasCompletedOnboarding'] as bool?) ?? false,
      onboardingStep: ((json['onboardingStep'] as num?)?.toInt() ?? 0).clamp(0, 2),
      walkthroughSpeed: snapWalkthroughSpeed(
        (json['walkthroughSpeed'] as num?)?.toDouble() ?? 1.0,
      ),
    );
  }
}

/// Best record stored for a Challenge mode category (`op_difficulty`).
class ChallengeRecord {
  const ChallengeRecord({
    required this.bestTimeSeconds,
    required this.bestCorrect,
    required this.totalQuestions,
    required this.achievedAtIso,
  });

  final int bestTimeSeconds;
  final int bestCorrect;
  final int totalQuestions;
  final String achievedAtIso;

  Map<String, dynamic> toJson() => {
        'bestTimeSeconds': bestTimeSeconds,
        'bestCorrect': bestCorrect,
        'totalQuestions': totalQuestions,
        'achievedAtIso': achievedAtIso,
      };

  factory ChallengeRecord.fromJson(Map<String, dynamic> json) => ChallengeRecord(
        bestTimeSeconds: (json['bestTimeSeconds'] as num?)?.toInt() ?? 0,
        bestCorrect: (json['bestCorrect'] as num?)?.toInt() ?? 0,
        totalQuestions: (json['totalQuestions'] as num?)?.toInt() ?? 0,
        achievedAtIso: (json['achievedAtIso'] as String?) ?? '',
      );
}

/// Safe JSON persistence layer backed by [SharedPreferences].
class AppStorage {
  AppStorage(this._prefs);

  static const _kSettingsKey = 'soroban_settings_v1';
  static const _kTutorialKey = 'soroban_tutorial_done_v1';
  static const _kChallengesKey = 'soroban_challenges_v1';
  static const _kAchievementsKey = 'soroban_achievements_v1';
  static const _kStatsKey = 'soroban_stats_v1';
  static const _kFlashConfigKey = 'soroban_flash_config_v1';
  static const _kRelaxConfigKey = 'soroban_relax_config_v1';
  static const _kChallengeRuleKey = 'soroban_challenge_rule_v1';
  static const _kRelaxMultDivKey = 'soroban_relax_mult_div_v1';
  static const _kChallengeMultDivKey = 'soroban_challenge_mult_div_v1';
  static const _kCustomThemesKey = 'soroban_custom_themes_v1';
  static const _kLessonMidProgressKey = 'soroban_lesson_mid_v1';
  static const _kStickerRewardsKey = 'soroban_sticker_rewards_v1';

  final SharedPreferences _prefs;

  static Future<AppStorage> create() async {
    final prefs = await SharedPreferences.getInstance();
    return AppStorage(prefs);
  }

  AppSettings loadSettings() {
    final raw = _prefs.getString(_kSettingsKey);
    if (raw == null || raw.isEmpty) return const AppSettings();
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic>) return AppSettings.fromJson(map);
    } catch (_) {}
    return const AppSettings();
  }

  Future<void> saveSettings(AppSettings settings) =>
      _prefs.setString(_kSettingsKey, jsonEncode(settings.toJson()));

  Set<String> loadCompletedTutorialSteps() {
    final list = _prefs.getStringList(_kTutorialKey);
    return list == null ? <String>{} : list.toSet();
  }

  Future<void> saveCompletedTutorialSteps(Set<String> ids) =>
      _prefs.setStringList(_kTutorialKey, ids.toList()..sort());

  Map<String, ChallengeRecord> loadChallengeRecords() {
    final raw = _prefs.getString(_kChallengesKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic>) {
        return map.map((k, v) => MapEntry(
              k,
              ChallengeRecord.fromJson(v as Map<String, dynamic>),
            ));
      }
    } catch (_) {}
    return {};
  }

  Future<void> saveChallengeRecords(Map<String, ChallengeRecord> records) {
    final encoded = records.map((k, v) => MapEntry(k, v.toJson()));
    return _prefs.setString(_kChallengesKey, jsonEncode(encoded));
  }

  PlayerStats loadStats() {
    final raw = _prefs.getString(_kStatsKey);
    if (raw == null || raw.isEmpty) return const PlayerStats();
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic>) return PlayerStats.fromJson(map);
    } catch (_) {}
    return const PlayerStats();
  }

  Future<void> saveStats(PlayerStats stats) =>
      _prefs.setString(_kStatsKey, jsonEncode(stats.toJson()));

  FlashSessionConfig loadFlashConfig() {
    final raw = _prefs.getString(_kFlashConfigKey);
    if (raw == null || raw.isEmpty) return const FlashSessionConfig();
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic>) return FlashSessionConfig.fromJson(map);
    } catch (_) {}
    return const FlashSessionConfig();
  }

  Future<void> saveFlashConfig(FlashSessionConfig config) =>
      _prefs.setString(_kFlashConfigKey, jsonEncode(config.toJson()));

  SorobanRuleConfig loadRelaxConfig() {
    final raw = _prefs.getString(_kRelaxConfigKey);
    if (raw == null || raw.isEmpty) {
      return const SorobanRuleConfig(
        digits: 1,
        rowCount: 3,
        questionCount: 10,
        ruleMode: SorobanRuleMode.allRules,
      );
    }
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic>) return SorobanRuleConfig.fromJson(map);
    } catch (_) {}
    return const SorobanRuleConfig(
      digits: 1,
      rowCount: 3,
      questionCount: 10,
      ruleMode: SorobanRuleMode.allRules,
    );
  }

  Future<void> saveRelaxConfig(SorobanRuleConfig config) =>
      _prefs.setString(_kRelaxConfigKey, jsonEncode(config.toJson()));

  SorobanRuleConfig loadChallengeRuleConfig() {
    final raw = _prefs.getString(_kChallengeRuleKey);
    if (raw == null || raw.isEmpty) {
      return const SorobanRuleConfig(
        digits: 2,
        rowCount: 5,
        questionCount: 10,
        ruleMode: SorobanRuleMode.allRules,
      );
    }
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic>) return SorobanRuleConfig.fromJson(map);
    } catch (_) {}
    return const SorobanRuleConfig(
      digits: 2,
      rowCount: 5,
      questionCount: 10,
      ruleMode: SorobanRuleMode.allRules,
    );
  }

  Future<void> saveChallengeRuleConfig(SorobanRuleConfig config) =>
      _prefs.setString(_kChallengeRuleKey, jsonEncode(config.toJson()));

  MultDivConfig loadRelaxMultDivConfig() {
    final raw = _prefs.getString(_kRelaxMultDivKey);
    if (raw == null || raw.isEmpty) return const MultDivConfig();
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic>) return MultDivConfig.fromJson(map);
    } catch (_) {}
    return const MultDivConfig();
  }

  Future<void> saveRelaxMultDivConfig(MultDivConfig config) =>
      _prefs.setString(_kRelaxMultDivKey, jsonEncode(config.toJson()));

  MultDivConfig loadChallengeMultDivConfig() {
    final raw = _prefs.getString(_kChallengeMultDivKey);
    if (raw == null || raw.isEmpty) return const MultDivConfig();
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic>) return MultDivConfig.fromJson(map);
    } catch (_) {}
    return const MultDivConfig();
  }

  Future<void> saveChallengeMultDivConfig(MultDivConfig config) =>
      _prefs.setString(_kChallengeMultDivKey, jsonEncode(config.toJson()));

  List<SorobanThemeData> loadCustomThemes() {
    final raw = _prefs.getString(_kCustomThemesKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final list = jsonDecode(raw);
      if (list is List) {
        return list
            .whereType<Map<String, dynamic>>()
            .map(SorobanThemeData.fromJson)
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<void> saveCustomThemes(List<SorobanThemeData> themes) =>
      _prefs.setString(
        _kCustomThemesKey,
        jsonEncode(themes.map((t) => t.toJson()).toList()),
      );

  Map<String, int> loadLessonMidProgress() {
    final raw = _prefs.getString(_kLessonMidProgressKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic>) {
        return map.map((k, v) => MapEntry(k, (v as num?)?.toInt() ?? 0));
      }
    } catch (_) {}
    return {};
  }

  Future<void> saveLessonMidProgress(Map<String, int> progress) =>
      _prefs.setString(_kLessonMidProgressKey, jsonEncode(progress));

  StickerRewardsState loadStickerRewards() {
    final raw = _prefs.getString(_kStickerRewardsKey);
    if (raw == null || raw.isEmpty) {
      return const StickerRewardsState();
    }
    try {
      final map = jsonDecode(raw);
      if (map is Map<String, dynamic>) {
        return StickerRewardsState.fromJson(map);
      }
    } catch (_) {}
    return const StickerRewardsState();
  }

  Future<void> saveStickerRewards(StickerRewardsState state) =>
      _prefs.setString(_kStickerRewardsKey, jsonEncode(state.toJson()));

  Future<void> clearProgress() async {
    await _prefs.remove(_kLessonMidProgressKey);
    await _prefs.remove(_kTutorialKey);
    await _prefs.remove(_kChallengesKey);
    await _prefs.remove(_kAchievementsKey);
    await _prefs.remove(_kStatsKey);
    await _prefs.remove(_kStickerRewardsKey);
  }
}
