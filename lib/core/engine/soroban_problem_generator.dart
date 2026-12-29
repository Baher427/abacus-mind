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
  });

  final String id;
  final SorobanOperation operation;
  final BigInt left;
  final BigInt right;
  final BigInt answer;
  final String hintText;

  /// Stacked rows displayed vertically in the landscape Question Rail.
  final List<VerticalTerm> verticalTerms;

  /// Fixed rod count guaranteed to hold every intermediate sum & final answer.
  final int requiredRods;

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
