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

/// High-contrast Flash Anzan digit color presets.
enum FlashColorPreset {
  neonGreen,
  crispWhite,
  warmGold,
}

/// Answer input mode for Flash Anzan.
enum FlashInputMode {
  keypad,
  soroban,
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
    int? rowCount,
    int? questionCount,
  }) =>
      SorobanRuleConfig(
        digits: (digits ?? this.digits).clamp(1, 7),
        mixedDigits: mixedDigits ?? this.mixedDigits,
        allowSubtraction: allowSubtraction ?? this.allowSubtraction,
        ruleMode: ruleMode ?? this.ruleMode,
        smallFriendsAdd: smallFriendsAdd ?? smallFriends ?? this.smallFriendsAdd,
        smallFriendsSub: smallFriendsSub ?? smallFriends ?? this.smallFriendsSub,
        bigFriendsAdd: bigFriendsAdd ?? bigFriends ?? this.bigFriendsAdd,
        bigFriendsSub: bigFriendsSub ?? bigFriends ?? this.bigFriendsSub,
        includeCombo510: includeCombo510 ?? this.includeCombo510,
        requireCombo510Hit: requireCombo510Hit ?? this.requireCombo510Hit,
        rowCount: (rowCount ?? this.rowCount).clamp(2, 30),
        questionCount: (questionCount ?? this.questionCount).clamp(1, 50),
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
      digits: ((json['digits'] as num?)?.toInt() ?? 1).clamp(1, 7),
      mixedDigits: (json['mixedDigits'] as bool?) ?? false,
      allowSubtraction: (json['allowSubtraction'] as bool?) ?? true,
      ruleMode: mode,
      smallFriendsAdd: safeSmallEmpty ? defaultSmall : smallAdd,
      smallFriendsSub: safeSmallEmpty ? defaultSmall : smallSub,
      bigFriendsAdd: safeBigEmpty ? defaultBig : bigAdd,
      bigFriendsSub: safeBigEmpty ? defaultBig : bigSub,
      includeCombo510: (json['includeCombo510'] as bool?) ?? true,
      requireCombo510Hit: (json['requireCombo510Hit'] as bool?) ?? false,
      rowCount: ((json['rowCount'] as num?)?.toInt() ?? 5).clamp(2, 30),
      questionCount: ((json['questionCount'] as num?)?.toInt() ?? 10).clamp(1, 50),
    );
  }
}

/// Persisted Flash Anzan session settings.
class FlashSessionConfig {
  const FlashSessionConfig({
    this.ruleConfig = const SorobanRuleConfig(
      digits: 1,
      rowCount: 5,
      questionCount: 10,
      ruleMode: SorobanRuleMode.directOnly,
    ),
    this.speedMs = 1000,
    this.endlessSession = true,
    this.inputMode = FlashInputMode.keypad,
    this.colorPreset = FlashColorPreset.neonGreen,
    this.antiConfusion = true,
    this.tickSound = true,
  });

  final SorobanRuleConfig ruleConfig;

  /// Display interval per number in milliseconds (`150..3000`).
  final int speedMs;

  /// When `true`, user continues Next Flash endlessly until pressing Done.
  final bool endlessSession;

  final FlashInputMode inputMode;
  final FlashColorPreset colorPreset;

  /// Adds blank gap frame + gentle tint pulse on consecutive identical numbers.
  final bool antiConfusion;

  final bool tickSound;

  FlashSessionConfig copyWith({
    SorobanRuleConfig? ruleConfig,
    int? speedMs,
    bool? endlessSession,
    FlashInputMode? inputMode,
    FlashColorPreset? colorPreset,
    bool? antiConfusion,
    bool? tickSound,
  }) =>
      FlashSessionConfig(
        ruleConfig: ruleConfig ?? this.ruleConfig,
        speedMs: (speedMs ?? this.speedMs).clamp(150, 3000),
        endlessSession: endlessSession ?? this.endlessSession,
        inputMode: inputMode ?? this.inputMode,
        colorPreset: colorPreset ?? this.colorPreset,
        antiConfusion: antiConfusion ?? this.antiConfusion,
        tickSound: tickSound ?? this.tickSound,
      );

  Map<String, dynamic> toJson() => {
        'ruleConfig': ruleConfig.toJson(),
        'speedMs': speedMs,
        'endlessSession': endlessSession,
        'inputMode': inputMode.name,
        'colorPreset': colorPreset.name,
        'antiConfusion': antiConfusion,
        'tickSound': tickSound,
      };

  factory FlashSessionConfig.fromJson(Map<String, dynamic> json) {
    final ruleJson = json['ruleConfig'];
    final rule = ruleJson is Map<String, dynamic>
        ? SorobanRuleConfig.fromJson(ruleJson)
        : const SorobanRuleConfig(
            digits: 1,
            rowCount: 5,
            questionCount: 10,
            ruleMode: SorobanRuleMode.directOnly,
          );
    final inputName = json['inputMode'] as String?;
    final colorName = json['colorPreset'] as String?;
    return FlashSessionConfig(
      ruleConfig: rule,
      speedMs: ((json['speedMs'] as num?)?.toInt() ?? 1000).clamp(150, 3000),
      endlessSession: (json['endlessSession'] as bool?) ?? true,
      inputMode: FlashInputMode.values.firstWhere(
        (e) => e.name == inputName,
        orElse: () => FlashInputMode.keypad,
      ),
      colorPreset: FlashColorPreset.values.firstWhere(
        (e) => e.name == colorName,
        orElse: () => FlashColorPreset.neonGreen,
      ),
      antiConfusion: (json['antiConfusion'] as bool?) ?? true,
      tickSound: (json['tickSound'] as bool?) ?? true,
    );
  }
}

/// Deterministic, zero-leak Japanese Soroban rule classifier & generator.
class SorobanRuleEngine {
  SorobanRuleEngine([Random? random]) : _random = random ?? Random();

  final Random _random;
  int _counter = 0;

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
  /// the rule mode & subset configured in [config].
  static bool problemHitsTargetRule(
    SorobanProblem problem,
    SorobanRuleConfig config,
  ) {
    if (config.ruleMode == SorobanRuleMode.directOnly ||
        config.ruleMode == SorobanRuleMode.allRules) {
      return true;
    }
    var running = BigInt.zero;
    for (var i = 0; i < problem.verticalTerms.length; i++) {
      final t = problem.verticalTerms[i];
      if (i > 0) {
        final moves = traceStep(running, t.value, isSubtract: t.isSubtract);
        if (moves != null) {
          for (final m in moves) {
            if (config.ruleMode == SorobanRuleMode.smallFriends5 &&
                m.kind == RodMoveKind.smallFriend5) {
              final allowed = m.isSubtract
                  ? config.smallFriendsSub
                  : config.smallFriendsAdd;
              if (allowed.contains(m.partnerDigit)) return true;
            }
            if (config.ruleMode == SorobanRuleMode.bigFriends10) {
              final allowed = m.isSubtract
                  ? config.bigFriendsSub
                  : config.bigFriendsAdd;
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
          }
        }
      }
      running = t.isSubtract ? running - t.value : running + t.value;
    }
    return false;
  }

  /// Generates a single problem strictly obeying [config].
  ///
  /// When [requireTargetRuleHit] is `true`, guarantees at least one step
  /// actually triggers the selected rule subset (used across all 110 lessons).
  SorobanProblem generateRuleProblem(
    SorobanRuleConfig config, {
    int maxRods = kMaxSorobanRods,
    bool requireTargetRuleHit = false,
  }) {
    final rows = config.rowCount.clamp(2, 30);
    final digits = config.digits.clamp(1, 7);
    final maxBoard = SorobanBoard.maxValueForRods(maxRods);

    // Retry whole chain cleanly if add-only direct/small5 saturates early
    // or if requireTargetRuleHit wants a real rule transition.
    final attempts = requireTargetRuleHit ? 48 : 32;
    for (var outer = 0; outer < attempts; outer++) {
      final firstVal = requireTargetRuleHit && outer >= 6
          ? _seedStartingValueForRule(config, digits)
          : _generateFirstTerm(config, digits, outer);
      final terms = <VerticalTerm>[VerticalTerm(value: firstVal)];
      var running = firstVal;
      var peak = firstVal;
      var ok = true;

      for (var row = 1; row < rows; row++) {
        final next = _pickNextTerm(
          current: running,
          prevTerm: terms.last,
          config: config,
          digits: digits,
          maxBoard: maxBoard,
          remainingRows: rows - row,
        );
        if (next == null) {
          ok = false;
          break;
        }
        running =
            next.isSubtract ? (running - next.value) : (running + next.value);
        if (running > peak) peak = running;
        terms.add(next);
      }

      if (ok) {
        final neededRods = computeRequiredRods(
          [peak, running, ...terms.map((t) => t.value)],
          minRods: digits >= 4 ? 9 : 7,
        );
        _counter++;
        final problem = SorobanProblem(
          id: 'r_${config.ruleMode.name}_d${digits}_r${rows}_$_counter',
          operation: SorobanOperation.verticalChain,
          left: terms.first.value,
          right: terms.last.value,
          answer: running,
          hintText: _ruleHint(config),
          verticalTerms: List<VerticalTerm>.unmodifiable(terms),
          requiredRods: neededRods,
        );
        if (!requireTargetRuleHit || problemHitsTargetRule(problem, config)) {
          return problem;
        }
      }
    }

    if (requireTargetRuleHit) {
      final guaranteed = _buildGuaranteedRuleProblem(config, digits, rows);
      if (guaranteed != null) return guaranteed;
    }

    // Ultra-rare fallback for extreme add-only saturation: safe alternating 0-leak chain.
    return _buildSafeFallback(config, digits, rows);
  }

  /// Generates a batch of [count] problems strictly obeying [config].
  List<SorobanProblem> generateDrillBatch(
    SorobanRuleConfig config, {
    int? count,
    int maxRods = kMaxSorobanRods,
    bool requireTargetRuleHit = false,
  }) {
    final total = (count ?? config.questionCount).clamp(1, 50);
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
    final pos = digits > 1 ? _random.nextInt(digits) : 0;
    final scale = BigInt.from(10).pow(pos);
    if (config.ruleMode == SorobanRuleMode.smallFriends5) {
      final hasAdd = config.smallFriendsAdd.isNotEmpty;
      final hasSub = config.allowSubtraction && config.smallFriendsSub.isNotEmpty;
      final useSub = hasSub && (!hasAdd || _random.nextBool());
      if (useSub) {
        final d = (config.smallFriendsSub.toList()..shuffle(_random)).first;
        // cur in [5 .. 5 + d - 1] so subtracting d MUST break the 5 bead.
        final base = 5 + _random.nextInt(d.clamp(1, 4));
        return BigInt.from(base) * scale;
      } else if (hasAdd) {
        final d = (config.smallFriendsAdd.toList()..shuffle(_random)).first;
        // cur in [5 - d .. 4] so adding d MUST use +5 - (5 - d).
        final lo = (5 - d).clamp(1, 4);
        final base = lo + _random.nextInt((4 - lo + 1).clamp(1, 4));
        return BigInt.from(base) * scale;
      }
    }
    if (config.ruleMode == SorobanRuleMode.bigFriends10) {
      final hasAdd = config.bigFriendsAdd.isNotEmpty;
      final hasSub = config.allowSubtraction && config.bigFriendsSub.isNotEmpty;
      final useSub = hasSub && (!hasAdd || _random.nextBool());
      if (useSub) {
        final d = (config.bigFriendsSub.toList()..shuffle(_random)).first;
        final c = 10 - d;
        final ones = config.requireCombo510Hit && d >= 6
            ? ((5 - c).clamp(0, 4) + _random.nextInt((4 - (5 - c).clamp(0, 4) + 1).clamp(1, 4)))
                .clamp(0, d - 1)
            : _random.nextInt(d.clamp(1, 9));
        return (BigInt.from(10) + BigInt.from(ones)) * scale;
      } else if (hasAdd) {
        final d = (config.bigFriendsAdd.toList()..shuffle(_random)).first;
        final c = 10 - d;
        if (config.requireCombo510Hit && d >= 6) {
          // cur in [5 .. 5 + c - 1] so +d MUST use combo +10 - 5 + (5 - c).
          final base = 5 + _random.nextInt(c.clamp(1, 4));
          return BigInt.from(base) * scale;
        }
        final lo = (10 - d).clamp(1, 9);
        final base = lo + _random.nextInt((9 - lo + 1).clamp(1, 9));
        return BigInt.from(base) * scale;
      }
    }
    return _generateFirstTerm(config, digits, 0);
  }

  SorobanProblem? _buildGuaranteedRuleProblem(
    SorobanRuleConfig config,
    int digits,
    int rows,
  ) {
    final desiredSub = config.allowSubtraction &&
        ((config.ruleMode == SorobanRuleMode.smallFriends5 &&
                config.smallFriendsSub.isNotEmpty &&
                config.smallFriendsAdd.isEmpty) ||
            (config.ruleMode == SorobanRuleMode.bigFriends10 &&
                config.bigFriendsSub.isNotEmpty &&
                (config.bigFriendsAdd.isEmpty || _random.nextBool())));

    final pos = 0;
    final scale = BigInt.from(10).pow(pos);
    int? partner;
    BigInt start;
    bool hitIsSub = desiredSub;

    if (config.ruleMode == SorobanRuleMode.smallFriends5) {
      final addPool = config.smallFriendsAdd.toList()..shuffle(_random);
      final subPool = config.smallFriendsSub.toList()..shuffle(_random);
      if (config.allowSubtraction && subPool.isNotEmpty && (addPool.isEmpty || _random.nextBool())) {
        hitIsSub = true;
        partner = subPool.first;
        start = BigInt.from(5 + _random.nextInt(partner.clamp(1, 4))) * scale;
      } else if (addPool.isNotEmpty) {
        hitIsSub = false;
        partner = addPool.first;
        final lo = (5 - partner).clamp(1, 4);
        start = BigInt.from(lo + _random.nextInt(4 - lo + 1)) * scale;
      } else {
        return null;
      }
    } else if (config.ruleMode == SorobanRuleMode.bigFriends10) {
      final addPool = (config.requireCombo510Hit
              ? config.bigFriendsAdd.where((e) => e >= 6).toList()
              : config.bigFriendsAdd.toList())
            ..shuffle(_random);
      final subPool = (config.requireCombo510Hit
              ? config.bigFriendsSub.where((e) => e >= 6).toList()
              : config.bigFriendsSub.toList())
            ..shuffle(_random);
      if (config.allowSubtraction && subPool.isNotEmpty && (addPool.isEmpty || _random.nextBool())) {
        hitIsSub = true;
        partner = subPool.first;
        final c = 10 - partner;
        final ones = config.requireCombo510Hit
            ? (5 - c).clamp(0, 4)
            : _random.nextInt(partner.clamp(1, 9));
        start = BigInt.from(10 + ones) * scale;
      } else if (addPool.isNotEmpty) {
        hitIsSub = false;
        partner = addPool.first;
        final c = 10 - partner;
        final ones = config.requireCombo510Hit
            ? 5 + _random.nextInt(c.clamp(1, 4))
            : c + _random.nextInt((9 - c + 1).clamp(1, 9));
        start = BigInt.from(ones) * scale;
      } else {
        return null;
      }
    } else {
      return null;
    }

    final hitVal = BigInt.from(partner) * scale;
    final terms = <VerticalTerm>[
      VerticalTerm(value: start),
      VerticalTerm(value: hitVal, isSubtract: hitIsSub),
    ];
    var running = hitIsSub ? start - hitVal : start + hitVal;
    var peak = max(start.toInt(), running.toInt());

    // Fill remaining rows safely with direct non-leaking steps.
    final maxBoard = SorobanBoard.maxValueForRods(kMaxSorobanRods);
    for (var i = 2; i < rows; i++) {
      final next = _pickNextTerm(
        current: running,
        prevTerm: terms.last,
        config: config,
        digits: digits,
        maxBoard: maxBoard,
        remainingRows: rows - i,
      );
      if (next != null) {
        terms.add(next);
        running = next.isSubtract ? running - next.value : running + next.value;
      } else {
        final zeroSafe = BigInt.from(5) * scale;
        if (isStepAllowed(running, zeroSafe, config, isSubtract: false)) {
          terms.add(VerticalTerm(value: zeroSafe));
          running += zeroSafe;
        } else if (config.allowSubtraction &&
            running >= BigInt.one &&
            isStepAllowed(running, BigInt.one, config, isSubtract: true)) {
          terms.add(VerticalTerm(value: BigInt.one, isSubtract: true));
          running -= BigInt.one;
        } else {
          terms.add(VerticalTerm(value: BigInt.zero));
        }
      }
      if (running.toInt() > peak) peak = running.toInt();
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
        [BigInt.from(peak), running, ...terms.map((t) => t.value)],
        minRods: digits >= 4 ? 9 : 7,
      ),
    );
    return problemHitsTargetRule(p, config) ? p : null;
  }

  BigInt _generateFirstTerm(
    SorobanRuleConfig config,
    int digits,
    int attempt,
  ) {
    final minD = config.mixedDigits ? 1 : digits;
    // Keep starting term lighter when add-only direct/small5 needs headroom.
    if (!config.allowSubtraction &&
        (config.ruleMode == SorobanRuleMode.directOnly ||
            config.ruleMode == SorobanRuleMode.smallFriends5)) {
      final lowDigits = attempt > 4 ? minD : digits;
      final sb = StringBuffer();
      for (var i = 0; i < lowDigits; i++) {
        sb.write(attempt > 8 ? '1' : (i == 0 ? 1 + _random.nextInt(1) : _random.nextInt(2)));
      }
      return BigInt.parse(sb.toString());
    }

    final dLen = minD + _random.nextInt(digits - minD + 1);
    final minVal = dLen == 1 ? 1 : pow(10, dLen - 1).toInt();
    final maxVal = pow(10, dLen).toInt() - 1;
    return BigInt.from(minVal + _random.nextInt(maxVal - minVal + 1));
  }

  VerticalTerm? _pickNextTerm({
    required BigInt current,
    required VerticalTerm prevTerm,
    required SorobanRuleConfig config,
    required int digits,
    required BigInt maxBoard,
    required int remainingRows,
  }) {
    if (config.ruleMode == SorobanRuleMode.directOnly) {
      return _pickConstructiveDirectTerm(
        current,
        prevTerm,
        config,
        digits,
        remainingRows: remainingRows,
      );
    }

    VerticalTerm? fallbackAllowed;
    const maxTries = 90;
    for (var i = 0; i < maxTries; i++) {
      final isSub = config.allowSubtraction &&
          current > BigInt.zero &&
          _random.nextDouble() < 0.40;
      final val = _randomOperand(config, digits, current, isSub: isSub);
      if (val == null || val <= BigInt.zero) continue;
      if (!isSub && current + val > maxBoard) continue;
      if (isSub && val > current) continue;
      // Avoid immediate trivial `+x` followed by `−x` cancellation.
      if (isSub != prevTerm.isSubtract && val == prevTerm.value) continue;

      final moves = traceStep(current, val, isSubtract: isSub);
      if (moves == null || !movesSatisfyConfig(moves, config)) continue;

      final candidate = VerticalTerm(value: val, isSubtract: isSub);
      // Strongly prefer terms that actually trigger the selected rule!
      final hitsTarget = _hitsTargetRule(moves, config);
      if (hitsTarget || config.ruleMode == SorobanRuleMode.allRules) {
        return candidate;
      }
      fallbackAllowed ??= candidate;
    }

    // Also try constructing a targeted small-friend/big-friend term directly
    // when random sampling missed on narrow subsets (e.g. only +4 or only +9).
    final targeted = _tryBuildTargetedRuleTerm(current, prevTerm, config, digits, maxBoard);
    return targeted ?? fallbackAllowed;
  }

  /// Fast exact constructor for `directOnly` (avoids retries/saturation).
  VerticalTerm? _pickConstructiveDirectTerm(
    BigInt current,
    VerticalTerm prevTerm,
    SorobanRuleConfig config,
    int digits, {
    required int remainingRows,
  }) {
    final minLen = config.mixedDigits ? 1 : digits;
    final len = minLen + _random.nextInt(digits - minLen + 1);
    final curDigits = List<int>.generate(
      max(len, current.toString().length),
      (i) => ((current ~/ BigInt.from(10).pow(i)) % BigInt.from(10)).toInt(),
    );

    // When add-only needs headroom for many rows, pick minimal direct increments.
    if (!config.allowSubtraction && remainingRows >= 2) {
      var value = BigInt.zero;
      var nonZeroFound = false;
      for (var i = len - 1; i >= 0; i--) {
        final c = curDigits[i];
        final eRoom = 4 - (c % 5);
        final hRoom = c < 5 ? 1 : 0;
        int chosen = 0;
        if (eRoom > 0) {
          chosen = 1;
          nonZeroFound = true;
        } else if (hRoom > 0 && remainingRows == 1) {
          chosen = 5;
          nonZeroFound = true;
        } else if (hRoom > 0 && len > 1 && i == len - 1) {
          chosen = 5;
          nonZeroFound = true;
        }
        value = value * BigInt.from(10) + BigInt.from(chosen);
      }
      if (!nonZeroFound) {
        // Use the heaven bead (5) if available so we still move forward directly.
        for (var i = len - 1; i >= 0; i--) {
          final c = curDigits[i];
          if (c < 5) {
            value = BigInt.from(5) * BigInt.from(10).pow(i);
            nonZeroFound = true;
            break;
          }
        }
      }
      if (nonZeroFound &&
          value > BigInt.zero &&
          isStepAllowed(current, value, config, isSubtract: false)) {
        return VerticalTerm(value: value, isSubtract: false);
      }
    }

    for (var attempt = 0; attempt < 24; attempt++) {
      final trySub = config.allowSubtraction &&
          current > BigInt.zero &&
          _random.nextDouble() < 0.44;
      final outDigits = List<int>.filled(len, 0);
      var possible = true;

      for (var i = 0; i < len; i++) {
        final c = curDigits[i];
        final isMsp = i == len - 1 && len > 1;
        final candidates = <int>[];
        for (var d = (isMsp ? 1 : 0); d <= 9; d++) {
          final m = trySub ? classifySubDigit(c, d) : classifyAddDigit(c, d);
          if (m.kind == RodMoveKind.direct) candidates.add(d);
        }
        if (candidates.isEmpty) {
          possible = false;
          break;
        }
        // Prefer non-zero digits on 1-digit problems.
        final nonZero = candidates.where((d) => d > 0).toList();
        final pool = (len == 1 && nonZero.isNotEmpty)
            ? nonZero
            : (isMsp && nonZero.isNotEmpty ? nonZero : candidates);
        outDigits[i] = pool[_random.nextInt(pool.length)];
      }

      if (!possible) continue;
      var value = BigInt.zero;
      for (var i = len - 1; i >= 0; i--) {
        value = value * BigInt.from(10) + BigInt.from(outDigits[i]);
      }
      if (value <= BigInt.zero) continue;
      if (trySub && value > current) continue;
      if (trySub != prevTerm.isSubtract && value == prevTerm.value) continue;
      if (!isStepAllowed(current, value, config, isSubtract: trySub)) continue;
      return VerticalTerm(value: value, isSubtract: trySub);
    }

    // Second pass: flip direction if preferred direction had no direct move.
    final altSub = !config.allowSubtraction ? false : true;
    for (final trySub in [false, altSub]) {
      if (trySub && !config.allowSubtraction) continue;
      var value = BigInt.zero;
      var nonZeroFound = false;
      for (var i = digits - 1; i >= 0; i--) {
        final c = ((current ~/ BigInt.from(10).pow(i)) % BigInt.from(10)).toInt();
        final cands = <int>[];
        for (var d = 1; d <= 9; d++) {
          final m = trySub ? classifySubDigit(c, d) : classifyAddDigit(c, d);
          if (m.kind == RodMoveKind.direct) cands.add(d);
        }
        if (cands.isNotEmpty) {
          final picked = cands[_random.nextInt(cands.length)];
          value = value * BigInt.from(10) + BigInt.from(picked);
          nonZeroFound = true;
        } else {
          value = value * BigInt.from(10);
        }
      }
      if (nonZeroFound &&
          value > BigInt.zero &&
          (!trySub || value <= current) &&
          isStepAllowed(current, value, config, isSubtract: trySub)) {
        return VerticalTerm(value: value, isSubtract: trySub);
      }
    }
    return null;
  }

  VerticalTerm? _tryBuildTargetedRuleTerm(
    BigInt current,
    VerticalTerm prevTerm,
    SorobanRuleConfig config,
    int digits,
    BigInt maxBoard,
  ) {
    final isSmall = config.ruleMode == SorobanRuleMode.smallFriends5;
    final desiredKind =
        isSmall ? RodMoveKind.smallFriend5 : RodMoveKind.bigFriend10;

    final dirs = config.allowSubtraction ? [false, true] : [false];
    dirs.shuffle(_random);

    for (final isSub in dirs) {
      final targetPartners = isSmall
          ? (isSub ? config.smallFriendsSub : config.smallFriendsAdd)
          : (isSub ? config.bigFriendsSub : config.bigFriendsAdd);
      if (targetPartners.isEmpty) continue;
      final partners = targetPartners.toList()..shuffle(_random);
      for (final p in partners) {
        for (var pos = 0; pos < digits; pos++) {
          final val = BigInt.from(p) * BigInt.from(10).pow(pos);
          if (val <= BigInt.zero) continue;
          if (!isSub && current + val > maxBoard) continue;
          if (isSub && val > current) continue;
          if (isSub != prevTerm.isSubtract && val == prevTerm.value) continue;
          final moves = traceStep(current, val, isSubtract: isSub);
          if (moves == null || !movesSatisfyConfig(moves, config)) continue;
          if (moves.any((m) =>
              m.kind == desiredKind ||
              (desiredKind == RodMoveKind.bigFriend10 &&
                  config.includeCombo510 &&
                  m.kind == RodMoveKind.combo510))) {
            return VerticalTerm(value: val, isSubtract: isSub);
          }
        }
      }
    }
    return null;
  }

  BigInt? _randomOperand(
    SorobanRuleConfig config,
    int digits,
    BigInt current, {
    required bool isSub,
  }) {
    final minLen = config.mixedDigits ? 1 : digits;
    final dLen = minLen + _random.nextInt(digits - minLen + 1);
    final minVal = dLen == 1 ? 1 : pow(10, dLen - 1).toInt();
    var maxVal = pow(10, dLen).toInt() - 1;
    if (isSub) {
      final curInt = current.toInt();
      if (curInt < minVal) return null;
      maxVal = min(maxVal, curInt);
    }
    if (maxVal < minVal) return null;
    return BigInt.from(minVal + _random.nextInt(maxVal - minVal + 1));
  }

  bool _hitsTargetRule(
    List<RodStepClassification> moves,
    SorobanRuleConfig config,
  ) {
    switch (config.ruleMode) {
      case SorobanRuleMode.directOnly:
      case SorobanRuleMode.allRules:
        return true;
      case SorobanRuleMode.smallFriends5:
        return moves.any((m) => m.kind == RodMoveKind.smallFriend5);
      case SorobanRuleMode.bigFriends10:
        if (config.requireCombo510Hit) {
          return moves.any((m) => m.kind == RodMoveKind.combo510);
        }
        return moves.any((m) =>
            m.kind == RodMoveKind.bigFriend10 ||
            (config.includeCombo510 && m.kind == RodMoveKind.combo510));
    }
  }

  SorobanProblem _buildSafeFallback(
    SorobanRuleConfig config,
    int digits,
    int rows,
  ) {
    final base = BigInt.from(digits == 1 ? 1 : pow(10, digits - 1).toInt());
    final terms = <VerticalTerm>[VerticalTerm(value: base)];
    var running = base;
    for (var i = 1; i < rows; i++) {
      final isSub = config.allowSubtraction && running >= base && i.isOdd;
      if (isStepAllowed(running, base, config, isSubtract: isSub)) {
        terms.add(VerticalTerm(value: base, isSubtract: isSub));
        running = isSub ? running - base : running + base;
      } else {
        // Guaranteed zero-leak step (5-bead if available, otherwise 0) when
        // add-only direct mode hits theoretical single-rod capacity.
        final five = BigInt.from(5) * base;
        if (isStepAllowed(running, five, config, isSubtract: false)) {
          terms.add(VerticalTerm(value: five));
          running += five;
        } else {
          terms.add(VerticalTerm(value: BigInt.zero));
        }
      }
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
      requiredRods: computeRequiredRods([running, base], minRods: 7),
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
