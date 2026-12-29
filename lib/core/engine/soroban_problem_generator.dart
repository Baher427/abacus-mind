import 'dart:math';

import 'soroban_board.dart';

/// Difficulty tiers matching Simple Soroban challenge modes.
enum Difficulty { easy, medium, hard }

extension DifficultyX on Difficulty {
  String get label {
    switch (this) {
      case Difficulty.easy:
        return 'Easy';
      case Difficulty.medium:
        return 'Medium';
      case Difficulty.hard:
        return 'Hard';
    }
  }
}

/// One row inside a vertically stacked arithmetic problem (Mitorizan / Anzan).
class VerticalTerm {
  const VerticalTerm({
    required this.value,
    this.isSubtract = false,
    this.operatorSymbol,
  });

  final BigInt value;
  final bool isSubtract;

  /// Optional explicit operator (e.g. `×`, `÷`) for binary non-add/sub problems.
  final String? operatorSymbol;

  String get signLabel =>
      operatorSymbol ?? (isSubtract ? '−' : '+');
}

/// A generated arithmetic challenge problem with exact integer answer,
/// vertical row representation (`2..15` rows), and guaranteed adequate rod count.
class SorobanProblem {
  const SorobanProblem({
    required this.id,
    required this.operation,
    required this.left,
    required this.right,
    required this.answer,
    required this.hintText,
    required this.verticalTerms,
    required this.requiredRods,
    this.decimalPlaces = 0,
  });

  final String id;
  final SorobanOperation operation;
  final BigInt left;
  final BigInt right;
  final BigInt answer;
  final String hintText;

  /// Number of decimal digits represented on the rightmost Soroban rods (`0` = integer).
  final int decimalPlaces;

  /// Stacked rows displayed vertically in the landscape Question Rail.
  final List<VerticalTerm> verticalTerms;

  /// Fixed rod count guaranteed to hold every intermediate sum & final answer.
  final int requiredRods;

  /// Formatted answer inserting `.` when [decimalPlaces] > 0.
  String get formattedAnswer {
    if (decimalPlaces <= 0) return SorobanBoard.formatBigInt(answer);
    final raw = answer.abs().toString().padLeft(decimalPlaces + 1, '0');
    final split = raw.length - decimalPlaces;
    final intPart = raw.substring(0, split);
    final fracPart = raw.substring(split);
    final sign = answer.isNegative ? '−' : '';
    return '$sign$intPart.$fracPart';
  }

  /// Cumulative running totals after entering each row `0..n-1` on the Soroban
  /// (for additive/subtractive vertical chains). Empty for `×`/`÷` problems.
  List<BigInt> get runningTotals {
    if (verticalTerms.any((t) => t.operatorSymbol != null)) return const [];
    var acc = BigInt.zero;
    final totals = <BigInt>[];
    for (final term in verticalTerms) {
      acc = term.isSubtract ? (acc - term.value) : (acc + term.value);
      totals.add(acc);
    }
    return totals;
  }

  String get displayExpression {
    if (operation == SorobanOperation.verticalChain) {
      return verticalTerms
          .asMap()
          .entries
          .map((e) => e.key == 0
              ? SorobanBoard.formatBigInt(e.value.value)
              : '${e.value.signLabel} ${SorobanBoard.formatBigInt(e.value.value)}')
          .join(' ');
    }
    return '${SorobanBoard.formatBigInt(left)} ${operation.symbol} ${SorobanBoard.formatBigInt(right)}';
  }
}

/// Persisted custom digit-count configuration for Multiplication (`1..5 × 1..5`)
/// and Division (`1..6 ÷ 1..5`, optional terminating decimals).
class MultDivConfig {
  const MultDivConfig({
    this.multFirstDigits = 2,
    this.multSecondDigits = 1,
    this.divDividendDigits = 3,
    this.divDivisorDigits = 1,
    this.divAllowDecimals = false,
  });

  final int multFirstDigits;
  final int multSecondDigits;
  final int divDividendDigits;
  final int divDivisorDigits;
  final bool divAllowDecimals;

  MultDivConfig copyWith({
    int? multFirstDigits,
    int? multSecondDigits,
    int? divDividendDigits,
    int? divDivisorDigits,
    bool? divAllowDecimals,
  }) {
    final safeDivisor = (divDivisorDigits ?? this.divDivisorDigits).clamp(1, 5);
    final rawDividend =
        (divDividendDigits ?? this.divDividendDigits).clamp(1, 6);
    return MultDivConfig(
      multFirstDigits: (multFirstDigits ?? this.multFirstDigits).clamp(1, 5),
      multSecondDigits: (multSecondDigits ?? this.multSecondDigits).clamp(1, 5),
      divDividendDigits: max(rawDividend, safeDivisor),
      divDivisorDigits: safeDivisor,
      divAllowDecimals: divAllowDecimals ?? this.divAllowDecimals,
    );
  }

  Map<String, dynamic> toJson() => {
        'multFirstDigits': multFirstDigits,
        'multSecondDigits': multSecondDigits,
        'divDividendDigits': divDividendDigits,
        'divDivisorDigits': divDivisorDigits,
        'divAllowDecimals': divAllowDecimals,
      };

  factory MultDivConfig.fromJson(Map<String, dynamic> json) =>
      const MultDivConfig().copyWith(
        multFirstDigits: (json['multFirstDigits'] as num?)?.toInt() ?? 2,
        multSecondDigits: (json['multSecondDigits'] as num?)?.toInt() ?? 1,
        divDividendDigits: (json['divDividendDigits'] as num?)?.toInt() ?? 3,
        divDivisorDigits: (json['divDivisorDigits'] as num?)?.toInt() ?? 1,
        divAllowDecimals: (json['divAllowDecimals'] as bool?) ?? false,
      );
}

/// Computes the minimum safe fixed rod count for a set of operands and peak answer.
int computeRequiredRods(Iterable<BigInt> values, {int minRods = 7}) {
  var maxDigits = 1;
  for (final v in values) {
    final len = v.abs().toString().length;
    if (len > maxDigits) maxDigits = len;
  }
  return max(minRods, maxDigits + 1).clamp(kMinSorobanRods, kMaxSorobanRods);
}

/// Generates mathematically valid problems guaranteed to fit on the board.
/// Supports stacked vertical columns (Mitorizan) from 2 up to 15 rows.
class SorobanProblemGenerator {
  SorobanProblemGenerator([Random? random]) : _random = random ?? Random();

  final Random _random;
  int _counter = 0;

  /// Generates a single problem for [operation], [difficulty], and optional [rowCount].
  SorobanProblem generate({
    required SorobanOperation operation,
    required Difficulty difficulty,
    int rowCount = 2,
    int rodCount = kMaxSorobanRods,
  }) {
    final safeRows = rowCount.clamp(2, 15);
    final resolvedOp = operation == SorobanOperation.mixed
        ? _pickMixedOperation()
        : operation;
    final maxBoardValue = SorobanBoard.maxValueForRods(rodCount);

    late final BigInt left;
    late final BigInt right;
    late final BigInt answer;
    late final String hint;
    late final List<VerticalTerm> terms;
    late final int neededRods;

    if (resolvedOp == SorobanOperation.verticalChain ||
        ((resolvedOp == SorobanOperation.addition ||
                resolvedOp == SorobanOperation.subtraction) &&
            safeRows > 2)) {
      return generateVerticalChain(
        rowCount: safeRows,
        difficulty: difficulty,
        allowSubtraction: resolvedOp != SorobanOperation.addition,
        rodCount: rodCount,
      );
    }

    switch (resolvedOp) {
      case SorobanOperation.addition:
        final range = _addSubRange(difficulty);
        left = BigInt.from(_nextInt(range.$1, range.$2));
        right = BigInt.from(_nextInt(range.$1, range.$2));
        answer = left + right;
        hint = _buildAddHint(left, right);
        terms = [
          VerticalTerm(value: left),
          VerticalTerm(value: right),
        ];
        neededRods = computeRequiredRods([left, right, answer]);
      case SorobanOperation.subtraction:
        final range = _addSubRange(difficulty);
        final a = _nextInt(range.$1, range.$2);
        final b = _nextInt(range.$1, range.$2);
        left = BigInt.from(max(a, b));
        right = BigInt.from(min(a, b));
        answer = left - right;
        hint = _buildSubHint(left, right);
        terms = [
          VerticalTerm(value: left),
          VerticalTerm(value: right, isSubtract: true),
        ];
        neededRods = computeRequiredRods([left, right, answer]);
      case SorobanOperation.multiplication1Digit:
        final (lMin, lMax) = switch (difficulty) {
          Difficulty.easy => (2, 9),
          Difficulty.medium => (12, 99),
          Difficulty.hard => (105, 999),
        };
        left = BigInt.from(_nextInt(lMin, lMax));
        right = BigInt.from(_nextInt(2, 9));
        answer = left * right;
        hint =
            'Multiply each place value of $left by $right from left to right and accumulate.';
        terms = [
          VerticalTerm(value: left),
          VerticalTerm(value: right, operatorSymbol: '×'),
        ];
        neededRods = computeRequiredRods([left, right, answer]);
      case SorobanOperation.multiplication2Digit:
        final (lMin, lMax, rMin, rMax) = switch (difficulty) {
          Difficulty.easy => (11, 25, 11, 19),
          Difficulty.medium => (15, 65, 12, 45),
          Difficulty.hard => (25, 99, 18, 99),
        };
        left = BigInt.from(_nextInt(lMin, lMax));
        right = BigInt.from(_nextInt(rMin, rMax));
        answer = left * right;
        hint =
            'Split $right into tens (${(right ~/ BigInt.from(10)) * BigInt.from(10)}) and ones (${right % BigInt.from(10)}), then add partial products.';
        terms = [
          VerticalTerm(value: left),
          VerticalTerm(value: right, operatorSymbol: '×'),
        ];
        neededRods = computeRequiredRods([left, right, answer]);
      case SorobanOperation.division:
        final (qMin, qMax, dMin, dMax) = switch (difficulty) {
          Difficulty.easy => (2, 9, 2, 9),
          Difficulty.medium => (5, 25, 2, 9),
          Difficulty.hard => (12, 89, 3, 19),
        };
        final quotient = BigInt.from(_nextInt(qMin, qMax));
        right = BigInt.from(_nextInt(dMin, dMax));
        left = quotient * right;
        answer = quotient;
        hint = 'Find how many times $right fits into $left without remainder.';
        terms = [
          VerticalTerm(value: left),
          VerticalTerm(value: right, operatorSymbol: '÷'),
        ];
        neededRods = computeRequiredRods([left, right, answer]);
      case SorobanOperation.verticalChain:
      case SorobanOperation.mixed:
        throw StateError('Should have been resolved.');
    }

    if (answer > maxBoardValue) {
      return generate(
        operation: operation,
        difficulty: Difficulty.easy,
        rowCount: safeRows,
        rodCount: rodCount,
      );
    }

    _counter++;
    return SorobanProblem(
      id: 'p_${resolvedOp.name}_${difficulty.name}_$_counter',
      operation: resolvedOp,
      left: left,
      right: right,
      answer: answer,
      hintText: hint,
      verticalTerms: terms,
      requiredRods: neededRods,
    );
  }

  /// Generates a Mitorizan-style vertical column addition/subtraction problem
  /// with `rowCount` (`2..15`) rows. Every intermediate running total is
  /// strictly non-negative and fits inside [rodCount].
  SorobanProblem generateVerticalChain({
    required int rowCount,
    required Difficulty difficulty,
    bool allowSubtraction = true,
    int rodCount = kMaxSorobanRods,
  }) {
    final rows = rowCount.clamp(2, 15);
    final (minVal, maxVal) = switch (difficulty) {
      Difficulty.easy => (1, 9),
      Difficulty.medium => (10, 99),
      Difficulty.hard => (100, 999),
    };
    final maxAllowed = SorobanBoard.maxValueForRods(rodCount) ~/ BigInt.from(2);

    var running = BigInt.from(_nextInt(minVal, maxVal));
    var peak = running;
    final terms = <VerticalTerm>[VerticalTerm(value: running)];

    for (var i = 1; i < rows; i++) {
      final trySub = allowSubtraction &&
          running > BigInt.from(minVal) &&
          _random.nextDouble() < 0.36;

      if (trySub) {
        final maxSub = min(maxVal, running.toInt());
        var subVal = BigInt.from(_nextInt(minVal, max(minVal, maxSub)));
        // Avoid trivial immediate `+x` followed by `−x` cancellations.
        if (!terms.last.isSubtract &&
            subVal == terms.last.value &&
            maxSub > minVal) {
          subVal = subVal == BigInt.from(minVal)
              ? subVal + BigInt.one
              : subVal - BigInt.one;
        }
        if (subVal <= running) {
          running -= subVal;
          terms.add(VerticalTerm(value: subVal, isSubtract: true));
          continue;
        }
      }

      var addVal = BigInt.from(_nextInt(minVal, maxVal));
      if (running + addVal > maxAllowed) {
        addVal = BigInt.from(minVal);
      }
      running += addVal;
      if (running > peak) peak = running;
      terms.add(VerticalTerm(value: addVal));
    }

    final requiredRods = computeRequiredRods(
      [peak, running, ...terms.map((t) => t.value)],
      minRods: difficulty == Difficulty.hard ? 9 : 7,
    );

    _counter++;
    return SorobanProblem(
      id: 'p_vchain_${rows}_${difficulty.name}_$_counter',
      operation: SorobanOperation.verticalChain,
      left: terms.first.value,
      right: terms.last.value,
      answer: running,
      hintText:
          'Work top-to-bottom from row 1 to row $rows. Subtract only rows marked with (−).',
      verticalTerms: List<VerticalTerm>.unmodifiable(terms),
      requiredRods: requiredRods,
    );
  }

  /// Generates a custom multiplication problem (`1..5` digits × `1..5` digits).
  SorobanProblem generateCustomMultiplication({
    required int firstDigits,
    required int secondDigits,
    int rodCount = kMaxSorobanRods,
  }) {
    final d1 = firstDigits.clamp(1, 5);
    final d2 = secondDigits.clamp(1, 5);
    final maxBoard = SorobanBoard.maxValueForRods(rodCount);

    BigInt pickDigits(int d) {
      if (d == 1) return BigInt.from(_nextInt(2, 9));
      final lo = BigInt.from(10).pow(d - 1);
      final hi = BigInt.from(10).pow(d) - BigInt.one;
      final span = (hi - lo).toInt();
      return lo + BigInt.from(_random.nextInt(max(1, span + 1)));
    }

    var left = pickDigits(d1);
    var right = pickDigits(d2);
    var answer = left * right;
    // Ensure answer fits inside the 13-rod Soroban cleanly.
    var guard = 0;
    while (answer > maxBoard && guard < 40) {
      guard++;
      left = pickDigits(max(1, d1 - 1));
      right = pickDigits(max(1, d2 - 1));
      answer = left * right;
    }

    final op = d2 == 1
        ? SorobanOperation.multiplication1Digit
        : SorobanOperation.multiplication2Digit;
    final neededRods = computeRequiredRods([left, right, answer], minRods: 7);
    _counter++;
    return SorobanProblem(
      id: 'cmul_${d1}x${d2}_$_counter',
      operation: op,
      left: left,
      right: right,
      answer: answer,
      hintText: '${SorobanBoard.formatBigInt(left)} × ${SorobanBoard.formatBigInt(right)}',
      verticalTerms: [
        VerticalTerm(value: left),
        VerticalTerm(value: right, operatorSymbol: '×'),
      ],
      requiredRods: neededRods,
    );
  }

  /// Generates a custom division problem (`1..6` ÷ `1..5` digits).
  /// When [allowDecimals] is `false`, answers are always exact integers.
  /// When [allowDecimals] is `true`, answers have clean terminating `1` or `2`
  /// decimal places (e.g. `12.5`, `3.75`), never infinite repeating decimals.
  SorobanProblem generateCustomDivision({
    required int dividendDigits,
    required int divisorDigits,
    required bool allowDecimals,
    int rodCount = kMaxSorobanRods,
  }) {
    final safeDivisorD = divisorDigits.clamp(1, 5);
    final safeDividendD = max(dividendDigits.clamp(1, 6), safeDivisorD);
    final minDividend = safeDividendD == 1
        ? 2
        : BigInt.from(10).pow(safeDividendD - 1).toInt();
    final maxDividend =
        (BigInt.from(10).pow(safeDividendD) - BigInt.one).toInt();
    final minDivisor = safeDivisorD == 1
        ? 2
        : BigInt.from(10).pow(safeDivisorD - 1).toInt();
    final maxDivisor =
        (BigInt.from(10).pow(safeDivisorD) - BigInt.one).toInt();

    if (!allowDecimals) {
      for (var attempt = 0; attempt < 120; attempt++) {
        final divisor = _nextInt(minDivisor, maxDivisor);
        final qLo = max(2, (minDividend + divisor - 1) ~/ divisor);
        final qHi = maxDividend ~/ divisor;
        if (qLo > qHi) continue;
        final quotient = _nextInt(qLo, qHi);
        final dividend = quotient * divisor;
        final ba = BigInt.from(dividend);
        final bb = BigInt.from(divisor);
        final ans = BigInt.from(quotient);
        _counter++;
        return SorobanProblem(
          id: 'cdiv_${safeDividendD}d${safeDivisorD}_$_counter',
          operation: SorobanOperation.division,
          left: ba,
          right: bb,
          answer: ans,
          decimalPlaces: 0,
          hintText:
              '${SorobanBoard.formatBigInt(ba)} ÷ ${SorobanBoard.formatBigInt(bb)}',
          verticalTerms: [
            VerticalTerm(value: ba),
            VerticalTerm(value: bb, operatorSymbol: '÷'),
          ],
          requiredRods: computeRequiredRods([ba, ans], minRods: 7),
        );
      }
      // Guaranteed exact integer fallback.
      final divisor = minDivisor;
      final quotient = max(2, (minDividend + divisor - 1) ~/ divisor);
      final dividend = quotient * divisor;
      final ba = BigInt.from(dividend);
      final bb = BigInt.from(divisor);
      final ans = BigInt.from(quotient);
      _counter++;
      return SorobanProblem(
        id: 'cdiv_fb_$_counter',
        operation: SorobanOperation.division,
        left: ba,
        right: bb,
        answer: ans,
        decimalPlaces: 0,
        hintText: '$dividend ÷ $divisor',
        verticalTerms: [
          VerticalTerm(value: ba),
          VerticalTerm(value: bb, operatorSymbol: '÷'),
        ],
        requiredRods: computeRequiredRods([ba, ans], minRods: 7),
      );
    }

    // Clean terminating decimal division (1 or 2 decimal places, non-integer).
    const cleanDivisors1 = [2, 4, 5, 8, 10, 20, 25, 40, 50, 100];
    for (var attempt = 0; attempt < 150; attempt++) {
      final places = _random.nextBool() ? 1 : 2;
      final scale = places == 1 ? 10 : 100;
      final matching = cleanDivisors1
          .where((d) => d >= minDivisor && d <= maxDivisor)
          .toList();
      final int divisor = matching.isNotEmpty
          ? matching[_random.nextInt(matching.length)]
          : (minDivisor.isEven ? minDivisor : minDivisor + 1);

      final dividend = _nextInt(minDividend, maxDividend);
      if (dividend % divisor == 0) continue; // want visible decimal part
      final num = dividend * scale;
      if (num % divisor != 0) continue;
      final scaledQ = num ~/ divisor;
      if (scaledQ <= 0) continue;
      // Avoid trailing zeros (e.g. prefer 12.5 with places=1 over 12.50).
      final int finalPlaces;
      final int finalQ;
      if (places == 2 && scaledQ % 10 == 0) {
        finalPlaces = 1;
        finalQ = scaledQ ~/ 10;
      } else {
        finalPlaces = places;
        finalQ = scaledQ;
      }
      final ba = BigInt.from(dividend);
      final bb = BigInt.from(divisor);
      final ans = BigInt.from(finalQ);
      if (computeRequiredRods([ba, ans], minRods: 7) > rodCount) continue;

      _counter++;
      return SorobanProblem(
        id: 'cdivdec_${safeDividendD}d${safeDivisorD}_$_counter',
        operation: SorobanOperation.division,
        left: ba,
        right: bb,
        answer: ans,
        decimalPlaces: finalPlaces,
        hintText:
            '${SorobanBoard.formatBigInt(ba)} ÷ ${SorobanBoard.formatBigInt(bb)}',
        verticalTerms: [
          VerticalTerm(value: ba),
          VerticalTerm(value: bb, operatorSymbol: '÷'),
        ],
        requiredRods: computeRequiredRods([ba, ans], minRods: 7),
      );
    }

    // Guaranteed clean terminating decimal fallback (e.g. dividend / 2 or / 4).
    final fallbackDivisor = safeDivisorD == 1
        ? 2
        : (minDivisor % 2 == 0 ? minDivisor : minDivisor + 1);
    final baseDividend = minDividend % fallbackDivisor == 0
        ? minDividend + (fallbackDivisor ~/ 2)
        : minDividend;
    final places = ((baseDividend * 10) % fallbackDivisor == 0) ? 1 : 2;
    final scale = places == 1 ? 10 : 100;
    final scaledQ = (baseDividend * scale) ~/ fallbackDivisor;
    final ba = BigInt.from(baseDividend);
    final bb = BigInt.from(fallbackDivisor);
    final ans = BigInt.from(scaledQ);
    _counter++;
    return SorobanProblem(
      id: 'cdivdec_fb_$_counter',
      operation: SorobanOperation.division,
      left: ba,
      right: bb,
      answer: ans,
      decimalPlaces: places,
      hintText: '$baseDividend ÷ $fallbackDivisor',
      verticalTerms: [
        VerticalTerm(value: ba),
        VerticalTerm(value: bb, operatorSymbol: '÷'),
      ],
      requiredRods: computeRequiredRods([ba, ans], minRods: 7),
    );
  }

  /// Generates a batch of [count] problems for Challenge Mode sessions.
  List<SorobanProblem> generateBatch({
    required List<SorobanOperation> operations,
    required Difficulty difficulty,
    required int count,
    int rowCount = 2,
    int rodCount = kMaxSorobanRods,
  }) {
    final safeOps = operations.isEmpty
        ? [SorobanOperation.verticalChain]
        : operations;
    return List<SorobanProblem>.generate(count, (_) {
      final op = safeOps[_random.nextInt(safeOps.length)];
      return generate(
        operation: op,
        difficulty: difficulty,
        rowCount: rowCount,
        rodCount: rodCount,
      );
    });
  }

  SorobanOperation _pickMixedOperation() {
    const ops = [
      SorobanOperation.addition,
      SorobanOperation.subtraction,
      SorobanOperation.verticalChain,
      SorobanOperation.multiplication1Digit,
      SorobanOperation.division,
    ];
    return ops[_random.nextInt(ops.length)];
  }

  (int, int) _addSubRange(Difficulty difficulty) {
    switch (difficulty) {
      case Difficulty.easy:
        return (1, 19);
      case Difficulty.medium:
        return (15, 199);
      case Difficulty.hard:
        return (120, 999);
    }
  }

  int _nextInt(int minValue, int maxValue) {
    if (maxValue <= minValue) return minValue;
    return minValue + _random.nextInt(maxValue - minValue + 1);
  }

  String _buildAddHint(BigInt left, BigInt right) {
    final steps = SorobanCalculator.explainAddition(left, right);
    if (steps.length > 1) return steps[1].description;
    return 'Add $right to $left rod by rod.';
  }

  String _buildSubHint(BigInt left, BigInt right) {
    final steps = SorobanCalculator.explainSubtraction(left, right);
    if (steps.length > 1) return steps[1].description;
    return 'Subtract $right from $left rod by rod.';
  }
}
