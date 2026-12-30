import 'soroban_rod.dart';

/// Minimum and maximum supported rod counts on the interactive board.
const int kMinSorobanRods = 5;
const int kMaxSorobanRods = 13;
const int kDefaultSorobanRods = 9;

/// Arithmetic operations supported by the engine and game modes.
enum SorobanOperation {
  addition,
  subtraction,
  verticalChain,
  multiplication1Digit,
  multiplication2Digit,
  division,
  mixed,
}

/// Extension helpers for human-readable labels and symbols.
extension SorobanOperationX on SorobanOperation {
  String get label {
    switch (this) {
      case SorobanOperation.addition:
        return 'Addition';
      case SorobanOperation.subtraction:
        return 'Subtraction';
      case SorobanOperation.verticalChain:
        return 'Vertical Column';
      case SorobanOperation.multiplication1Digit:
        return '1-Digit Mult';
      case SorobanOperation.multiplication2Digit:
        return '2-Digit Mult';
      case SorobanOperation.division:
        return 'Division';
      case SorobanOperation.mixed:
        return 'Mixed';
    }
  }

  String get symbol {
    switch (this) {
      case SorobanOperation.addition:
        return '+';
      case SorobanOperation.subtraction:
        return '−';
      case SorobanOperation.verticalChain:
        return 'Σ';
      case SorobanOperation.multiplication1Digit:
      case SorobanOperation.multiplication2Digit:
        return '×';
      case SorobanOperation.division:
        return '÷';
      case SorobanOperation.mixed:
        return '±×÷';
    }
  }
}

/// Pedagogical classification of a single-rod soroban move.
enum ComplementTechnique {
  initial,
  direct,
  fiveComplement,
  tenComplement,
  mixedComplement,
}

extension ComplementTechniqueX on ComplementTechnique {
  String get label {
    switch (this) {
      case ComplementTechnique.initial:
        return 'Starting Position';
      case ComplementTechnique.direct:
        return 'Direct Move';
      case ComplementTechnique.fiveComplement:
        return '5-Complement (Small Friend)';
      case ComplementTechnique.tenComplement:
        return '10-Complement (Big Friend)';
      case ComplementTechnique.mixedComplement:
        return 'Combined 10 & 5 Complement';
    }
  }
}

/// A single explained step in a left-to-right soroban calculation.
class SorobanStep {
  const SorobanStep({
    required this.rodIndex,
    required this.description,
    required this.technique,
    required this.resultBoard,
  });

  /// Left-based index of the primary rod operated on (`-1` for initial state).
  final int rodIndex;

  /// Human-readable instruction for moving beads.
  final String description;

  /// Complement technique used in this step.
  final ComplementTechnique technique;

  /// Exact board state after applying this step.
  final SorobanBoard resultBoard;
}

/// Immutable representation of a full Japanese Soroban board.
///
/// Rod index `0` is the leftmost (highest place value) rod.
/// Rod index `rodCount - 1` is the rightmost (units / ones) rod.
class SorobanBoard {
  SorobanBoard(List<SorobanRod> rods)
      : rods = List<SorobanRod>.unmodifiable(rods) {
    if (rods.length < kMinSorobanRods || rods.length > kMaxSorobanRods) {
      throw RangeError.range(
        rods.length,
        kMinSorobanRods,
        kMaxSorobanRods,
        'rods.length',
      );
    }
  }

  /// Creates an empty board set to 0 with [rodCount] rods.
  factory SorobanBoard.empty({int rodCount = kDefaultSorobanRods}) {
    _validateRodCount(rodCount);
    return SorobanBoard(List<SorobanRod>.filled(rodCount, const SorobanRod()));
  }

  /// Creates a board displaying [value] on [rodCount] rods.
  ///
  /// Throws [RangeError] if [value] is negative or exceeds `10^rodCount - 1`.
  factory SorobanBoard.fromValue(
    BigInt value, {
    int rodCount = kDefaultSorobanRods,
  }) {
    _validateRodCount(rodCount);
    final max = maxValueForRods(rodCount);
    if (value < BigInt.zero || value > max) {
      throw RangeError(
        'Value $value is out of range for $rodCount rods (0..$max).',
      );
    }
    final rods = List<SorobanRod>.filled(rodCount, const SorobanRod());
    var remaining = value;
    final ten = BigInt.from(10);
    for (var i = rodCount - 1; i >= 0 && remaining > BigInt.zero; i--) {
      final digit = (remaining % ten).toInt();
      rods[i] = SorobanRod.fromDigit(digit);
      remaining = remaining ~/ ten;
    }
    return SorobanBoard(rods);
  }

  /// Convenience factory from a non-negative `int`.
  factory SorobanBoard.fromInt(
    int value, {
    int rodCount = kDefaultSorobanRods,
  }) =>
      SorobanBoard.fromValue(BigInt.from(value), rodCount: rodCount);

  final List<SorobanRod> rods;

  /// Number of vertical rods on the board.
  int get rodCount => rods.length;

  /// Maximum representable non-negative integer (`10^rodCount - 1`).
  BigInt get maxValue => maxValueForRods(rodCount);

  /// Computes the maximum representable value for [rodCount] rods.
  static BigInt maxValueForRods(int rodCount) {
    _validateRodCount(rodCount);
    return BigInt.from(10).pow(rodCount) - BigInt.one;
  }

  /// Computes the exact integer value represented by the entire board.
  BigInt get value {
    var total = BigInt.zero;
    final ten = BigInt.from(10);
    for (final rod in rods) {
      total = total * ten + BigInt.from(rod.digitValue);
    }
    return total;
  }

  /// Decimal power index from the right (`0` for units, `1` for tens, etc.).
  int placeExponent(int rodIndex) {
    _validateRodIndex(rodIndex);
    return rodCount - 1 - rodIndex;
  }

  /// Returns whether [rodIndex] carries a Japanese unit dot marker on the beam.
  ///
  /// Traditional Japanese sorobans mark the units rod and every 3rd rod left
  /// of it (ones, thousands, millions, billions).
  bool hasUnitDot(int rodIndex) {
    _validateRodIndex(rodIndex);
    return (rodCount - 1 - rodIndex) % 3 == 0;
  }

  /// Compact label for the rod place value (`1`, `10`, `100`, `1K`, `1M`, `1B`).
  String placeLabel(int rodIndex) {
    final exp = placeExponent(rodIndex);
    switch (exp) {
      case 0:
        return '1';
      case 1:
        return '10';
      case 2:
        return '100';
      case 3:
        return '1K';
      case 4:
        return '10K';
      case 5:
        return '100K';
      case 6:
        return '1M';
      case 7:
        return '10M';
      case 8:
        return '100M';
      case 9:
        return '1B';
      case 10:
        return '10B';
      case 11:
        return '100B';
      case 12:
        return '1T';
      default:
        return '10^$exp';
    }
  }

  /// Formats [value] with standard thousands separators (e.g. `1,234,567`).
  static String formatBigInt(BigInt number) {
    final isNeg = number < BigInt.zero;
    final raw = (isNeg ? -number : number).toString();
    final buffer = StringBuffer();
    for (var i = 0; i < raw.length; i++) {
      if (i > 0 && (raw.length - i) % 3 == 0) {
        buffer.write(',');
      }
      buffer.write(raw[i]);
    }
    return isNeg ? '-$buffer' : buffer.toString();
  }

  String get formattedValue => formatBigInt(value);

  /// Returns a new board with the heaven bead toggled on [rodIndex].
  SorobanBoard toggleHeaven(int rodIndex) {
    _validateRodIndex(rodIndex);
    final next = List<SorobanRod>.from(rods);
    next[rodIndex] = next[rodIndex].toggleHeaven();
    return SorobanBoard(next);
  }

  /// Returns a new board with the heaven bead explicitly set on [rodIndex].
  SorobanBoard setHeaven(int rodIndex, bool active) {
    _validateRodIndex(rodIndex);
    final next = List<SorobanRod>.from(rods);
    next[rodIndex] = next[rodIndex].setHeaven(active);
    return SorobanBoard(next);
  }

  /// Returns a new board after tapping earth bead [beadIndex] on [rodIndex].
  SorobanBoard tapEarthBead(int rodIndex, int beadIndex) {
    _validateRodIndex(rodIndex);
    final next = List<SorobanRod>.from(rods);
    next[rodIndex] = next[rodIndex].tapEarthBead(beadIndex);
    return SorobanBoard(next);
  }

  /// Returns a new board with earth bead count explicitly set on [rodIndex].
  SorobanBoard setEarthCount(int rodIndex, int count) {
    _validateRodIndex(rodIndex);
    final next = List<SorobanRod>.from(rods);
    next[rodIndex] = next[rodIndex].setEarthCount(count);
    return SorobanBoard(next);
  }

  /// Returns a new board with [rodIndex] set to [digit] (`0..9`).
  SorobanBoard setRodDigit(int rodIndex, int digit) {
    _validateRodIndex(rodIndex);
    final next = List<SorobanRod>.from(rods);
    next[rodIndex] = SorobanRod.fromDigit(digit);
    return SorobanBoard(next);
  }

  /// Returns a new board with all beads reset to 0.
  SorobanBoard reset() => SorobanBoard.empty(rodCount: rodCount);

  void _validateRodIndex(int rodIndex) {
    if (rodIndex < 0 || rodIndex >= rodCount) {
      throw RangeError.range(rodIndex, 0, rodCount - 1, 'rodIndex');
    }
  }

  static void _validateRodCount(int rodCount) {
    if (rodCount < kMinSorobanRods || rodCount > kMaxSorobanRods) {
      throw RangeError.range(
        rodCount,
        kMinSorobanRods,
        kMaxSorobanRods,
        'rodCount',
      );
    }
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! SorobanBoard || other.rodCount != rodCount) return false;
    for (var i = 0; i < rodCount; i++) {
      if (rods[i] != other.rods[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(rods);

  @override
  String toString() => 'SorobanBoard(rods: $rodCount, value: $formattedValue)';
}

/// Pure-Dart mathematical and pedagogical calculation engine for Japanese Soroban.
class SorobanCalculator {
  const SorobanCalculator._();

  /// Evaluates a binary arithmetic operation using exact arbitrary-precision integers.
  ///
  /// Throws [ArgumentError] on division by zero or unsupported [SorobanOperation.mixed].
  static BigInt evaluate(SorobanOperation op, BigInt a, BigInt b) {
    switch (op) {
      case SorobanOperation.addition:
        return a + b;
      case SorobanOperation.subtraction:
        if (a < b) {
          throw ArgumentError('Result would be negative ($a - $b).');
        }
        return a - b;
      case SorobanOperation.multiplication1Digit:
      case SorobanOperation.multiplication2Digit:
        return a * b;
      case SorobanOperation.division:
        if (b == BigInt.zero) {
          throw ArgumentError('Cannot divide by zero.');
        }
        return a ~/ b;
      case SorobanOperation.verticalChain:
      case SorobanOperation.mixed:
        throw ArgumentError('Cannot evaluate unspecified multi-term/mixed operation.');
    }
  }

  static String _arabicPlaceName(int rodIndex, int rodCount) {
    final pos = rodCount - 1 - rodIndex;
    return switch (pos) {
      0 => 'الآحاد',
      1 => 'العشرات',
      2 => 'المئات',
      3 => 'الألوف',
      4 => 'عشرات الألوف',
      5 => 'مئات الألوف',
      6 => 'الملايين',
      7 => 'عشرات الملايين',
      8 => 'مئات الملايين',
      _ => 'العمود ${pos + 1}',
    };
  }

  /// Explains `a + b` left-to-right (traditional soroban direction).
  ///
  /// Returns an ordered list starting with the initial board representing [a]
  /// and ending with the exact board representing `a + b`.
  static List<SorobanStep> explainAddition(
    BigInt a,
    BigInt b, {
    int rodCount = kDefaultSorobanRods,
    bool isArabic = false,
  }) {
    final maxVal = SorobanBoard.maxValueForRods(rodCount);
    if (a < BigInt.zero || b < BigInt.zero) {
      throw RangeError('Soroban addition operands must be non-negative.');
    }
    if (a + b > maxVal) {
      throw RangeError(
        'Sum ${a + b} exceeds capacity of $rodCount rods ($maxVal).',
      );
    }

    var current = SorobanBoard.fromValue(a, rodCount: rodCount);
    final steps = <SorobanStep>[
      SorobanStep(
        rodIndex: -1,
        description: isArabic
            ? 'نبدأ بتمثيل الرقم ${SorobanBoard.formatBigInt(a)} على المعداد.'
            : 'Set starting value ${SorobanBoard.formatBigInt(a)}.',
        technique: ComplementTechnique.initial,
        resultBoard: current,
      ),
    ];

    final bStr = b.toString().padLeft(rodCount, '0');
    final ten = BigInt.from(10);

    for (var i = 0; i < rodCount; i++) {
      final addDigit = int.parse(bStr[i]);
      if (addDigit == 0) continue;

      final rod = current.rods[i];
      final h = rod.heavenActive;
      final e = rod.earthActiveCount;
      final d = rod.digitValue;
      final place = isArabic ? _arabicPlaceName(i, rodCount) : current.placeLabel(i);
      final delta = BigInt.from(addDigit) * ten.pow(rodCount - 1 - i);

      ComplementTechnique technique;
      String description;

      if (addDigit < 5 && e + addDigit <= 4) {
        technique = ComplementTechnique.direct;
        description = isArabic
            ? '[عمود $place] أضف $addDigit مباشرةً: ارفع $addDigit خرزات أرضية نحو العارضة.'
            : '[$place rod] Add $addDigit directly: push $addDigit earth bead(s) up.';
      } else if (addDigit >= 5 && !h && e + (addDigit - 5) <= 4) {
        technique = ComplementTechnique.direct;
        final lower = addDigit - 5;
        if (isArabic) {
          description = lower == 0
              ? '[عمود $place] أضف 5 مباشرةً: أنزل خرزة السماء (5) نحو العارضة.'
              : '[عمود $place] أضف $addDigit مباشرةً: أنزل خرزة السماء (5) نحو العارضة وارفع $lower خرزات أرضية.';
        } else {
          description = lower == 0
              ? '[$place rod] Add 5 directly: push the heaven bead down.'
              : '[$place rod] Add $addDigit directly: push heaven bead (5) down and $lower earth bead(s) up.';
        }
      } else if (d + addDigit < 10) {
        technique = ComplementTechnique.fiveComplement;
        final sub = 5 - addDigit;
        description = isArabic
            ? '[عمود $place] أضف $addDigit بقاعدة أصدقاء الخمسة (+5 − $sub): أنزل خرزة السماء (5) نحو العارضة وأبعد $sub خرزات أرضية للأسفل.'
            : '[$place rod] Add $addDigit via 5-complement (+5 − $sub): push heaven bead down and pull $sub earth bead(s) down.';
      } else {
        final comp = 10 - addDigit;
        final leftPlace = i > 0
            ? (isArabic ? _arabicPlaceName(i - 1, rodCount) : current.placeLabel(i - 1))
            : (isArabic ? 'العمود التالي' : 'overflow');
        if (h && e < comp && comp < 5) {
          technique = ComplementTechnique.mixedComplement;
          final earthAdd = 5 - comp;
          description = isArabic
              ? '[عمود $place] أضف $addDigit بالقاعدة المركّبة (+10 − 5 + $earthAdd): أضف 1 في عمود $leftPlace، وارفع خرزة السماء (5)، وارفع $earthAdd خرزات أرضية نحو العارضة.'
              : '[$place rod] Add $addDigit via combined complement (+10 − 5 + $earthAdd): add 1 on $leftPlace rod, clear heaven bead (5), push $earthAdd earth bead(s) up.';
        } else {
          technique = ComplementTechnique.tenComplement;
          description = isArabic
              ? '[عمود $place] أضف $addDigit بقاعدة أصدقاء العشرة (+10 − $comp): أضف 1 في عمود $leftPlace واطرح $comp من عمود $place.'
              : '[$place rod] Add $addDigit via 10-complement (+10 − $comp): add 1 on $leftPlace rod and subtract $comp on $place rod.';
        }
      }

      current = SorobanBoard.fromValue(
        current.value + delta,
        rodCount: rodCount,
      );
      if (isArabic) {
        description =
            '$description (المجموع الآن: ${SorobanBoard.formatBigInt(current.value)})';
      }
      steps.add(
        SorobanStep(
          rodIndex: i,
          description: description,
          technique: technique,
          resultBoard: current,
        ),
      );
    }

    return steps;
  }

  /// Explains `a - b` left-to-right (traditional soroban direction).
  ///
  /// Returns an ordered list starting with the initial board representing [a]
  /// and ending with the exact board representing `a - b`.
  static List<SorobanStep> explainSubtraction(
    BigInt a,
    BigInt b, {
    int rodCount = kDefaultSorobanRods,
    bool isArabic = false,
  }) {
    final maxVal = SorobanBoard.maxValueForRods(rodCount);
    if (a < BigInt.zero || b < BigInt.zero) {
      throw RangeError('Soroban subtraction operands must be non-negative.');
    }
    if (a > maxVal) {
      throw RangeError(
        'Minuend $a exceeds capacity of $rodCount rods ($maxVal).',
      );
    }
    if (a < b) {
      throw ArgumentError('Result would be negative ($a - $b).');
    }

    var current = SorobanBoard.fromValue(a, rodCount: rodCount);
    final steps = <SorobanStep>[
      SorobanStep(
        rodIndex: -1,
        description: isArabic
            ? 'نبدأ بتمثيل الرقم ${SorobanBoard.formatBigInt(a)} على المعداد.'
            : 'Set starting value ${SorobanBoard.formatBigInt(a)}.',
        technique: ComplementTechnique.initial,
        resultBoard: current,
      ),
    ];

    final bStr = b.toString().padLeft(rodCount, '0');
    final ten = BigInt.from(10);

    for (var i = 0; i < rodCount; i++) {
      final subDigit = int.parse(bStr[i]);
      if (subDigit == 0) continue;

      final rod = current.rods[i];
      final h = rod.heavenActive;
      final e = rod.earthActiveCount;
      final d = rod.digitValue;
      final place = isArabic ? _arabicPlaceName(i, rodCount) : current.placeLabel(i);
      final delta = BigInt.from(subDigit) * ten.pow(rodCount - 1 - i);

      ComplementTechnique technique;
      String description;

      if (subDigit < 5 && e >= subDigit) {
        technique = ComplementTechnique.direct;
        description = isArabic
            ? '[عمود $place] اطرح $subDigit مباشرةً: أبعد $subDigit خرزات أرضية عن العارضة للأسفل.'
            : '[$place rod] Subtract $subDigit directly: pull $subDigit earth bead(s) down.';
      } else if (subDigit >= 5 && h && e >= (subDigit - 5)) {
        technique = ComplementTechnique.direct;
        final lower = subDigit - 5;
        if (isArabic) {
          description = lower == 0
              ? '[عمود $place] اطرح 5 مباشرةً: ارفع خرزة السماء (5) بعيداً عن العارضة.'
              : '[عمود $place] اطرح $subDigit مباشرةً: ارفع خرزة السماء (5) وأبعد $lower خرزات أرضية للأسفل.';
        } else {
          description = lower == 0
              ? '[$place rod] Subtract 5 directly: push heaven bead up.'
              : '[$place rod] Subtract $subDigit directly: push heaven bead (5) up and pull $lower earth bead(s) down.';
        }
      } else if (d >= subDigit) {
        technique = ComplementTechnique.fiveComplement;
        final add = 5 - subDigit;
        description = isArabic
            ? '[عمود $place] اطرح $subDigit بقاعدة أصدقاء الخمسة (−5 + $add): ارفع خرزة السماء (5) وارفع $add خرزات أرضية نحو العارضة.'
            : '[$place rod] Subtract $subDigit via 5-complement (−5 + $add): push heaven bead up and push $add earth bead(s) up.';
      } else {
        final comp = 10 - subDigit;
        final leftPlace = i > 0
            ? (isArabic ? _arabicPlaceName(i - 1, rodCount) : current.placeLabel(i - 1))
            : (isArabic ? 'استلاف' : 'borrow');
        if (!h && e + comp >= 5 && comp < 5) {
          technique = ComplementTechnique.mixedComplement;
          final earthSub = 5 - comp;
          description = isArabic
              ? '[عمود $place] اطرح $subDigit بالاستلاف المركّب (−10 + 5 − $earthSub): استلف 1 من عمود $leftPlace، وأنزل خرزة السماء (5)، وأبعد $earthSub خرزات أرضية.'
              : '[$place rod] Subtract $subDigit via combined borrow (−10 + 5 − $earthSub): borrow 1 from $leftPlace rod, bring heaven bead down, pull $earthSub earth bead(s) down.';
        } else {
          technique = ComplementTechnique.tenComplement;
          description = isArabic
              ? '[عمود $place] اطرح $subDigit بقاعدة أصدقاء العشرة (−10 + $comp): استلف 1 من عمود $leftPlace وأضف $comp في عمود $place.'
              : '[$place rod] Subtract $subDigit via 10-complement borrow (−10 + $comp): borrow 1 from $leftPlace rod and add $comp on $place rod.';
        }
      }

      current = SorobanBoard.fromValue(
        current.value - delta,
        rodCount: rodCount,
      );
      if (isArabic) {
        description =
            '$description (المجموع الآن: ${SorobanBoard.formatBigInt(current.value)})';
      }
      steps.add(
        SorobanStep(
          rodIndex: i,
          description: description,
          technique: technique,
          resultBoard: current,
        ),
      );
    }

    return steps;
  }
}
