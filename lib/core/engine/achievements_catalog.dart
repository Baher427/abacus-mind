import 'tutorial_curriculum.dart';

/// Aggregated lifetime player statistics persisted locally.
class PlayerStats {
  const PlayerStats({
    this.totalProblemsSolved = 0,
    this.relaxSolved = 0,
    this.bestRelaxStreak = 0,
    this.freeTargetSolved = 0,
    this.challengesCompleted = 0,
    this.easyChallengesWon = 0,
    this.mediumChallengesWon = 0,
    this.hardChallengesWon = 0,
    this.perfectChallenges = 0,
    this.fastestChallengeSeconds = 0,
    this.multiplicationSolved = 0,
    this.divisionSolved = 0,
    this.themesTried = const {'unshu_tsuge'},
    this.completedTutorialSteps = 0,
    this.flashSolved = 0,
    this.bestFlashStreak = 0,
    this.flashSessionsCompleted = 0,
    this.fastFlashSolved = 0,
    this.ruleDirectSolved = 0,
    this.ruleSmall5Solved = 0,
    this.ruleBig10Solved = 0,
  });

  final int totalProblemsSolved;
  final int relaxSolved;
  final int bestRelaxStreak;
  final int freeTargetSolved;
  final int challengesCompleted;
  final int easyChallengesWon;
  final int mediumChallengesWon;
  final int hardChallengesWon;
  final int perfectChallenges;
  final int fastestChallengeSeconds; // 0 means not set yet
  final int multiplicationSolved;
  final int divisionSolved;
  final Set<String> themesTried;
  final int completedTutorialSteps;
  final int flashSolved;
  final int bestFlashStreak;
  final int flashSessionsCompleted;
  final int fastFlashSolved;
  final int ruleDirectSolved;
  final int ruleSmall5Solved;
  final int ruleBig10Solved;

  PlayerStats copyWith({
    int? totalProblemsSolved,
    int? relaxSolved,
    int? bestRelaxStreak,
    int? freeTargetSolved,
    int? challengesCompleted,
    int? easyChallengesWon,
    int? mediumChallengesWon,
    int? hardChallengesWon,
    int? perfectChallenges,
    int? fastestChallengeSeconds,
    int? multiplicationSolved,
    int? divisionSolved,
    Set<String>? themesTried,
    int? completedTutorialSteps,
    int? flashSolved,
    int? bestFlashStreak,
    int? flashSessionsCompleted,
    int? fastFlashSolved,
    int? ruleDirectSolved,
    int? ruleSmall5Solved,
    int? ruleBig10Solved,
  }) =>
      PlayerStats(
        totalProblemsSolved: totalProblemsSolved ?? this.totalProblemsSolved,
        relaxSolved: relaxSolved ?? this.relaxSolved,
        bestRelaxStreak: bestRelaxStreak ?? this.bestRelaxStreak,
        freeTargetSolved: freeTargetSolved ?? this.freeTargetSolved,
        challengesCompleted: challengesCompleted ?? this.challengesCompleted,
        easyChallengesWon: easyChallengesWon ?? this.easyChallengesWon,
        mediumChallengesWon: mediumChallengesWon ?? this.mediumChallengesWon,
        hardChallengesWon: hardChallengesWon ?? this.hardChallengesWon,
        perfectChallenges: perfectChallenges ?? this.perfectChallenges,
        fastestChallengeSeconds:
            fastestChallengeSeconds ?? this.fastestChallengeSeconds,
        multiplicationSolved: multiplicationSolved ?? this.multiplicationSolved,
        divisionSolved: divisionSolved ?? this.divisionSolved,
        themesTried: themesTried ?? this.themesTried,
        completedTutorialSteps:
            completedTutorialSteps ?? this.completedTutorialSteps,
        flashSolved: flashSolved ?? this.flashSolved,
        bestFlashStreak: bestFlashStreak ?? this.bestFlashStreak,
        flashSessionsCompleted:
            flashSessionsCompleted ?? this.flashSessionsCompleted,
        fastFlashSolved: fastFlashSolved ?? this.fastFlashSolved,
        ruleDirectSolved: ruleDirectSolved ?? this.ruleDirectSolved,
        ruleSmall5Solved: ruleSmall5Solved ?? this.ruleSmall5Solved,
        ruleBig10Solved: ruleBig10Solved ?? this.ruleBig10Solved,
      );

  Map<String, dynamic> toJson() => {
        'totalProblemsSolved': totalProblemsSolved,
        'relaxSolved': relaxSolved,
        'bestRelaxStreak': bestRelaxStreak,
        'freeTargetSolved': freeTargetSolved,
        'challengesCompleted': challengesCompleted,
        'easyChallengesWon': easyChallengesWon,
        'mediumChallengesWon': mediumChallengesWon,
        'hardChallengesWon': hardChallengesWon,
        'perfectChallenges': perfectChallenges,
        'fastestChallengeSeconds': fastestChallengeSeconds,
        'multiplicationSolved': multiplicationSolved,
        'divisionSolved': divisionSolved,
        'themesTried': themesTried.toList(),
        'completedTutorialSteps': completedTutorialSteps,
        'flashSolved': flashSolved,
        'bestFlashStreak': bestFlashStreak,
        'flashSessionsCompleted': flashSessionsCompleted,
        'fastFlashSolved': fastFlashSolved,
        'ruleDirectSolved': ruleDirectSolved,
        'ruleSmall5Solved': ruleSmall5Solved,
        'ruleBig10Solved': ruleBig10Solved,
      };

  factory PlayerStats.fromJson(Map<String, dynamic> json) {
    final rawThemes = json['themesTried'];
    final themes = rawThemes is List
        ? rawThemes.whereType<String>().toSet()
        : <String>{'unshu_tsuge'};
    if (themes.isEmpty) themes.add('unshu_tsuge');

    return PlayerStats(
      totalProblemsSolved: (json['totalProblemsSolved'] as num?)?.toInt() ?? 0,
      relaxSolved: (json['relaxSolved'] as num?)?.toInt() ?? 0,
      bestRelaxStreak: (json['bestRelaxStreak'] as num?)?.toInt() ?? 0,
      freeTargetSolved: (json['freeTargetSolved'] as num?)?.toInt() ?? 0,
      challengesCompleted: (json['challengesCompleted'] as num?)?.toInt() ?? 0,
      easyChallengesWon: (json['easyChallengesWon'] as num?)?.toInt() ?? 0,
      mediumChallengesWon: (json['mediumChallengesWon'] as num?)?.toInt() ?? 0,
      hardChallengesWon: (json['hardChallengesWon'] as num?)?.toInt() ?? 0,
      perfectChallenges: (json['perfectChallenges'] as num?)?.toInt() ?? 0,
      fastestChallengeSeconds:
          (json['fastestChallengeSeconds'] as num?)?.toInt() ?? 0,
      multiplicationSolved:
          (json['multiplicationSolved'] as num?)?.toInt() ?? 0,
      divisionSolved: (json['divisionSolved'] as num?)?.toInt() ?? 0,
      themesTried: themes,
      completedTutorialSteps:
          (json['completedTutorialSteps'] as num?)?.toInt() ?? 0,
      flashSolved: (json['flashSolved'] as num?)?.toInt() ?? 0,
      bestFlashStreak: (json['bestFlashStreak'] as num?)?.toInt() ?? 0,
      flashSessionsCompleted:
          (json['flashSessionsCompleted'] as num?)?.toInt() ?? 0,
      fastFlashSolved: (json['fastFlashSolved'] as num?)?.toInt() ?? 0,
      ruleDirectSolved: (json['ruleDirectSolved'] as num?)?.toInt() ?? 0,
      ruleSmall5Solved: (json['ruleSmall5Solved'] as num?)?.toInt() ?? 0,
      ruleBig10Solved: (json['ruleBig10Solved'] as num?)?.toInt() ?? 0,
    );
  }
}

enum AchievementCategory { learning, practice, mastery, collection }

extension AchievementCategoryX on AchievementCategory {
  String get label {
    switch (this) {
      case AchievementCategory.learning:
        return 'Learning';
      case AchievementCategory.practice:
        return 'Practice';
      case AchievementCategory.mastery:
        return 'Mastery';
      case AchievementCategory.collection:
        return 'Collection';
    }
  }
}

/// Definition of a badge/achievement evaluated purely from [PlayerStats].
class AchievementDefinition {
  const AchievementDefinition({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.iconName,
    required this.targetCount,
    required this.progressOf,
  });

  final String id;
  final String title;
  final String description;
  final AchievementCategory category;
  final String iconName;
  final int targetCount;
  final int Function(PlayerStats stats) progressOf;

  bool isMet(PlayerStats stats) => progressOf(stats) >= targetCount;

  double normalizedProgress(PlayerStats stats) {
    if (targetCount <= 0) return 1.0;
    return (progressOf(stats) / targetCount).clamp(0.0, 1.0);
  }
}

/// Catalog of 12 real achievements wired directly to live gameplay events.
final List<AchievementDefinition> kAchievementsCatalog = [
  AchievementDefinition(
    id: 'first_bead',
    title: 'First Calculation',
    description: 'Solve your first problem in any mode.',
    category: AchievementCategory.practice,
    iconName: 'star',
    targetCount: 1,
    progressOf: (s) => s.totalProblemsSolved,
  ),
  AchievementDefinition(
    id: 'tutorial_starter',
    title: 'Apprentice Flicker',
    description: 'Complete 5 interactive tutorial steps.',
    category: AchievementCategory.learning,
    iconName: 'school',
    targetCount: 5,
    progressOf: (s) => s.completedTutorialSteps,
  ),
  AchievementDefinition(
    id: 'tutorial_master',
    title: 'Soroban Scholar',
    description: 'Complete every tutorial step across all 7 modules.',
    category: AchievementCategory.learning,
    iconName: 'workspace_premium',
    targetCount: kTotalTutorialSteps,
    progressOf: (s) => s.completedTutorialSteps,
  ),
  AchievementDefinition(
    id: 'free_explorer',
    title: 'Free Explorer',
    description: 'Match 5 random target values in Free Mode.',
    category: AchievementCategory.practice,
    iconName: 'explore',
    targetCount: 5,
    progressOf: (s) => s.freeTargetSolved,
  ),
  AchievementDefinition(
    id: 'zen_streak',
    title: 'Zen Flow',
    description: 'Reach a streak of 10 correct answers in Relax Mode.',
    category: AchievementCategory.practice,
    iconName: 'spa',
    targetCount: 10,
    progressOf: (s) => s.bestRelaxStreak,
  ),
  AchievementDefinition(
    id: 'challenge_easy',
    title: 'Warm-Up Challenger',
    description: 'Complete an Easy Challenge session.',
    category: AchievementCategory.mastery,
    iconName: 'flag',
    targetCount: 1,
    progressOf: (s) => s.easyChallengesWon,
  ),
  AchievementDefinition(
    id: 'challenge_medium',
    title: 'Steady Reckoner',
    description: 'Complete a Medium Challenge session.',
    category: AchievementCategory.mastery,
    iconName: 'trending_up',
    targetCount: 1,
    progressOf: (s) => s.mediumChallengesWon,
  ),
  AchievementDefinition(
    id: 'challenge_hard',
    title: 'Grand Abacus',
    description: 'Complete a Hard Challenge session.',
    category: AchievementCategory.mastery,
    iconName: 'military_tech',
    targetCount: 1,
    progressOf: (s) => s.hardChallengesWon,
  ),
  AchievementDefinition(
    id: 'perfect_run',
    title: 'Flawless Run',
    description: 'Finish a Challenge with 100% accuracy (0 skips).',
    category: AchievementCategory.mastery,
    iconName: 'verified',
    targetCount: 1,
    progressOf: (s) => s.perfectChallenges,
  ),
  AchievementDefinition(
    id: 'speed_runner',
    title: 'Lightning Fingers',
    description: 'Finish a Challenge session in 45 seconds or less.',
    category: AchievementCategory.mastery,
    iconName: 'bolt',
    targetCount: 1,
    progressOf: (s) =>
        (s.fastestChallengeSeconds > 0 && s.fastestChallengeSeconds <= 45)
            ? 1
            : 0,
  ),
  AchievementDefinition(
    id: 'mult_div_master',
    title: 'Times & Divides',
    description: 'Solve 10 multiplication or division problems.',
    category: AchievementCategory.practice,
    iconName: 'calculate',
    targetCount: 10,
    progressOf: (s) => s.multiplicationSolved + s.divisionSolved,
  ),
  AchievementDefinition(
    id: 'theme_collector',
    title: 'Artisan Taste',
    description: 'Try 3 different Soroban board themes.',
    category: AchievementCategory.collection,
    iconName: 'palette',
    targetCount: 3,
    progressOf: (s) => s.themesTried.length,
  ),
  AchievementDefinition(
    id: 'flash_first',
    title: 'First Flash',
    description: 'Solve your first Flash Anzan sequence.',
    category: AchievementCategory.practice,
    iconName: 'flash_on',
    targetCount: 1,
    progressOf: (s) => s.flashSolved,
  ),
  AchievementDefinition(
    id: 'flash_streak_5',
    title: 'Sharp Eye',
    description: 'Reach a streak of 5 correct Flash Anzan answers.',
    category: AchievementCategory.mastery,
    iconName: 'visibility',
    targetCount: 5,
    progressOf: (s) => s.bestFlashStreak,
  ),
  AchievementDefinition(
    id: 'flash_streak_15',
    title: 'Mental Vision',
    description: 'Reach a streak of 15 correct Flash Anzan answers.',
    category: AchievementCategory.mastery,
    iconName: 'psychology',
    targetCount: 15,
    progressOf: (s) => s.bestFlashStreak,
  ),
  AchievementDefinition(
    id: 'flash_speed_demon',
    title: 'Sub-Second Mind',
    description: 'Solve 5 Flash Anzan sequences at 0.5s or faster.',
    category: AchievementCategory.mastery,
    iconName: 'speed',
    targetCount: 5,
    progressOf: (s) => s.fastFlashSolved,
  ),
  AchievementDefinition(
    id: 'flash_session_master',
    title: 'Flash Finisher',
    description: 'Complete 3 full Flash Anzan sessions.',
    category: AchievementCategory.practice,
    iconName: 'auto_awesome',
    targetCount: 3,
    progressOf: (s) => s.flashSessionsCompleted,
  ),
  AchievementDefinition(
    id: 'rule_direct_ace',
    title: 'Direct Master',
    description: 'Solve 10 Direct-Only problems with zero leaks.',
    category: AchievementCategory.learning,
    iconName: 'check_circle',
    targetCount: 10,
    progressOf: (s) => s.ruleDirectSolved,
  ),
  AchievementDefinition(
    id: 'rule_small5_ace',
    title: 'Small Friends Ace',
    description: 'Solve 15 Small Friends (5) rule problems.',
    category: AchievementCategory.learning,
    iconName: 'looks_5',
    targetCount: 15,
    progressOf: (s) => s.ruleSmall5Solved,
  ),
  AchievementDefinition(
    id: 'rule_big10_ace',
    title: 'Big Friends Ace',
    description: 'Solve 15 Big Friends (10) rule problems.',
    category: AchievementCategory.learning,
    iconName: 'exposure_plus_1',
    targetCount: 15,
    progressOf: (s) => s.ruleBig10Solved,
  ),
];
