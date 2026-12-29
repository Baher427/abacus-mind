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
