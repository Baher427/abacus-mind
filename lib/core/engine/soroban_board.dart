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

/// Visual zone partition rendered on top of the Soroban during division
/// walkthroughs (`[ الإجابة | المقسوم عليه | المسألة / الباقي ]`).
class SorobanZoneLabel {
  const SorobanZoneLabel({
    required this.startRod,
    required this.endRod,
    required this.labelAr,
    required this.labelEn,
    this.accentHex = 0xFF1D8A77,
  });

  final int startRod;
  final int endRod;
  final String labelAr;
  final String labelEn;
  final int accentHex;
}

/// A single explained step in a soroban calculation walkthrough.
class SorobanStep {
  const SorobanStep({
    required this.rodIndex,
    required this.description,
    required this.technique,
    required this.resultBoard,
    Set<int>? highlightRods,
    this.equationBadge,
    this.zones = const [],
    this.decimalPlaces = 0,
    this.sourceRowIndex,
  }) : highlightRods = highlightRods ?? const {};

  /// Left-based index of the primary rod operated on (`-1` for initial state).
  final int rodIndex;

  /// Human-readable instruction for moving beads.
  final String description;

  /// Complement technique used in this step.
  final ComplementTechnique technique;

  /// Exact board state after applying this step.
  final SorobanBoard resultBoard;

  /// Optional multi-rod highlights (e.g. quotient rod + active remainder rods).
  final Set<int> highlightRods;

  /// Optional compact equation chip shown above the board (e.g. `2 × 8 = 16`).
  final String? equationBadge;

  /// Optional 3-zone visual divider definitions (used in division walkthrough).
  final List<SorobanZoneLabel> zones;

  /// Optional decimal places marker for division decimal walkthrough steps.
  final int decimalPlaces;

  /// Optional 0-based index of the vertical problem row explained by this step
  /// (`null` for intro, final summary, multiplication, or division steps).
  final int? sourceRowIndex;

  Set<int> get effectiveHighlightRods =>
      highlightRods.isNotEmpty
          ? highlightRods
          : (rodIndex >= 0 ? {rodIndex} : const {});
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
      9 => 'المليارات',
      10 => 'عشرات المليارات',
      11 => 'مئات المليارات',
      12 => 'التريليونات',
      _ => 'العمود ${pos + 1}',
    };
  }

  static String _scaled(int digit, int pos) {
    final v = BigInt.from(digit) * BigInt.from(10).pow(pos);
    return SorobanBoard.formatBigInt(v);
  }

  static String _arabicEarthBeads(int count) => switch (count) {
        1 => 'خرزة أرضية واحدة',
        2 => 'خرزتين أرضيتين',
        _ => '$count خرزات أرضية',
      };

  /// Explains `a + b` using authentic Soroban rules (default Right-to-Left:
  /// Ones → Tens → Hundreds → ... with scale-aware Arabic teacher wording and
  /// explicit cascade carry explanations across `9`s).
  static List<SorobanStep> explainAddition(
    BigInt a,
    BigInt b, {
    int rodCount = kDefaultSorobanRods,
    bool isArabic = false,
    bool rightToLeft = true,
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
        equationBadge: SorobanBoard.formatBigInt(a),
      ),
    ];

    final bStr = b.toString().padLeft(rodCount, '0');
    final ten = BigInt.from(10);
    final indices = rightToLeft
        ? [for (var i = rodCount - 1; i >= 0; i--) i]
        : [for (var i = 0; i < rodCount; i++) i];

    for (final i in indices) {
      final addDigit = int.parse(bStr[i]);
      if (addDigit == 0) continue;

      final pos = rodCount - 1 - i;
      final rod = current.rods[i];
      final h = rod.heavenActive;
      final e = rod.earthActiveCount;
      final d = rod.digitValue;
      final place =
          isArabic ? _arabicPlaceName(i, rodCount) : current.placeLabel(i);
      final delta = BigInt.from(addDigit) * ten.pow(pos);
      final scaledAdd = _scaled(addDigit, pos);

      ComplementTechnique technique;
      String description;
      String eqBadge;
      final hRods = <int>{i};

      if (addDigit < 5 && e + addDigit <= 4) {
        technique = ComplementTechnique.direct;
        eqBadge = '+$scaledAdd';
        description = isArabic
            ? 'في عمود $place: أضف $scaledAdd مباشرةً برفع ${_arabicEarthBeads(addDigit)} نحو العارضة.'
            : '[$place rod] Add $scaledAdd directly: push $addDigit earth bead(s) up.';
      } else if (addDigit >= 5 && !h && e + (addDigit - 5) <= 4) {
        technique = ComplementTechnique.direct;
        eqBadge = '+$scaledAdd';
        final lower = addDigit - 5;
        if (isArabic) {
          description = lower == 0
              ? 'في عمود $place: أضف $scaledAdd مباشرةً بإنزال خرزة السماء (5) نحو العارضة.'
              : 'في عمود $place: أضف $scaledAdd مباشرةً بإنزال خرزة السماء (5) نحو العارضة ورفع ${_arabicEarthBeads(lower)}.';
        } else {
          description = lower == 0
              ? '[$place rod] Add $scaledAdd directly: push heaven bead down.'
              : '[$place rod] Add $scaledAdd directly: push heaven bead (5) down and $lower earth bead(s) up.';
        }
      } else if (d + addDigit < 10) {
        technique = ComplementTechnique.fiveComplement;
        final sub = 5 - addDigit;
        final s5 = _scaled(5, pos);
        final sSub = _scaled(sub, pos);
        eqBadge = '+$scaledAdd = +$s5 − $sSub';
        description = isArabic
            ? 'في عمود $place: أضف $scaledAdd بقاعدة أصدقاء الخمسة (+$s5 − $sSub)، نُدخل خرزة الخمسة ($s5) ونُخرج صديق الـ $addDigit وهو $sub ($sSub).'
            : '[$place rod] Add $scaledAdd via 5-complement (+$s5 − $sSub): push heaven bead down and pull $sub earth bead(s) down.';
      } else {
        final comp = 10 - addDigit;
        final sComp = _scaled(comp, pos);
        // Check cascade carry across contiguous 9s on the left!
        var carryIdx = i - 1;
        final ninesPassed = <int>[];
        while (carryIdx >= 0 && current.rods[carryIdx].digitValue == 9) {
          ninesPassed.add(carryIdx);
          hRods.add(carryIdx);
          carryIdx--;
        }
        if (carryIdx >= 0) hRods.add(carryIdx);
        final carryPos = carryIdx >= 0 ? (rodCount - 1 - carryIdx) : (pos + 1);
        final sCarry = _scaled(1, carryPos);
        final leftPlace = carryIdx >= 0
            ? (isArabic
                ? _arabicPlaceName(carryIdx, rodCount)
                : current.placeLabel(carryIdx))
            : (isArabic ? 'العمود التالي' : 'overflow');

        if (ninesPassed.isNotEmpty && isArabic) {
          final clearedStr =
              ninesPassed.map((idx) => _scaled(9, rodCount - 1 - idx)).join(' و');
          technique = (h && e < comp && comp < 5)
              ? ComplementTechnique.mixedComplement
              : ComplementTechnique.tenComplement;
          eqBadge = '+$scaledAdd = +$sCarry − $clearedStr − $sComp';
          description =
              'في عمود $place: لإضافة $scaledAdd والعمود المجاور ممتلئ بـ 9، نُدخل $sCarry في عمود $leftPlace ونُزيل $clearedStr ثم نُخرج صديق الـ $addDigit وهو $sComp من عمود $place.';
        } else if (h && e < comp && comp < 5) {
          technique = ComplementTechnique.mixedComplement;
          final earthAdd = 5 - comp;
          final s5 = _scaled(5, pos);
          final sEA = _scaled(earthAdd, pos);
          eqBadge = '+$scaledAdd = +$sCarry − $s5 + $sEA';
          description = isArabic
              ? 'في عمود $place: أضف $scaledAdd بقاعدة أصدقاء العشرة المركّبة (+$sCarry − $s5 + $sEA)، نُدخل $sCarry في عمود $leftPlace ونرفع خرزة الخمسة ونُدخل ${_arabicEarthBeads(earthAdd)}.'
              : '[$place rod] Add $scaledAdd via combined complement (+$sCarry − $s5 + $sEA): add 1 on $leftPlace rod, clear heaven bead, push $earthAdd earth bead(s) up.';
        } else {
          technique = ComplementTechnique.tenComplement;
          eqBadge = '+$scaledAdd = +$sCarry − $sComp';
          description = isArabic
              ? 'في عمود $place: أضف $scaledAdd بقاعدة أصدقاء العشرة (+$sCarry − $sComp)، نُدخل $sCarry في عمود $leftPlace ونُخرج صديق الـ $addDigit وهو $comp ($sComp) من عمود $place.'
              : '[$place rod] Add $scaledAdd via 10-complement (+$sCarry − $sComp): add 1 on $leftPlace rod and subtract $comp on $place rod.';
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
          highlightRods: hRods,
          equationBadge: eqBadge,
          description: description,
          technique: technique,
          resultBoard: current,
        ),
      );
    }

    return steps;
  }

  /// Explains `a - b` using authentic Soroban rules (default Right-to-Left:
  /// Ones → Tens → Hundreds → ... with scale-aware Arabic teacher wording and
  /// explicit cascade borrow explanations across `0`s).
  static List<SorobanStep> explainSubtraction(
    BigInt a,
    BigInt b, {
    int rodCount = kDefaultSorobanRods,
    bool isArabic = false,
    bool rightToLeft = true,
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
        equationBadge: SorobanBoard.formatBigInt(a),
      ),
    ];

    final bStr = b.toString().padLeft(rodCount, '0');
    final ten = BigInt.from(10);
    final indices = rightToLeft
        ? [for (var i = rodCount - 1; i >= 0; i--) i]
        : [for (var i = 0; i < rodCount; i++) i];

    for (final i in indices) {
      final subDigit = int.parse(bStr[i]);
      if (subDigit == 0) continue;

      final pos = rodCount - 1 - i;
      final rod = current.rods[i];
      final h = rod.heavenActive;
      final e = rod.earthActiveCount;
      final d = rod.digitValue;
      final place =
          isArabic ? _arabicPlaceName(i, rodCount) : current.placeLabel(i);
      final delta = BigInt.from(subDigit) * ten.pow(pos);
      final scaledSub = _scaled(subDigit, pos);

      ComplementTechnique technique;
      String description;
      String eqBadge;
      final hRods = <int>{i};

      if (subDigit < 5 && e >= subDigit) {
        technique = ComplementTechnique.direct;
        eqBadge = '−$scaledSub';
        description = isArabic
            ? 'في عمود $place: اطرح $scaledSub مباشرةً بإبعاد ${_arabicEarthBeads(subDigit)} عن العارضة للأسفل.'
            : '[$place rod] Subtract $scaledSub directly: pull $subDigit earth bead(s) down.';
      } else if (subDigit >= 5 && h && e >= (subDigit - 5)) {
        technique = ComplementTechnique.direct;
        eqBadge = '−$scaledSub';
        final lower = subDigit - 5;
        if (isArabic) {
          description = lower == 0
              ? 'في عمود $place: اطرح $scaledSub مباشرةً برفع خرزة السماء (5) بعيداً عن العارضة.'
              : 'في عمود $place: اطرح $scaledSub مباشرةً برفع خرزة السماء (5) وإبعاد ${_arabicEarthBeads(lower)} للأسفل.';
        } else {
          description = lower == 0
              ? '[$place rod] Subtract $scaledSub directly: push heaven bead up.'
              : '[$place rod] Subtract $scaledSub directly: push heaven bead (5) up and pull $lower earth bead(s) down.';
        }
      } else if (d >= subDigit) {
        technique = ComplementTechnique.fiveComplement;
        final add = 5 - subDigit;
        final s5 = _scaled(5, pos);
        final sAdd = _scaled(add, pos);
        eqBadge = '−$scaledSub = −$s5 + $sAdd';
        description = isArabic
            ? 'في عمود $place: اطرح $scaledSub بقاعدة أصدقاء الخمسة (−$s5 + $sAdd)، نُبعد خرزة الخمسة ($s5) ونُدخل صديق الـ $subDigit وهو $add ($sAdd).'
            : '[$place rod] Subtract $scaledSub via 5-complement (−$s5 + $sAdd): push heaven bead up and push $add earth bead(s) up.';
      } else {
        final comp = 10 - subDigit;
        final sComp = _scaled(comp, pos);
        // Check cascade borrow across contiguous 0s on the left!
        var borrowIdx = i - 1;
        final zerosPassed = <int>[];
        while (borrowIdx >= 0 && current.rods[borrowIdx].digitValue == 0) {
          zerosPassed.add(borrowIdx);
          hRods.add(borrowIdx);
          borrowIdx--;
        }
        if (borrowIdx >= 0) hRods.add(borrowIdx);
        final borrowPos = borrowIdx >= 0 ? (rodCount - 1 - borrowIdx) : (pos + 1);
        final sBorrow = _scaled(1, borrowPos);
        final leftPlace = borrowIdx >= 0
            ? (isArabic
                ? _arabicPlaceName(borrowIdx, rodCount)
                : current.placeLabel(borrowIdx))
            : (isArabic ? 'استلاف' : 'borrow');

        if (zerosPassed.isNotEmpty && isArabic) {
          final filledStr =
              zerosPassed.map((idx) => _scaled(9, rodCount - 1 - idx)).join(' و');
          final needsSmallFriend = !h && e + comp >= 5 && comp < 5;
          if (needsSmallFriend) {
            technique = ComplementTechnique.mixedComplement;
            final earthSub = 5 - comp;
            final s5 = _scaled(5, pos);
            final sES = _scaled(earthSub, pos);
            eqBadge = '−$scaledSub = −$sBorrow + $filledStr + $s5 − $sES';
            description =
                'في عمود $place: لطرح $scaledSub والعمود المجاور فارغ 0، نستلف $sBorrow من عمود $leftPlace ونُدخل $filledStr، ولإضافة صديق الـ $subDigit ($sComp) نُدخل $s5 ونُخرج $sES من عمود $place.';
          } else {
            technique = ComplementTechnique.tenComplement;
            eqBadge = '−$scaledSub = −$sBorrow + $filledStr + $sComp';
            description =
                'في عمود $place: لطرح $scaledSub والعمود المجاور فارغ 0، نستلف $sBorrow من عمود $leftPlace ونُدخل $filledStr ثم نُدخل صديق الـ $subDigit وهو $sComp في عمود $place.';
          }
        } else if (!h && e + comp >= 5 && comp < 5) {
          technique = ComplementTechnique.mixedComplement;
          final earthSub = 5 - comp;
          final s5 = _scaled(5, pos);
          final sES = _scaled(earthSub, pos);
          eqBadge = '−$scaledSub = −$sBorrow + $s5 − $sES';
          description = isArabic
              ? 'في عمود $place: اطرح $scaledSub بالاستلاف المركّب (−$sBorrow + $s5 − $sES)، نستلف $sBorrow من عمود $leftPlace، ولإضافة $sComp نُدخل خرزة الخمسة ($s5) ونُبعد ${_arabicEarthBeads(earthSub)}.'
              : '[$place rod] Subtract $scaledSub via combined borrow (−$sBorrow + $s5 − $sES): borrow 1 from $leftPlace rod, bring heaven bead down, pull $earthSub earth bead(s) down.';
        } else {
          technique = ComplementTechnique.tenComplement;
          eqBadge = '−$scaledSub = −$sBorrow + $sComp';
          description = isArabic
              ? 'في عمود $place: اطرح $scaledSub بقاعدة أصدقاء العشرة (−$sBorrow + $sComp)، نستلف $sBorrow من عمود $leftPlace ونُدخل صديق الـ $subDigit وهو $comp ($sComp) في عمود $place.'
              : '[$place rod] Subtract $scaledSub via 10-complement borrow (−$sBorrow + $sComp): borrow 1 from $leftPlace rod and add $comp on $place rod.';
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
          highlightRods: hRods,
          equationBadge: eqBadge,
          description: description,
          technique: technique,
          resultBoard: current,
        ),
      );
    }

    return steps;
  }
}
