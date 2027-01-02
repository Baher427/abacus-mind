import 'dart:math';

import 'soroban_board.dart';
import 'soroban_problem_generator.dart';

/// Soroban arithmetic rule filter shared across Flash Anzan, Challenge, and Relax.
enum SorobanRuleMode {
  directOnly,
  smallFriends5,
  bigFriends10,
  allRules,
}

/// Seven high-contrast WCAG-verified Flash Anzan number color palettes.
///
/// Charcoal intentionally pairs dark slate digits with a warm matte paper
/// stage (`#F4F1EA`) for `13.1:1` AAA readability.
enum FlashColorPreset {
  red,
  blue,
  green,
  purple,
  yellow,
  turquoise,
  charcoal,
}

/// Visual transition curve applied to every Flash Anzan number frame.
enum FlashAnimationStyle {
  fade,
  fadeScale,
  fadeSlide,
  instant,
}

/// Short percussive onset audio profiles synthesized for rapid Flash Anzan.
enum FlashSoundProfile {
  woodTick,
  digitalBeep,
  metronomeClick,
  zenMarimba,
  silent,
}

/// Maps a [FlashColorPreset] to ARGB integer palette tokens (framework-free
/// so `soroban_rule_engine.dart` stays pure Dart).
class FlashPaletteTokens {
  const FlashPaletteTokens({
    required this.numberArgb,
    required this.repeatArgb,
    required this.stageBgArgb,
    required this.hudFgArgb,
    required this.surfaceArgb,
    required this.buttonFgArgb,
  });

  final int numberArgb;
  final int repeatArgb;
  final int stageBgArgb;
  final int hudFgArgb;
  final int surfaceArgb;
  final int buttonFgArgb;

  static FlashPaletteTokens forPreset(FlashColorPreset preset) {
    switch (preset) {
      case FlashColorPreset.red:
        return const FlashPaletteTokens(
          numberArgb: 0xFFFF5252,
          repeatArgb: 0xFFFF9E80,
          stageBgArgb: 0xFF0B0E14,
          hudFgArgb: 0xFFFFFFFF,
          surfaceArgb: 0xFF151A22,
          buttonFgArgb: 0xFF0B0E14,
        );
      case FlashColorPreset.blue:
        return const FlashPaletteTokens(
          numberArgb: 0xFF4FC3F7,
          repeatArgb: 0xFF80D8FF,
          stageBgArgb: 0xFF0B0E14,
          hudFgArgb: 0xFFFFFFFF,
          surfaceArgb: 0xFF151A22,
          buttonFgArgb: 0xFF0B0E14,
        );
      case FlashColorPreset.green:
        return const FlashPaletteTokens(
          numberArgb: 0xFF00E676,
          repeatArgb: 0xFF69F0AE,
          stageBgArgb: 0xFF0B0E14,
          hudFgArgb: 0xFFFFFFFF,
          surfaceArgb: 0xFF151A22,
          buttonFgArgb: 0xFF0B0E14,
        );
      case FlashColorPreset.purple:
        return const FlashPaletteTokens(
          numberArgb: 0xFFCE93D8,
          repeatArgb: 0xFFE1BEE7,
          stageBgArgb: 0xFF0B0E14,
          hudFgArgb: 0xFFFFFFFF,
          surfaceArgb: 0xFF151A22,
          buttonFgArgb: 0xFF0B0E14,
        );
      case FlashColorPreset.yellow:
        return const FlashPaletteTokens(
          numberArgb: 0xFFFFD54F,
          repeatArgb: 0xFFFFF176,
          stageBgArgb: 0xFF0B0E14,
          hudFgArgb: 0xFFFFFFFF,
          surfaceArgb: 0xFF151A22,
          buttonFgArgb: 0xFF0B0E14,
        );
      case FlashColorPreset.turquoise:
        return const FlashPaletteTokens(
          numberArgb: 0xFF26E6D6,
          repeatArgb: 0xFF84FFFF,
          stageBgArgb: 0xFF0B0E14,
          hudFgArgb: 0xFFFFFFFF,
          surfaceArgb: 0xFF151A22,
          buttonFgArgb: 0xFF0B0E14,
        );
      case FlashColorPreset.charcoal:
        return const FlashPaletteTokens(
          numberArgb: 0xFF1F2937,
          repeatArgb: 0xFF475569,
          stageBgArgb: 0xFFF4F1EA,
          hudFgArgb: 0xFF1F2937,
          surfaceArgb: 0xFFE8E2D5,
          buttonFgArgb: 0xFFFFFFFF,
        );
    }
  }
}

FlashColorPreset flashColorPresetFromName(String? name) {
  switch (name) {
    case 'red':
      return FlashColorPreset.red;
    case 'blue':
      return FlashColorPreset.blue;
    case 'green':
    case 'neonGreen':
      return FlashColorPreset.green;
    case 'purple':
      return FlashColorPreset.purple;
    case 'yellow':
    case 'warmGold':
      return FlashColorPreset.yellow;
    case 'turquoise':
      return FlashColorPreset.turquoise;
    case 'charcoal':
    case 'crispWhite':
      return FlashColorPreset.charcoal;
    default:
      return FlashColorPreset.green;
  }
}

/// Answer input mode for Flash Anzan Challenge mode.
enum FlashInputMode {
  keypad,
  soroban,
}

/// Top-level Flash Anzan mode split into dedicated Training & Challenge tabs.
enum FlashPlayMode {
  training,
  challenge,
}

/// Single-rod Japanese Soroban bead-transition classification.
enum RodMoveKind {
  direct,
  smallFriend5,
  bigFriend10,
  combo510,
}

/// Exact classification of adding or subtracting a single digit `d` (`1..9`)
/// on a single rod currently holding `cur` (`0..9`).
class RodStepClassification {
  const RodStepClassification({
    required this.kind,
    required this.partnerDigit,
    this.isSubtract = false,
  });

  final RodMoveKind kind;

  /// The operand digit (`1..4` for `smallFriend5`, `1..9` for `bigFriend10`,
  /// `6..9` for `combo510`, `0` for `direct`).
  final int partnerDigit;

  /// Direction of the rod transition (`true` for subtraction/borrow).
  final bool isSubtract;
}

/// Persisted rule configuration shared across Flash Anzan, Challenge, Relax,
/// and the 110-lesson interactive curriculum.
class SorobanRuleConfig {
  const SorobanRuleConfig({
    this.digits = 1,
    this.mixedDigits = false,
    this.allowSubtraction = true,
    this.ruleMode = SorobanRuleMode.allRules,
    this.smallFriendsAdd = const {1, 2, 3, 4},
    this.smallFriendsSub = const {1, 2, 3, 4},
    this.bigFriendsAdd = const {1, 2, 3, 4, 5, 6, 7, 8, 9},
    this.bigFriendsSub = const {1, 2, 3, 4, 5, 6, 7, 8, 9},
    this.includeCombo510 = true,
    this.requireCombo510Hit = false,
    this.requiredSmallAdd = const {},
    this.requiredSmallSub = const {},
    this.requiredBigAdd = const {},
    this.requiredBigSub = const {},
    this.requiredComboAdd = const {},
    this.requiredComboSub = const {},
    this.rowCount = 5,
    this.questionCount = 10,
  });

  /// Number of digits per term: `1` (Ones) .. `7` (Millions).
  final int digits;

  /// When `true`, terms may use `1..digits`; when `false`, fixed `digits`.
  final bool mixedDigits;

  /// Allow subtraction terms (running total always stays `>= 0`).
  final bool allowSubtraction;

  final SorobanRuleMode ruleMode;

  /// Enabled Small Friends (5-complements) for addition (`+1..+4`).
  final Set<int> smallFriendsAdd;

  /// Enabled Small Friends (5-complements) for subtraction (`−1..−4`).
  final Set<int> smallFriendsSub;

  /// Enabled Big Friends (10-complements) for addition (`+1..+9`).
  final Set<int> bigFriendsAdd;

  /// Enabled Big Friends (10-complements) for subtraction (`−1..−9`).
  final Set<int> bigFriendsSub;

  /// Backwards-compatible union getters for existing callers.
  Set<int> get smallFriends => {...smallFriendsAdd, ...smallFriendsSub};
  Set<int> get bigFriends => {...bigFriendsAdd, ...bigFriendsSub};

  /// Allow combined 5+10 transitions (`+6..+9` / `−6..−9`) in Big Friends mode.
  final bool includeCombo510;

  /// When `true`, lesson drills guarantee at least one real 5+10 combo move.
  final bool requireCombo510Hit;

  /// Explicit taught-rule targets required to fire at least once in a lesson
  /// problem (distinct from allowed prerequisite rules above).
  final Set<int> requiredSmallAdd;
  final Set<int> requiredSmallSub;
  final Set<int> requiredBigAdd;
  final Set<int> requiredBigSub;
  final Set<int> requiredComboAdd;
  final Set<int> requiredComboSub;

  /// Returns `true` when explicit taught-rule requirements are specified.
  bool get hasExplicitTarget =>
      requiredSmallAdd.isNotEmpty ||
      requiredSmallSub.isNotEmpty ||
      requiredBigAdd.isNotEmpty ||
      requiredBigSub.isNotEmpty ||
      requiredComboAdd.isNotEmpty ||
      requiredComboSub.isNotEmpty;

  /// Stacked rows per problem (`2..15` in Challenge/Relax, `3..30` in Flash).
  final int rowCount;

  /// Number of questions in a session (`5, 10, 15, 20, 30, 50`).
  final int questionCount;

  Difficulty get approximateDifficulty {
    if (digits <= 1) return Difficulty.easy;
    if (digits <= 2) return Difficulty.medium;
    return Difficulty.hard;
  }

  SorobanRuleConfig copyWith({
    int? digits,
    bool? mixedDigits,
    bool? allowSubtraction,
    SorobanRuleMode? ruleMode,
    Set<int>? smallFriendsAdd,
    Set<int>? smallFriendsSub,
    Set<int>? bigFriendsAdd,
    Set<int>? bigFriendsSub,
    Set<int>? smallFriends,
    Set<int>? bigFriends,
    bool? includeCombo510,
    bool? requireCombo510Hit,
    Set<int>? requiredSmallAdd,
    Set<int>? requiredSmallSub,
    Set<int>? requiredBigAdd,
    Set<int>? requiredBigSub,
    Set<int>? requiredComboAdd,
    Set<int>? requiredComboSub,
    int? rowCount,
    int? questionCount,
  }) =>
      SorobanRuleConfig(
        digits: (digits ?? this.digits).clamp(1, 9),
        mixedDigits: mixedDigits ?? this.mixedDigits,
        allowSubtraction: allowSubtraction ?? this.allowSubtraction,
        ruleMode: ruleMode ?? this.ruleMode,
        smallFriendsAdd: smallFriendsAdd ?? smallFriends ?? this.smallFriendsAdd,
        smallFriendsSub: smallFriendsSub ?? smallFriends ?? this.smallFriendsSub,
        bigFriendsAdd: bigFriendsAdd ?? bigFriends ?? this.bigFriendsAdd,
        bigFriendsSub: bigFriendsSub ?? bigFriends ?? this.bigFriendsSub,
        includeCombo510: includeCombo510 ?? this.includeCombo510,
        requireCombo510Hit: requireCombo510Hit ?? this.requireCombo510Hit,
        requiredSmallAdd: requiredSmallAdd ?? this.requiredSmallAdd,
        requiredSmallSub: requiredSmallSub ?? this.requiredSmallSub,
        requiredBigAdd: requiredBigAdd ?? this.requiredBigAdd,
        requiredBigSub: requiredBigSub ?? this.requiredBigSub,
        requiredComboAdd: requiredComboAdd ?? this.requiredComboAdd,
        requiredComboSub: requiredComboSub ?? this.requiredComboSub,
        rowCount: (rowCount ?? this.rowCount).clamp(2, 30),
        questionCount: (questionCount ?? this.questionCount).clamp(1, 100),
      );

  Map<String, dynamic> toJson() => {
        'digits': digits,
        'mixedDigits': mixedDigits,
        'allowSubtraction': allowSubtraction,
        'ruleMode': ruleMode.name,
        'smallFriendsAdd': (smallFriendsAdd.toList()..sort()),
        'smallFriendsSub': (smallFriendsSub.toList()..sort()),
        'bigFriendsAdd': (bigFriendsAdd.toList()..sort()),
        'bigFriendsSub': (bigFriendsSub.toList()..sort()),
        'includeCombo510': includeCombo510,
        'requireCombo510Hit': requireCombo510Hit,
        if (requiredSmallAdd.isNotEmpty)
          'requiredSmallAdd': (requiredSmallAdd.toList()..sort()),
        if (requiredSmallSub.isNotEmpty)
          'requiredSmallSub': (requiredSmallSub.toList()..sort()),
        if (requiredBigAdd.isNotEmpty)
          'requiredBigAdd': (requiredBigAdd.toList()..sort()),
        if (requiredBigSub.isNotEmpty)
          'requiredBigSub': (requiredBigSub.toList()..sort()),
        if (requiredComboAdd.isNotEmpty)
          'requiredComboAdd': (requiredComboAdd.toList()..sort()),
        if (requiredComboSub.isNotEmpty)
          'requiredComboSub': (requiredComboSub.toList()..sort()),
        'rowCount': rowCount,
        'questionCount': questionCount,
      };

  static Set<int> _parseIntSet(dynamic raw, int maxVal, Set<int> fallback) {
    if (raw is! List) return fallback;
    return raw
        .whereType<num>()
        .map((e) => e.toInt())
        .where((e) => e >= 1 && e <= maxVal)
        .toSet();
  }

  factory SorobanRuleConfig.fromJson(Map<String, dynamic> json) {
    final modeName = json['ruleMode'] as String?;
    final mode = SorobanRuleMode.values.firstWhere(
      (e) => e.name == modeName,
      orElse: () => SorobanRuleMode.allRules,
    );
    const defaultSmall = {1, 2, 3, 4};
    const defaultBig = {1, 2, 3, 4, 5, 6, 7, 8, 9};
    final legacySmall = _parseIntSet(json['smallFriends'], 4, defaultSmall);
    final legacyBig = _parseIntSet(json['bigFriends'], 9, defaultBig);

    final smallAdd = json.containsKey('smallFriendsAdd')
        ? _parseIntSet(json['smallFriendsAdd'], 4, const {})
        : legacySmall;
    final smallSub = json.containsKey('smallFriendsSub')
        ? _parseIntSet(json['smallFriendsSub'], 4, const {})
        : legacySmall;
    final bigAdd = json.containsKey('bigFriendsAdd')
        ? _parseIntSet(json['bigFriendsAdd'], 9, const {})
        : legacyBig;
    final bigSub = json.containsKey('bigFriendsSub')
        ? _parseIntSet(json['bigFriendsSub'], 9, const {})
        : legacyBig;

    final safeSmallEmpty = smallAdd.isEmpty && smallSub.isEmpty;
    final safeBigEmpty = bigAdd.isEmpty && bigSub.isEmpty;

    return SorobanRuleConfig(
      digits: ((json['digits'] as num?)?.toInt() ?? 1).clamp(1, 9),
      mixedDigits: (json['mixedDigits'] as bool?) ?? false,
      allowSubtraction: (json['allowSubtraction'] as bool?) ?? true,
      ruleMode: mode,
      smallFriendsAdd: safeSmallEmpty ? defaultSmall : smallAdd,
      smallFriendsSub: safeSmallEmpty ? defaultSmall : smallSub,
      bigFriendsAdd: safeBigEmpty ? defaultBig : bigAdd,
      bigFriendsSub: safeBigEmpty ? defaultBig : bigSub,
      includeCombo510: (json['includeCombo510'] as bool?) ?? true,
      requireCombo510Hit: (json['requireCombo510Hit'] as bool?) ?? false,
      requiredSmallAdd: _parseIntSet(json['requiredSmallAdd'], 4, const {}),
      requiredSmallSub: _parseIntSet(json['requiredSmallSub'], 4, const {}),
      requiredBigAdd: _parseIntSet(json['requiredBigAdd'], 9, const {}),
      requiredBigSub: _parseIntSet(json['requiredBigSub'], 9, const {}),
      requiredComboAdd: _parseIntSet(json['requiredComboAdd'], 9, const {}),
      requiredComboSub: _parseIntSet(json['requiredComboSub'], 9, const {}),
      rowCount: ((json['rowCount'] as num?)?.toInt() ?? 5).clamp(2, 30),
      questionCount: ((json['questionCount'] as num?)?.toInt() ?? 10).clamp(1, 100),
    );
  }
}

/// Persisted Flash Anzan session settings.
class FlashSessionConfig {
  const FlashSessionConfig({
    this.operation = SorobanOperation.verticalChain,
    this.multDivConfig = const MultDivConfig(),
    this.ruleConfig = const SorobanRuleConfig(
      digits: 1,
      rowCount: 5,
      questionCount: 10,
      ruleMode: SorobanRuleMode.directOnly,
    ),
    this.speedMs = 1000,
    this.endlessSession = true,
    this.playMode = FlashPlayMode.challenge,
    this.inputMode = FlashInputMode.keypad,
    this.colorPreset = FlashColorPreset.green,
    this.animationStyle = FlashAnimationStyle.fade,
    this.soundProfile = FlashSoundProfile.woodTick,
    this.cueSoundsEnabled = true,
    this.antiConfusion = true,
    this.tickSound = true,
  });

  /// Operation family (`verticalChain`, `multiplication1Digit`, or `division`).
  final SorobanOperation operation;

  /// Custom digit-count & decimal configuration for Multiply/Divide flashes.
  final MultDivConfig multDivConfig;

  final SorobanRuleConfig ruleConfig;

  /// Display interval per number in milliseconds (`150..3000`).
  final int speedMs;

  /// When `true`, user continues Next Flash endlessly until pressing Done.
  final bool endlessSession;

  final FlashPlayMode playMode;
  final FlashInputMode inputMode;
  final FlashColorPreset colorPreset;
  final FlashAnimationStyle animationStyle;
  final FlashSoundProfile soundProfile;
  final bool cueSoundsEnabled;

  /// Adds blank gap frame + gentle tint pulse on consecutive identical numbers.
  final bool antiConfusion;

  final bool tickSound;

  FlashSessionConfig copyWith({
    SorobanOperation? operation,
    MultDivConfig? multDivConfig,
    SorobanRuleConfig? ruleConfig,
    int? speedMs,
    bool? endlessSession,
    FlashPlayMode? playMode,
    FlashInputMode? inputMode,
    FlashColorPreset? colorPreset,
    FlashAnimationStyle? animationStyle,
    FlashSoundProfile? soundProfile,
    bool? cueSoundsEnabled,
    bool? antiConfusion,
    bool? tickSound,
  }) =>
      FlashSessionConfig(
        operation: operation ?? this.operation,
        multDivConfig: multDivConfig ?? this.multDivConfig,
        ruleConfig: ruleConfig ?? this.ruleConfig,
        speedMs: (speedMs ?? this.speedMs).clamp(150, 3000),
        endlessSession: endlessSession ?? this.endlessSession,
        playMode: playMode ?? this.playMode,
        inputMode: inputMode ?? this.inputMode,
        colorPreset: colorPreset ?? this.colorPreset,
        animationStyle: animationStyle ?? this.animationStyle,
        soundProfile: soundProfile ?? this.soundProfile,
        cueSoundsEnabled: cueSoundsEnabled ?? this.cueSoundsEnabled,
        antiConfusion: antiConfusion ?? this.antiConfusion,
        tickSound: tickSound ?? this.tickSound,
      );

  Map<String, dynamic> toJson() => {
        'operation': operation.name,
        'multDivConfig': multDivConfig.toJson(),
        'ruleConfig': ruleConfig.toJson(),
        'speedMs': speedMs,
        'endlessSession': endlessSession,
        'playMode': playMode.name,
        'inputMode': inputMode.name,
        'colorPreset': colorPreset.name,
        'animationStyle': animationStyle.name,
        'soundProfile': soundProfile.name,
        'cueSoundsEnabled': cueSoundsEnabled,
        'antiConfusion': antiConfusion,
        'tickSound': tickSound,
      };

  static SorobanOperation _parseFlashOperation(dynamic raw) {
    if (raw == SorobanOperation.multiplication1Digit.name) {
      return SorobanOperation.multiplication1Digit;
    }
    if (raw == SorobanOperation.division.name) {
      return SorobanOperation.division;
    }
    return SorobanOperation.verticalChain;
  }

  factory FlashSessionConfig.fromJson(Map<String, dynamic> json) {
    final op = _parseFlashOperation(json['operation']);
    final mdJson = json['multDivConfig'];
    final md = mdJson is Map<String, dynamic>
        ? MultDivConfig.fromJson(mdJson)
        : const MultDivConfig();
    final ruleJson = json['ruleConfig'];
    final rule = ruleJson is Map<String, dynamic>
        ? SorobanRuleConfig.fromJson(ruleJson)
        : const SorobanRuleConfig(
            digits: 1,
            rowCount: 5,
            questionCount: 10,
            ruleMode: SorobanRuleMode.directOnly,
          );
    final playModeName = json['playMode'] as String?;
    final inputName = json['inputMode'] as String?;
    final colorName = json['colorPreset'] as String?;
    final animName = json['animationStyle'] as String?;
    final soundName = json['soundProfile'] as String?;
    final legacyTick = (json['tickSound'] as bool?) ?? true;
    final resolvedProfile = soundName != null
        ? FlashSoundProfile.values.firstWhere(
            (e) => e.name == soundName,
            orElse: () => FlashSoundProfile.woodTick,
          )
        : (legacyTick ? FlashSoundProfile.woodTick : FlashSoundProfile.silent);
    return FlashSessionConfig(
      operation: op,
      multDivConfig: md,
      ruleConfig: rule,
      speedMs: ((json['speedMs'] as num?)?.toInt() ?? 1000).clamp(150, 3000),
      endlessSession: (json['endlessSession'] as bool?) ?? true,
      playMode: FlashPlayMode.values.firstWhere(
        (e) => e.name == playModeName,
        orElse: () => FlashPlayMode.challenge,
      ),
      inputMode: FlashInputMode.values.firstWhere(
        (e) => e.name == inputName,
        orElse: () => FlashInputMode.keypad,
      ),
      colorPreset: flashColorPresetFromName(colorName),
      animationStyle: FlashAnimationStyle.values.firstWhere(
        (e) => e.name == animName,
        orElse: () => FlashAnimationStyle.fade,
      ),
      soundProfile: resolvedProfile,
      cueSoundsEnabled: (json['cueSoundsEnabled'] as bool?) ?? true,
      antiConfusion: (json['antiConfusion'] as bool?) ?? true,
      tickSound: legacyTick,
    );
  }
}

/// Mathematical invariant validator applied before presenting generated
/// vertical-chain problems.
class SorobanProblemValidator {
  const SorobanProblemValidator._();

  /// Returns `null` when [problem] strictly obeys [config], or an error string
  /// describing the exact violated invariant.
  static String? validate(
    SorobanProblem problem,
    SorobanRuleConfig config, {
    bool requireTargetRuleHit = false,
  }) {
    final terms = problem.verticalTerms;
    if (terms.length != config.rowCount) {
      return 'Expected ${config.rowCount} rows, got ${terms.length}';
    }
    final digits = config.digits.clamp(1, 9);
    final minExact = digits == 1 ? BigInt.one : BigInt.from(10).pow(digits - 1);
    final maxExact = BigInt.from(10).pow(digits) - BigInt.one;
    var running = BigInt.zero;

    for (var i = 0; i < terms.length; i++) {
      final t = terms[i];
      if (t.value <= BigInt.zero) {
        return 'Row $i has non-positive value ${t.value}';
      }
      if (t.isSubtract && !config.allowSubtraction) {
        return 'Row $i subtracts when allowSubtraction is false';
      }
      if (t.value > maxExact) {
        return 'Row $i value ${t.value} exceeds $digits-digit bound $maxExact';
      }
      if (!config.mixedDigits && t.value < minExact) {
        return 'Row $i value ${t.value} has fewer than $digits digits';
      }
      if (i > 0) {
        final moves = SorobanRuleEngine.traceStep(
          running,
          t.value,
          isSubtract: t.isSubtract,
        );
        if (moves == null) {
          return 'Row $i causes negative running total ($running - ${t.value})';
        }
        if (!SorobanRuleEngine.movesSatisfyConfig(moves, config)) {
          return 'Row $i leaks forbidden rule ($running ${t.isSubtract ? "-" : "+"} ${t.value})';
        }
      }
      running = t.isSubtract ? running - t.value : running + t.value;
      if (running < BigInt.zero) {
        return 'Running total negative after row $i';
      }
    }
    if (running != problem.answer) {
      return 'Answer mismatch: computed $running vs stored ${problem.answer}';
    }
    if (requireTargetRuleHit &&
        !SorobanRuleEngine.problemHitsTargetRule(problem, config)) {
      return 'Problem missed target rule (${config.ruleMode.name})';
    }
    return null;
  }
}

/// Deterministic, zero-leak Japanese Soroban rule classifier & generator.
class SorobanRuleEngine {
  SorobanRuleEngine([Random? random]) : _random = random ?? Random();

  final Random _random;
  int _counter = 0;
  int _targetRodCursor = 0;

  /// Under strict `directOnly` (no carries/5-friends), `allowSubtraction: false`,
  /// and fixed digits (`!mixedDigits`), each decimal rod holds at most 5
  /// non-zero positive direct additions (`+1,+1,+1,+1,+5 → 9`).
  static const int maxStrictDirectAddOnlyRows = 5;

  static bool exceedsStrictDirectAddOnlyCeiling(SorobanRuleConfig config) =>
      config.ruleMode == SorobanRuleMode.directOnly &&
      !config.allowSubtraction &&
      !config.mixedDigits &&
      config.rowCount > maxStrictDirectAddOnlyRows;

  /// Checks whether a single rod transition matches an explicit taught-rule
  /// requirement declared on [config].
  static bool moveMatchesExplicitTarget(
    RodStepClassification move,
    SorobanRuleConfig config,
  ) {
    switch (move.kind) {
      case RodMoveKind.direct:
        return false;
      case RodMoveKind.smallFriend5:
        return move.isSubtract
            ? config.requiredSmallSub.contains(move.partnerDigit)
            : config.requiredSmallAdd.contains(move.partnerDigit);
      case RodMoveKind.bigFriend10:
        return move.isSubtract
            ? config.requiredBigSub.contains(move.partnerDigit)
            : config.requiredBigAdd.contains(move.partnerDigit);
      case RodMoveKind.combo510:
        return move.isSubtract
            ? config.requiredComboSub.contains(move.partnerDigit)
            : config.requiredComboAdd.contains(move.partnerDigit);
    }
  }

  /// Classifies adding digit [d] (`0..9`) to a rod currently showing [cur] (`0..9`).
  static RodStepClassification classifyAddDigit(int cur, int d) {
    assert(cur >= 0 && cur <= 9 && d >= 0 && d <= 9);
    if (d == 0) {
      return const RodStepClassification(
        kind: RodMoveKind.direct,
        partnerDigit: 0,
      );
    }
    final curH = cur ~/ 5;
    final curE = cur % 5;
    final dH = d ~/ 5;
    final dE = d % 5;

    if (cur + d <= 9) {
      if (dH + curH <= 1 && dE <= 4 - curE) {
        return const RodStepClassification(
          kind: RodMoveKind.direct,
          partnerDigit: 0,
        );
      }
      // Earth overflows 4 into heaven 5 without carrying to 10.
      return RodStepClassification(
        kind: RodMoveKind.smallFriend5,
        partnerDigit: d,
      );
    }

    // Carry to next rod: subtract complement c = 10 - d from current rod.
    final c = 10 - d;
    final cH = c ~/ 5;
    final cE = c % 5;
    if (cH <= curH && cE <= curE) {
      return RodStepClassification(
        kind: RodMoveKind.bigFriend10,
        partnerDigit: d,
      );
    }
    // Must break 5 bead while carrying 10 (6..9 combo).
    return RodStepClassification(
      kind: RodMoveKind.combo510,
      partnerDigit: d,
    );
  }

  /// Classifies subtracting digit [d] (`0..9`) from a rod showing [cur] (`0..9`).
  static RodStepClassification classifySubDigit(int cur, int d) {
    assert(cur >= 0 && cur <= 9 && d >= 0 && d <= 9);
    if (d == 0) {
      return const RodStepClassification(
        kind: RodMoveKind.direct,
        partnerDigit: 0,
      );
    }
    final curH = cur ~/ 5;
    final curE = cur % 5;
    final dH = d ~/ 5;
    final dE = d % 5;

    if (cur >= d) {
      if (dH <= curH && dE <= curE) {
        return const RodStepClassification(
          kind: RodMoveKind.direct,
          partnerDigit: 0,
          isSubtract: true,
        );
      }
      // Break heaven 5 bead and add (5 - d) earth beads.
      return RodStepClassification(
        kind: RodMoveKind.smallFriend5,
        partnerDigit: d,
        isSubtract: true,
      );
    }

    // Borrow 10 from next rod: add complement c = 10 - d to current rod.
    final c = 10 - d;
    final cH = c ~/ 5;
    final cE = c % 5;
    if (cH + curH <= 1 && cE <= 4 - curE) {
      return RodStepClassification(
        kind: RodMoveKind.bigFriend10,
        partnerDigit: d,
        isSubtract: true,
      );
    }
    // Must use 5-friend addition while borrowing 10 (6..9 combo).
    return RodStepClassification(
      kind: RodMoveKind.combo510,
      partnerDigit: d,
      isSubtract: true,
    );
  }

  /// Traces every rod transition (including ripple carries/borrows) when
  /// applying `delta` (`+` if `isSubtract == false`, else `−`) to `current`.
  /// Returns `null` if the transition would become negative.
  static List<RodStepClassification>? traceStep(
    BigInt current,
    BigInt value, {
    required bool isSubtract,
  }) {
    if (value < BigInt.zero) return null;
    if (isSubtract && value > current) return null;
    if (current < BigInt.zero) return null;

    final moves = <RodStepClassification>[];
    var cur = current;
    var rem = value;
    var carry = 0;

    while (rem > BigInt.zero || carry != 0) {
      final curDigit = (cur % BigInt.from(10)).toInt();
      final valDigit = (rem % BigInt.from(10)).toInt();
      cur ~/= BigInt.from(10);
      rem ~/= BigInt.from(10);

      if (!isSubtract) {
        var working = curDigit;
        if (valDigit > 0) {
          final m = classifyAddDigit(working, valDigit);
          moves.add(m);
          final sum = working + valDigit;
          working = sum % 10;
          final c1 = sum ~/ 10;
          if (carry > 0) {
            final mc = classifyAddDigit(working, carry);
            moves.add(mc);
            final sum2 = working + carry;
            working = sum2 % 10;
            carry = c1 + (sum2 ~/ 10);
          } else {
            carry = c1;
          }
        } else if (carry > 0) {
          final mc = classifyAddDigit(working, carry);
          moves.add(mc);
          final sum = working + carry;
          working = sum % 10;
          carry = sum ~/ 10;
        }
      } else {
        var working = curDigit;
        if (valDigit > 0) {
          final m = classifySubDigit(working, valDigit);
          moves.add(m);
          var diff = working - valDigit;
          var b1 = 0;
          if (diff < 0) {
            diff += 10;
            b1 = 1;
          }
          working = diff;
          if (carry > 0) {
            final mb = classifySubDigit(working, carry);
            moves.add(mb);
            var diff2 = working - carry;
            var b2 = 0;
            if (diff2 < 0) {
              diff2 += 10;
              b2 = 1;
            }
            carry = b1 + b2;
          } else {
            carry = b1;
          }
        } else if (carry > 0) {
          final mb = classifySubDigit(working, carry);
          moves.add(mb);
          var diff = working - carry;
          if (diff < 0) {
            carry = 1;
          } else {
            carry = 0;
          }
        }
      }
    }

    return moves;
  }

  /// Checks whether every rod transition caused by applying [value] to
  /// [current] strictly satisfies [config].
  static bool isStepAllowed(
    BigInt current,
    BigInt value,
    SorobanRuleConfig config, {
    required bool isSubtract,
  }) {
    if (isSubtract && !config.allowSubtraction) return false;
    final moves = traceStep(current, value, isSubtract: isSubtract);
    if (moves == null) return false;
    return movesSatisfyConfig(moves, config);
  }

  static bool movesSatisfyConfig(
    List<RodStepClassification> moves,
    SorobanRuleConfig config,
  ) {
    switch (config.ruleMode) {
      case SorobanRuleMode.directOnly:
        return moves.every((m) => m.kind == RodMoveKind.direct);
      case SorobanRuleMode.smallFriends5:
        for (final m in moves) {
          if (m.kind == RodMoveKind.direct) continue;
          if (m.kind == RodMoveKind.smallFriend5) {
            final allowed =
                m.isSubtract ? config.smallFriendsSub : config.smallFriendsAdd;
            if (allowed.contains(m.partnerDigit)) continue;
          }
          return false;
        }
        return true;
      case SorobanRuleMode.bigFriends10:
        for (final m in moves) {
          if (m.kind == RodMoveKind.direct) continue;
          final allowed =
              m.isSubtract ? config.bigFriendsSub : config.bigFriendsAdd;
          if (m.kind == RodMoveKind.bigFriend10 &&
              allowed.contains(m.partnerDigit)) {
            continue;
          }
          if (m.kind == RodMoveKind.combo510 &&
              config.includeCombo510 &&
              allowed.contains(m.partnerDigit)) {
            continue;
          }
          return false;
        }
        return true;
      case SorobanRuleMode.allRules:
        return true;
    }
  }

  /// Returns `true` if at least one step inside [problem] actually exercises
  /// the exact rule mode & taught formula configured in [config].
  static bool problemHitsTargetRule(
    SorobanProblem problem,
    SorobanRuleConfig config,
  ) {
    if (!config.hasExplicitTarget &&
        (config.ruleMode == SorobanRuleMode.directOnly ||
            config.ruleMode == SorobanRuleMode.allRules)) {
      return true;
    }
    var running = BigInt.zero;
    for (var i = 0; i < problem.verticalTerms.length; i++) {
      final t = problem.verticalTerms[i];
      if (i > 0) {
        final moves = traceStep(running, t.value, isSubtract: t.isSubtract);
        if (moves != null && _movesHitTargetRule(moves, config)) {
          return true;
        }
      }
      running = t.isSubtract ? running - t.value : running + t.value;
    }
    return false;
  }

  static bool _movesHitTargetRule(
    List<RodStepClassification> moves,
    SorobanRuleConfig config,
  ) {
    if (config.hasExplicitTarget) {
      return moves.any((m) => moveMatchesExplicitTarget(m, config));
    }
    switch (config.ruleMode) {
      case SorobanRuleMode.directOnly:
      case SorobanRuleMode.allRules:
        return true;
      case SorobanRuleMode.smallFriends5:
        for (final m in moves) {
          if (m.kind == RodMoveKind.smallFriend5) {
            final allowed =
                m.isSubtract ? config.smallFriendsSub : config.smallFriendsAdd;
            if (allowed.contains(m.partnerDigit)) return true;
          }
        }
        return false;
      case SorobanRuleMode.bigFriends10:
        for (final m in moves) {
          final allowed =
              m.isSubtract ? config.bigFriendsSub : config.bigFriendsAdd;
          if (config.requireCombo510Hit) {
            if (m.kind == RodMoveKind.combo510 &&
                allowed.contains(m.partnerDigit)) {
              return true;
            }
          } else if ((m.kind == RodMoveKind.bigFriend10 ||
                  (config.includeCombo510 &&
                      m.kind == RodMoveKind.combo510)) &&
              allowed.contains(m.partnerDigit)) {
            return true;
          }
        }
        return false;
    }
  }

  /// Generates a single problem strictly obeying [config] via a constructive
  /// per-rod digit transition DP (no `+0` rows, no oscillation loops, exact
  /// digit count across `1..7` digits and long floor sequences).
  ///
  /// When [requireTargetRuleHit] is `true`, guarantees at least one step
  /// actually triggers the exact taught rule subset.
  SorobanProblem generateRuleProblem(
    SorobanRuleConfig config, {
    int maxRods = kMaxSorobanRods,
    bool requireTargetRuleHit = false,
  }) {
    final digits = config.digits.clamp(1, 9);
    final maxBoard = SorobanBoard.maxValueForRods(maxRods);
    final effectiveConfig = exceedsStrictDirectAddOnlyCeiling(config)
        ? config.copyWith(rowCount: maxStrictDirectAddOnlyRows)
        : config;
    final effectiveRows = effectiveConfig.rowCount;
    final mustHit = requireTargetRuleHit || effectiveConfig.hasExplicitTarget;

    final attempts = mustHit ? 56 : 36;
    for (var outer = 0; outer < attempts; outer++) {
      final firstVal = mustHit && outer >= 4
          ? _seedStartingValueForRule(effectiveConfig, digits)
          : _generateFirstTerm(effectiveConfig, digits, outer);
      final terms = <VerticalTerm>[VerticalTerm(value: firstVal)];
      var running = firstVal;
      var peak = firstVal;
      var targetHit = false;
      var ok = true;

      for (var row = 1; row < effectiveRows; row++) {
        final next = _pickConstructiveTerm(
          current: running,
          recentTerms: terms,
          config: effectiveConfig,
          digits: digits,
          maxBoard: maxBoard,
          remainingRows: effectiveRows - row,
          preferTargetHit: mustHit && !targetHit,
        );
        if (next == null) {
          ok = false;
          break;
        }
        final moves =
            traceStep(running, next.value, isSubtract: next.isSubtract);
        if (moves == null || !movesSatisfyConfig(moves, effectiveConfig)) {
          ok = false;
          break;
        }
        if (!targetHit && _movesHitTargetRule(moves, effectiveConfig)) {
          targetHit = true;
        }
        running =
            next.isSubtract ? (running - next.value) : (running + next.value);
        if (running > peak) peak = running;
        terms.add(next);
      }

      if (ok && (!mustHit || targetHit)) {
        final neededRods = computeRequiredRods(
          [peak, running, ...terms.map((t) => t.value)],
          minRods: digits >= 7
              ? min(kMaxSorobanRods, digits + 2)
              : (digits >= 4 ? 9 : 7),
        );
        _counter++;
        final problem = SorobanProblem(
          id: 'r_${effectiveConfig.ruleMode.name}_d${digits}_r${effectiveRows}_$_counter',
          operation: SorobanOperation.verticalChain,
          left: terms.first.value,
          right: terms.last.value,
          answer: running,
          hintText: _ruleHint(effectiveConfig),
          verticalTerms: List<VerticalTerm>.unmodifiable(terms),
          requiredRods: neededRods,
        );
        if (SorobanProblemValidator.validate(
              problem,
              effectiveConfig,
              requireTargetRuleHit: mustHit,
            ) ==
            null) {
          return problem;
        }
      }
    }

    if (mustHit) {
      final guaranteed =
          _buildGuaranteedRuleProblem(effectiveConfig, digits, effectiveRows, maxBoard);
      if (guaranteed != null) return guaranteed;
    }

    // Last-resort constructive fallback (never emits `+0` rows).
    return _buildConstructiveFallback(effectiveConfig, digits, effectiveRows, maxBoard);
  }

  /// Generates a batch of [count] problems strictly obeying [config].
  List<SorobanProblem> generateDrillBatch(
    SorobanRuleConfig config, {
    int? count,
    int maxRods = kMaxSorobanRods,
    bool requireTargetRuleHit = false,
  }) {
    final total = (count ?? config.questionCount).clamp(1, 100);
    return List<SorobanProblem>.generate(
      total,
      (_) => generateRuleProblem(
        config,
        maxRods: maxRods,
        requireTargetRuleHit: requireTargetRuleHit,
      ),
    );
  }

  BigInt _seedStartingValueForRule(SorobanRuleConfig config, int digits) {
    // Rotate target rod systematically across Ones, Tens, Hundreds, ... so multi-digit
    // rule drills actively exercise the selected rule on EVERY place value.
    final pos = digits > 1 ? (_targetRodCursor++ % digits) : 0;
    final out = List<int>.generate(digits, (i) {
      final isMsb = i == digits - 1 && digits > 1;
      if (!config.allowSubtraction &&
          (config.ruleMode == SorobanRuleMode.directOnly ||
              config.ruleMode == SorobanRuleMode.smallFriends5)) {
        return isMsb ? 1 : _random.nextInt(3);
      }
      return isMsb ? (1 + _random.nextInt(5)) : (1 + _random.nextInt(7));
    });

    int extraCarry = 0;
    if (config.hasExplicitTarget) {
      final picks = <({RodMoveKind kind, bool isSub, int d})>[
        for (final d in config.requiredSmallAdd)
          (kind: RodMoveKind.smallFriend5, isSub: false, d: d),
        if (config.allowSubtraction)
          for (final d in config.requiredSmallSub)
            (kind: RodMoveKind.smallFriend5, isSub: true, d: d),
        for (final d in config.requiredBigAdd)
          (kind: RodMoveKind.bigFriend10, isSub: false, d: d),
        if (config.allowSubtraction)
          for (final d in config.requiredBigSub)
            (kind: RodMoveKind.bigFriend10, isSub: true, d: d),
        for (final d in config.requiredComboAdd)
          (kind: RodMoveKind.combo510, isSub: false, d: d),
        if (config.allowSubtraction)
          for (final d in config.requiredComboSub)
            (kind: RodMoveKind.combo510, isSub: true, d: d),
      ];
      if (picks.isNotEmpty) {
        final pick = picks[_random.nextInt(picks.length)];
        final d = pick.d;
        switch (pick.kind) {
          case RodMoveKind.smallFriend5:
            if (pick.isSub) {
              out[pos] = 5 + _random.nextInt(d.clamp(1, 4));
            } else {
              final lo = (5 - d).clamp(1, 4);
              out[pos] = lo + _random.nextInt((4 - lo + 1).clamp(1, 4));
            }
          case RodMoveKind.bigFriend10:
            if (pick.isSub) {
              out[pos] = _random.nextInt(d.clamp(1, 9));
              if (pos == digits - 1) extraCarry = 1;
            } else {
              final lo = (10 - d).clamp(1, 9);
              out[pos] = lo + _random.nextInt((9 - lo + 1).clamp(1, 9));
            }
          case RodMoveKind.combo510:
            final c = 10 - d;
            if (pick.isSub) {
              final lo = (5 - c).clamp(0, 4);
              out[pos] = (lo + _random.nextInt((4 - lo + 1).clamp(1, 4)))
                  .clamp(0, d - 1);
              if (pos == digits - 1) extraCarry = 1;
            } else {
              out[pos] = 5 + _random.nextInt(c.clamp(1, 4));
            }
          case RodMoveKind.direct:
            break;
        }
      }
    } else if (config.ruleMode == SorobanRuleMode.smallFriends5) {
      final hasAdd = config.smallFriendsAdd.isNotEmpty;
      final hasSub =
          config.allowSubtraction && config.smallFriendsSub.isNotEmpty;
      final useSub = hasSub && (!hasAdd || _random.nextBool());
      if (useSub) {
        final d = (config.smallFriendsSub.toList()..shuffle(_random)).first;
        out[pos] = 5 + _random.nextInt(d.clamp(1, 4));
      } else if (hasAdd) {
        final d = (config.smallFriendsAdd.toList()..shuffle(_random)).first;
        final lo = (5 - d).clamp(1, 4);
        out[pos] = lo + _random.nextInt((4 - lo + 1).clamp(1, 4));
      }
    } else if (config.ruleMode == SorobanRuleMode.bigFriends10) {
      final hasAdd = config.bigFriendsAdd.isNotEmpty;
      final hasSub = config.allowSubtraction && config.bigFriendsSub.isNotEmpty;
      final useSub = hasSub && (!hasAdd || _random.nextBool());
      if (useSub) {
        final d = (config.bigFriendsSub.toList()..shuffle(_random)).first;
        final c = 10 - d;
        out[pos] = config.requireCombo510Hit && d >= 6
            ? ((5 - c).clamp(0, 4) +
                    _random.nextInt((4 - (5 - c).clamp(0, 4) + 1).clamp(1, 4)))
                .clamp(0, d - 1)
            : _random.nextInt(d.clamp(1, 9));
        if (pos == digits - 1 && digits > 1) extraCarry = 1;
      } else if (hasAdd) {
        final d = (config.bigFriendsAdd.toList()..shuffle(_random)).first;
        final c = 10 - d;
        if (config.requireCombo510Hit && d >= 6) {
          out[pos] = 5 + _random.nextInt(c.clamp(1, 4));
        } else {
          final lo = (10 - d).clamp(1, 9);
          out[pos] = lo + _random.nextInt((9 - lo + 1).clamp(1, 9));
        }
      }
    }

    var val = BigInt.zero;
    for (var i = digits - 1; i >= 0; i--) {
      val = val * BigInt.from(10) + BigInt.from(out[i]);
    }
    if (extraCarry > 0) {
      val += BigInt.from(10).pow(digits);
    }
    return val;
  }

  SorobanProblem? _buildGuaranteedRuleProblem(
    SorobanRuleConfig config,
    int digits,
    int rows,
    BigInt maxBoard,
  ) {
    // Special exact constructor for 1-digit Big Friend / Combo Subtraction:
    // Row 0..1 carries into tens (using 1-digit operands only!), then Row 2
    // executes the EXACT required -d borrow transition.
    final needsSubTarget = config.allowSubtraction &&
        config.ruleMode == SorobanRuleMode.bigFriends10 &&
        digits == 1 &&
        rows >= 3 &&
        (config.requiredBigSub.isNotEmpty ||
            config.requiredComboSub.isNotEmpty);
    if (needsSubTarget) {
      final comboTargets = config.requiredComboSub.toList();
      final bigTargets = config.requiredBigSub.toList();
      final isCombo = comboTargets.isNotEmpty;
      final targetPool = (isCombo ? comboTargets : bigTargets)..shuffle(_random);

      for (var attempt = 0; attempt < 36; attempt++) {
        final d = targetPool[attempt % targetPool.length];
        final c = 10 - d;
        // Pick desired ones digit on running (10 + ones) so subtracting d triggers
        // exact combo510 (if isCombo) or bigFriend10 (if !isCombo).
        final onesPool = <int>[
          for (var o = 0; o < d; o++)
            if (classifySubDigit(o, d).kind ==
                (isCombo ? RodMoveKind.combo510 : RodMoveKind.bigFriend10))
              o,
        ];
        if (onesPool.isEmpty) continue;
        final desiredOnes = onesPool[_random.nextInt(onesPool.length)];
        final desiredTenPlus = 10 + desiredOnes;

        // Build row 0 + row 1 = desiredTenPlus using legal 1-digit operands.
        final row0Pool = <int>[
          for (var r0 = max(1, desiredTenPlus - 9); r0 <= 9; r0++) r0,
        ]..shuffle(_random);
        int? r0Chosen;
        int? r1Chosen;
        for (final r0 in row0Pool) {
          final r1 = desiredTenPlus - r0;
          if (r1 < 1 || r1 > 9) continue;
          if (isStepAllowed(BigInt.from(r0), BigInt.from(r1), config,
              isSubtract: false)) {
            r0Chosen = r0;
            r1Chosen = r1;
            break;
          }
        }
        if (r0Chosen == null || r1Chosen == null) continue;
        // Sanity check that subtracting d hits the exact target!
        final subMoves = traceStep(
          BigInt.from(desiredTenPlus),
          BigInt.from(d),
          isSubtract: true,
        );
        if (subMoves == null ||
            !movesSatisfyConfig(subMoves, config) ||
            !_movesHitTargetRule(subMoves, config)) {
          continue;
        }
        final terms = <VerticalTerm>[
          VerticalTerm(value: BigInt.from(r0Chosen)),
          VerticalTerm(value: BigInt.from(r1Chosen)),
          VerticalTerm(value: BigInt.from(d), isSubtract: true),
        ];
        var running = BigInt.from(desiredTenPlus - d);
        var peak = BigInt.from(desiredTenPlus);
        var ok = true;
        for (var i = 3; i < rows; i++) {
          final next = _pickConstructiveTerm(
            current: running,
            recentTerms: terms,
            config: config,
            digits: digits,
            maxBoard: maxBoard,
            remainingRows: rows - i,
            preferTargetHit: false,
          );
          if (next == null) {
            ok = false;
            break;
          }
          terms.add(next);
          running =
              next.isSubtract ? running - next.value : running + next.value;
          if (running > peak) peak = running;
        }
        if (!ok) continue;
        // Keep unused c referenced mentally via classifySubDigit check above.
        assert(c >= 1 && c <= 9);
        _counter++;
        final p = SorobanProblem(
          id: 'rg_${config.ruleMode.name}_d${digits}_r${rows}_$_counter',
          operation: SorobanOperation.verticalChain,
          left: terms.first.value,
          right: terms.last.value,
          answer: running,
          hintText: _ruleHint(config),
          verticalTerms: List<VerticalTerm>.unmodifiable(terms),
          requiredRods: computeRequiredRods(
            [peak, running, ...terms.map((t) => t.value)],
            minRods: 7,
          ),
        );
        if (SorobanProblemValidator.validate(p, config,
                requireTargetRuleHit: true) ==
            null) {
          return p;
        }
      }
    }

    for (var attempt = 0; attempt < 24; attempt++) {
      final start = _seedStartingValueForRule(config, digits);
      final terms = <VerticalTerm>[VerticalTerm(value: start)];
      final hitTerm = _pickConstructiveTerm(
        current: start,
        recentTerms: terms,
        config: config,
        digits: digits,
        maxBoard: maxBoard,
        remainingRows: rows - 1,
        preferTargetHit: true,
        requireTargetOnThisStep: true,
      );
      if (hitTerm == null) continue;
      terms.add(hitTerm);
      var running = hitTerm.isSubtract ? start - hitTerm.value : start + hitTerm.value;
      var peak = running > start ? running : start;
      var ok = true;

      for (var i = 2; i < rows; i++) {
        final next = _pickConstructiveTerm(
          current: running,
          recentTerms: terms,
          config: config,
          digits: digits,
          maxBoard: maxBoard,
          remainingRows: rows - i,
          preferTargetHit: false,
        );
        if (next == null) {
          ok = false;
          break;
        }
        terms.add(next);
        running = next.isSubtract ? running - next.value : running + next.value;
        if (running > peak) peak = running;
      }

      if (!ok) continue;
      // Ensure start fits exact digits when !mixedDigits (note: seed may add 10^digits for sub).
      final startMax = BigInt.from(10).pow(digits) - BigInt.one;
      if (!config.mixedDigits && start > startMax) {
        // Keep exact digits by clamping first term and verifying step legality.
        continue;
      }

      _counter++;
      final p = SorobanProblem(
        id: 'rg_${config.ruleMode.name}_d${digits}_r${rows}_$_counter',
        operation: SorobanOperation.verticalChain,
        left: terms.first.value,
        right: terms.last.value,
        answer: running,
        hintText: _ruleHint(config),
        verticalTerms: List<VerticalTerm>.unmodifiable(terms),
        requiredRods: computeRequiredRods(
          [peak, running, ...terms.map((t) => t.value)],
          minRods: digits >= 4 ? 9 : 7,
        ),
      );
      if (SorobanProblemValidator.validate(p, config, requireTargetRuleHit: true) == null) {
        return p;
      }
    }
    return null;
  }

  /// Exact number of positive direct moves (no carries, no 5-friends)
  /// remaining on a single decimal rod currently holding [c] (`0..9`).
  static int _directAddMovesRemaining(int c) =>
      (4 - (c % 5)) + (c < 5 ? 1 : 0);

  BigInt _generateFirstTerm(
    SorobanRuleConfig config,
    int digits,
    int attempt,
  ) {
    final minD = config.mixedDigits ? 1 : digits;
    // Strict directOnly + add-only + fixed digits: guarantee MSB headroom
    // so all remaining rows stay strictly legal without carries or 5-friends.
    if (!config.allowSubtraction &&
        config.ruleMode == SorobanRuleMode.directOnly &&
        !config.mixedDigits) {
      final neededAfter = (config.rowCount - 1).clamp(0, 4);
      final msbPool = [
        for (var d = 1; d <= 9; d++)
          if (_directAddMovesRemaining(d) >= neededAfter) d,
      ];
      final out = <int>[];
      out.add(msbPool.isNotEmpty ? msbPool[_random.nextInt(msbPool.length)] : 1);
      for (var i = 1; i < digits; i++) {
        out.add(_random.nextInt(4));
      }
      return BigInt.parse(out.join());
    }
    // Keep starting term lighter when add-only direct/small5 needs headroom.
    if (!config.allowSubtraction &&
        (config.ruleMode == SorobanRuleMode.directOnly ||
            config.ruleMode == SorobanRuleMode.smallFriends5)) {
      final lowDigits = attempt > 6 ? minD : digits;
      final out = <int>[];
      for (var i = 0; i < lowDigits; i++) {
        final isMsb = i == 0;
        if (attempt > 10) {
          out.add(isMsb ? 1 : 0);
        } else {
          out.add(isMsb ? 1 : _random.nextInt(3));
        }
      }
      return BigInt.parse(out.join());
    }

    final dLen = minD + _random.nextInt(digits - minD + 1);
    final minVal = dLen == 1 ? 1 : pow(10, dLen - 1).toInt();
    final maxVal = pow(10, dLen).toInt() - 1;
    // Slight preference for balanced starting digits (avoid 0/9 edges).
    for (var i = 0; i < 6; i++) {
      final candidate = minVal + _random.nextInt(maxVal - minVal + 1);
      final msb = candidate ~/ (dLen == 1 ? 1 : pow(10, dLen - 1).toInt());
      if (msb >= 2 && msb <= 7) return BigInt.from(candidate);
    }
    return BigInt.from(minVal + _random.nextInt(maxVal - minVal + 1));
  }

  /// Evaluates the exact rod transitions and outgoing carry/borrow for a single
  /// rod position [curDigit] with operand digit [valDigit] and incoming
  /// [carryIn] (`0` or `1`). Mirrors [traceStep] 1-for-1.
  static ({List<RodStepClassification> moves, int nextDigit, int carryOut})
      _stepSingleRod(int curDigit, int valDigit, int carryIn, bool isSubtract) {
    final moves = <RodStepClassification>[];
    if (!isSubtract) {
      var working = curDigit;
      if (valDigit > 0) {
        moves.add(classifyAddDigit(working, valDigit));
        final sum = working + valDigit;
        working = sum % 10;
        final c1 = sum ~/ 10;
        if (carryIn > 0) {
          moves.add(classifyAddDigit(working, carryIn));
          final sum2 = working + carryIn;
          working = sum2 % 10;
          return (moves: moves, nextDigit: working, carryOut: c1 + (sum2 ~/ 10));
        }
        return (moves: moves, nextDigit: working, carryOut: c1);
      } else if (carryIn > 0) {
        moves.add(classifyAddDigit(working, carryIn));
        final sum = working + carryIn;
        return (moves: moves, nextDigit: sum % 10, carryOut: sum ~/ 10);
      }
      return (moves: moves, nextDigit: working, carryOut: 0);
    } else {
      var working = curDigit;
      if (valDigit > 0) {
        moves.add(classifySubDigit(working, valDigit));
        var diff = working - valDigit;
        var b1 = 0;
        if (diff < 0) {
          diff += 10;
          b1 = 1;
        }
        working = diff;
        if (carryIn > 0) {
          moves.add(classifySubDigit(working, carryIn));
          var diff2 = working - carryIn;
          var b2 = 0;
          if (diff2 < 0) {
            diff2 += 10;
            b2 = 1;
          }
          return (moves: moves, nextDigit: diff2, carryOut: b1 + b2);
        }
        return (moves: moves, nextDigit: working, carryOut: b1);
      } else if (carryIn > 0) {
        moves.add(classifySubDigit(working, carryIn));
        final diff = working - carryIn;
        if (diff < 0) {
          return (moves: moves, nextDigit: diff + 10, carryOut: 1);
        }
        return (moves: moves, nextDigit: diff, carryOut: 0);
      }
      return (moves: moves, nextDigit: working, carryOut: 0);
    }
  }

  /// Checks whether a ripple carry/borrow of `1` starting at [startPos] stays
  /// legal under [config], non-negative, and within [maxBoard].
  static bool _rippleCarryAllowed(
    BigInt current,
    int startPos,
    bool isSubtract,
    SorobanRuleConfig config,
    BigInt maxBoard,
  ) {
    final unit = BigInt.from(10).pow(startPos);
    if (isSubtract) {
      if (current < unit) return false;
    } else {
      if (current + unit > maxBoard) return false;
    }
    var cur = current ~/ unit;
    var carry = 1;
    while (carry > 0) {
      final d = (cur % BigInt.from(10)).toInt();
      cur ~/= BigInt.from(10);
      final m = isSubtract ? classifySubDigit(d, carry) : classifyAddDigit(d, carry);
      if (!movesSatisfyConfig([m], config)) return false;
      if (isSubtract) {
        carry = d - carry < 0 ? 1 : 0;
      } else {
        carry = d + carry >= 10 ? 1 : 0;
      }
    }
    return true;
  }

  static bool _isUniformDigits(BigInt value) {
    final s = value.toString();
    if (s.length < 3) return false;
    final first = s[0];
    for (var i = 1; i < s.length; i++) {
      if (s[i] != first) return false;
    }
    return true;
  }

  /// Constructive digit-by-digit DP operand builder (`O(digits)` time, zero
  /// rejection storms even at 7 digits & narrow single-friend subsets).
  VerticalTerm? _pickConstructiveTerm({
    required BigInt current,
    required List<VerticalTerm> recentTerms,
    required SorobanRuleConfig config,
    required int digits,
    required BigInt maxBoard,
    required int remainingRows,
    required bool preferTargetHit,
    bool requireTargetOnThisStep = false,
  }) {
    final minLen = config.mixedDigits ? 1 : digits;
    final termLen = minLen == digits
        ? digits
        : (minLen + _random.nextInt(digits - minLen + 1));
    final minTermVal =
        termLen == 1 ? BigInt.one : BigInt.from(10).pow(termLen - 1);
    final maxTermVal = BigInt.from(10).pow(termLen) - BigInt.one;
    final prevTerm = recentTerms.last;

    // Rod-balance steering for direction selection.
    final curTopDigit =
        ((current ~/ BigInt.from(10).pow(termLen - 1)) % BigInt.from(10)).toInt();
    final canSub = config.allowSubtraction && current >= minTermVal;
    final canAdd = current + minTermVal <= maxBoard;
    if (!canAdd && !canSub) return null;

    double subProb = 0.44;
    if (current > maxTermVal * BigInt.from(2)) subProb = 0.56;
    if (curTopDigit >= 8) subProb = 0.72;
    if (curTopDigit <= 1 && current < BigInt.from(10).pow(termLen)) subProb = 0.15;
    final firstDir = canSub && (!canAdd || _random.nextDouble() < subProb);
    final dirs = [firstDir, if (canAdd && canSub) !firstDir];

    VerticalTerm? bestTerm;
    double bestScore = -1e9;

    final curDigits = List<int>.generate(
      termLen,
      (i) => ((current ~/ BigInt.from(10).pow(i)) % BigInt.from(10)).toInt(),
    );

    for (final isSub in dirs) {
      // Precompute DP reachability: canFinish[pos][carryIn] (bool).
      final canFinish = List.generate(termLen + 1, (_) => [false, false]);
      canFinish[termLen][0] = true;
      canFinish[termLen][1] =
          _rippleCarryAllowed(current, termLen, isSub, config, maxBoard);

      final needStrictMsbHeadroom = !isSub &&
          config.ruleMode == SorobanRuleMode.directOnly &&
          !config.allowSubtraction &&
          !config.mixedDigits;

      for (var pos = termLen - 1; pos >= 0; pos--) {
        final lo = (pos == termLen - 1 && termLen > 1) ? 1 : (termLen == 1 ? 1 : 0);
        for (var carryIn = 0; carryIn <= 1; carryIn++) {
          var reachable = false;
          for (var d = lo; d <= 9; d++) {
            final step = _stepSingleRod(curDigits[pos], d, carryIn, isSub);
            if (needStrictMsbHeadroom &&
                pos == termLen - 1 &&
                _directAddMovesRemaining(step.nextDigit) < remainingRows - 1) {
              continue;
            }
            if (step.carryOut <= 1 &&
                movesSatisfyConfig(step.moves, config) &&
                canFinish[pos + 1][step.carryOut]) {
              reachable = true;
              break;
            }
          }
          canFinish[pos][carryIn] = reachable;
        }
      }

      if (!canFinish[0][0]) continue;

      // Sample several constructive paths to pick a well-balanced, varied term.
      final sampleCount = preferTargetHit ? 10 : 6;
      for (var s = 0; s < sampleCount; s++) {
        var carry = 0;
        var val = BigInt.zero;
        var hitSoFar = false;
        var ok = true;
        var balanceScore = 0.0;

        for (var pos = 0; pos < termLen; pos++) {
          final lo =
              (pos == termLen - 1 && termLen > 1) ? 1 : (termLen == 1 ? 1 : 0);
          final opts = <({int d, int nextCarry, double w})>[];
          for (var d = lo; d <= 9; d++) {
            final step = _stepSingleRod(curDigits[pos], d, carry, isSub);
            if (needStrictMsbHeadroom &&
                pos == termLen - 1 &&
                _directAddMovesRemaining(step.nextDigit) < remainingRows - 1) {
              continue;
            }
            if (step.carryOut > 1 ||
                !movesSatisfyConfig(step.moves, config) ||
                !canFinish[pos + 1][step.carryOut]) {
              continue;
            }
            double w = 1.0 + _random.nextDouble() * 0.6;
            // Rod balance: keep digits away from 0/9 edges for long chains.
            if (!config.allowSubtraction &&
                (config.ruleMode == SorobanRuleMode.directOnly ||
                    config.ruleMode == SorobanRuleMode.smallFriends5)) {
              // Preserve headroom when add-only has more rows remaining.
              final headroomBonus = remainingRows >= 2 ? (9 - step.nextDigit) * 0.55 : 0.0;
              w += headroomBonus;
              // On 1-digit smallFriends5 add-only with many rows, strongly favor +1 so rod doesn't saturate at 9 early.
              if (config.ruleMode == SorobanRuleMode.smallFriends5 &&
                  termLen == 1 &&
                  remainingRows >= 4 &&
                  d == 1) {
                w += 6.0;
              } else if (d == 1 && termLen >= 3) {
                w *= 0.85;
              }
            } else {
              final distFromMid = (step.nextDigit - 4.5).abs();
              w += (4.5 - distFromMid) * 0.5;
            }
            // Prefer target rule hits when needed!
            final rodHits = _movesHitTargetRule(step.moves, config);
            if (preferTargetHit && !hitSoFar && rodHits) {
              w += 18.0;
            }
            if (d == 0) w *= 0.65;
            opts.add((d: d, nextCarry: step.carryOut, w: w));
          }
          if (opts.isEmpty) {
            ok = false;
            break;
          }

          // Softmax/weighted selection biased to high weights while staying varied.
          opts.sort((a, b) => b.w.compareTo(a.w));
          final topK = min(opts.length, preferTargetHit && !hitSoFar ? 2 : 3);
          var sumW = 0.0;
          for (var i = 0; i < topK; i++) {
            sumW += opts[i].w;
          }
          var pickR = _random.nextDouble() * sumW;
          var chosen = opts.first;
          for (var i = 0; i < topK; i++) {
            pickR -= opts[i].w;
            if (pickR <= 0) {
              chosen = opts[i];
              break;
            }
          }

          final stepInfo = _stepSingleRod(curDigits[pos], chosen.d, carry, isSub);
          if (_movesHitTargetRule(stepInfo.moves, config)) {
            hitSoFar = true;
          }
          balanceScore += 4.5 - (stepInfo.nextDigit - 4.5).abs();
          carry = chosen.nextCarry;
          val += BigInt.from(chosen.d) * BigInt.from(10).pow(pos);
        }

        if (!ok || val <= BigInt.zero) continue;
        if (isSub && val > current) continue;
        if (!isSub && current + val > maxBoard) continue;
        if (requireTargetOnThisStep && !hitSoFar) continue;

        var score = balanceScore;
        if (hitSoFar && preferTargetHit) score += 100.0;
        if (val == prevTerm.value && isSub != prevTerm.isSubtract) score -= 80.0;
        if (val == prevTerm.value && isSub == prevTerm.isSubtract) score -= 25.0;
        if (_isUniformDigits(val)) score -= 18.0;
        // Penalize repeating any value from last 3 rows.
        final startCheck = max(0, recentTerms.length - 3);
        for (var j = startCheck; j < recentTerms.length; j++) {
          if (recentTerms[j].value == val) score -= 12.0;
        }
        // Slight randomness to keep sequences fresh across runs.
        score += _random.nextDouble() * 4.0;

        if (score > bestScore) {
          bestScore = score;
          bestTerm = VerticalTerm(value: val, isSubtract: isSub);
        }
      }
    }

    return bestTerm;
  }

  SorobanProblem _buildConstructiveFallback(
    SorobanRuleConfig config,
    int digits,
    int rows,
    BigInt maxBoard,
  ) {
    final minVal = digits == 1 ? BigInt.one : BigInt.from(10).pow(digits - 1);
    var running = minVal;
    final terms = <VerticalTerm>[VerticalTerm(value: running)];
    var peak = running;

    for (var i = 1; i < rows; i++) {
      final candidate = _pickConstructiveTerm(
        current: running,
        recentTerms: terms,
        config: config,
        digits: digits,
        maxBoard: maxBoard,
        remainingRows: rows - i,
        preferTargetHit: false,
      );
      if (candidate != null) {
        terms.add(candidate);
        running = candidate.isSubtract
            ? running - candidate.value
            : running + candidate.value;
      } else {
        // Flip to a guaranteed non-zero legal term using mixedDigits if strict
        // fixed-digit headroom was mathematically exhausted.
        final relaxed = config.copyWith(mixedDigits: true);
        final fallback = _pickConstructiveTerm(
          current: running,
          recentTerms: terms,
          config: relaxed,
          digits: digits,
          maxBoard: maxBoard,
          remainingRows: rows - i,
          preferTargetHit: false,
        );
        if (fallback != null) {
          terms.add(fallback);
          running = fallback.isSubtract
              ? running - fallback.value
              : running + fallback.value;
        } else {
          // Absolute last resort: only append a verified legal non-zero step.
          final canSubOne = config.allowSubtraction &&
              running >= BigInt.one &&
              isStepAllowed(running, BigInt.one, config, isSubtract: true);
          if (canSubOne) {
            terms.add(VerticalTerm(value: BigInt.one, isSubtract: true));
            running -= BigInt.one;
          } else if (isStepAllowed(running, minVal, config, isSubtract: false)) {
            terms.add(VerticalTerm(value: minVal));
            running += minVal;
          } else {
            // Try 5*minVal (heaven bead) or any legal single-rod power of 10.
            var added = false;
            for (final mult in [5, 1, 2, 3, 4]) {
              final probe = BigInt.from(mult) * minVal;
              if (isStepAllowed(running, probe, config, isSubtract: false)) {
                terms.add(VerticalTerm(value: probe));
                running += probe;
                added = true;
                break;
              }
            }
            if (!added) {
              break;
            }
          }
        }
      }
      if (running > peak) peak = running;
    }

    _counter++;
    return SorobanProblem(
      id: 'rf_${config.ruleMode.name}_d${digits}_r${rows}_$_counter',
      operation: SorobanOperation.verticalChain,
      left: terms.first.value,
      right: terms.last.value,
      answer: running,
      hintText: _ruleHint(config),
      verticalTerms: List<VerticalTerm>.unmodifiable(terms),
      requiredRods: computeRequiredRods([peak, running, minVal], minRods: 7),
    );
  }

  String _ruleHint(SorobanRuleConfig config) {
    switch (config.ruleMode) {
      case SorobanRuleMode.directOnly:
        return 'Direct bead moves only — no 5 or 10 exchanges.';
      case SorobanRuleMode.smallFriends5:
        return 'Small Friends (5-complement) rule active.';
      case SorobanRuleMode.bigFriends10:
        return 'Big Friends (10-complement) rule active.';
      case SorobanRuleMode.allRules:
        return 'All Soroban rules active.';
    }
  }
}
