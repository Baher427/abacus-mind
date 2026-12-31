import 'dart:math' as math;

import 'soroban_board.dart';
import 'soroban_problem_generator.dart';
import 'soroban_rod.dart';

/// Pedagogical step-by-step walkthrough engine supporting:
/// - **Vertical Add/Sub chains** (up to 15 rows, millions & billions up to 13
///   rods) solved Right-to-Left (Ones -> Tens -> Hundreds...) with scale-aware
///   Arabic teacher narration and cascade carry/borrow explanations.
/// - **Detailed Multiplication** (Right-to-Left partial products, two-digit
///   padding like `06`, explicit starting rod explanations, and column-by-column
///   addition rules using Friends of 5 & 10).
/// - **3-Zone Smart Division** (`[ Quotient (Left) | Divisor (Middle) |
///   Dividend/Remainder (Right) ]`) with smart rounding estimation and automatic
///   guess revision (raise if remainder >= divisor, lower if product > partial),
///   plus step-by-step decimal expansion (`153 ÷ 4 = 38.25`).
class SorobanWalkthroughEngine {
  const SorobanWalkthroughEngine._();

  static const int maxVerticalRows = 15;

  static String _placeNameAr(int pos) => switch (pos) {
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

  static String _placeNameEn(int pos) => switch (pos) {
        0 => 'Ones',
        1 => 'Tens',
        2 => 'Hundreds',
        3 => 'Thousands',
        4 => '10K',
        5 => '100K',
        6 => 'Millions',
        7 => '10M',
        8 => '100M',
        9 => 'Billions',
        10 => '10B',
        11 => '100B',
        12 => 'Trillions',
        _ => '10^$pos',
      };

  /// Computes the minimum rod count needed for [value] (within `5..13`).
  static int rodsForValue(BigInt value, {int minRods = 7}) {
    final len = value.abs().toString().length;
    return math.max(minRods, len).clamp(kMinSorobanRods, kMaxSorobanRods);
  }

  /// Detailed Right-to-Left walkthrough for up to 15 vertical Add/Sub terms
  /// (supports millions & billions up to 13 rods).
  static List<SorobanStep> explainVerticalChain(
    List<VerticalTerm> terms, {
    int? rodCount,
    bool isArabic = true,
  }) {
    if (terms.isEmpty) {
      final r = (rodCount ?? 7).clamp(kMinSorobanRods, kMaxSorobanRods);
      return [
        SorobanStep(
          rodIndex: -1,
          description: isArabic
              ? 'ابدأ بمعداد مصفّر (0).'
              : 'Start with a cleared abacus (0).',
          technique: ComplementTechnique.initial,
          resultBoard: SorobanBoard.empty(rodCount: r),
          equationBadge: '0',
        ),
      ];
    }

    var peak = BigInt.zero;
    var running = BigInt.zero;
    for (final t in terms) {
      running = t.isSubtract ? running - t.value : running + t.value;
      if (running.abs() > peak) peak = running.abs();
      if (t.value.abs() > peak) peak = t.value.abs();
    }
    final rods = (rodCount ?? rodsForValue(peak)).clamp(
      kMinSorobanRods,
      kMaxSorobanRods,
    );

    final steps = <SorobanStep>[
      SorobanStep(
        rodIndex: -1,
        description: isArabic
            ? 'نبدأ بمعداد مصفّر (0) وسنحل المسألة خطوة بخطوة من اليمين (الآحاد) لليسار.'
            : 'Start with a cleared abacus (0) and solve step by step from Ones to higher places.',
        technique: ComplementTechnique.initial,
        resultBoard: SorobanBoard.empty(rodCount: rods),
        equationBadge: '0',
      ),
    ];

    running = BigInt.zero;
    for (var i = 0; i < terms.length; i++) {
      final term = terms[i];
      if (i == 0 && !term.isSubtract) {
        running = term.value;
        final formatted = SorobanBoard.formatBigInt(running);
        steps.add(
          SorobanStep(
            rodIndex: rods - 1,
            highlightRods: {
              for (var r = math.max(0, rods - running.toString().length);
                  r < rods;
                  r++)
                r,
            },
            equationBadge: formatted,
            description: isArabic
                ? 'السطر 1: نضع الرقم الأول ($formatted) على المعداد.'
                : 'Row 1: Set the first number ($formatted) on the abacus.',
            technique: ComplementTechnique.direct,
            resultBoard: SorobanBoard.fromValue(running, rodCount: rods),
          ),
        );
        continue;
      }

      final sign = term.isSubtract ? '−' : '+';
      final termLabel = '$sign${SorobanBoard.formatBigInt(term.value)}';
      final rowHeader = isArabic ? 'السطر ${i + 1} ($termLabel): ' : 'Row ${i + 1} ($termLabel): ';
      final subSteps = term.isSubtract
          ? SorobanCalculator.explainSubtraction(
              running,
              term.value,
              rodCount: rods,
              isArabic: isArabic,
              rightToLeft: true,
            )
          : SorobanCalculator.explainAddition(
              running,
              term.value,
              rodCount: rods,
              isArabic: isArabic,
              rightToLeft: true,
            );

      for (final s in subSteps.skip(1)) {
        steps.add(
          SorobanStep(
            rodIndex: s.rodIndex,
            highlightRods: s.effectiveHighlightRods,
            equationBadge: s.equationBadge != null
                ? '$termLabel  •  ${s.equationBadge}'
                : termLabel,
            description: '$rowHeader${s.description}',
            technique: s.technique,
            resultBoard: s.resultBoard,
          ),
        );
      }
      running = term.isSubtract ? running - term.value : running + term.value;
    }

    steps.add(
      SorobanStep(
        rodIndex: -1,
        equationBadge: '= ${SorobanBoard.formatBigInt(running)}',
        description: isArabic
            ? 'انتهينا! الناتج النهائي على المعداد هو ${SorobanBoard.formatBigInt(running)}.'
            : 'Done! Final answer on the abacus is ${SorobanBoard.formatBigInt(running)}.',
        technique: ComplementTechnique.direct,
        resultBoard: SorobanBoard.fromValue(running, rodCount: rods),
      ),
    );
    return steps;
  }

  /// Detailed Right-to-Left Soroban multiplication walkthrough:
  /// - Starts from cleared board (`0`).
  /// - Multiplies every digit of [a] by each digit of [b] (Ones first, then
  ///   Tens, Hundreds...).
  /// - Pads 1-digit products as two digits (`06`) to anchor columns visually.
  /// - Explains the exact starting rod (`posA + posB`) and breaks down each
  ///   partial addition using `SorobanCalculator.explainAddition` (Friends 5/10).
  static List<SorobanStep> explainMultiplication(
    BigInt a,
    BigInt b, {
    int? rodCount,
    bool isArabic = true,
  }) {
    final total = a * b;
    final rods = (rodCount ?? rodsForValue(total, minRods: 7)).clamp(
      kMinSorobanRods,
      kMaxSorobanRods,
    );
    final aStr = a.toString();
    final bStr = b.toString();
    final aFmt = SorobanBoard.formatBigInt(a);
    final bFmt = SorobanBoard.formatBigInt(b);
    final ten = BigInt.from(10);

    final steps = <SorobanStep>[
      SorobanStep(
        rodIndex: -1,
        equationBadge: '$aFmt × $bFmt',
        description: isArabic
            ? 'نبدأ بمعداد مصفّر (0) لضرب $aFmt × $bFmt. نضرب كل خانة في خانة مع تحديد عمود البداية من اليمين (الآحاد).'
            : 'Start with a cleared abacus (0) to multiply $aFmt × $bFmt. We multiply digit by digit from the Ones rod.',
        technique: ComplementTechnique.initial,
        resultBoard: SorobanBoard.empty(rodCount: rods),
      ),
    ];

    if (total == BigInt.zero) {
      steps.add(
        SorobanStep(
          rodIndex: rods - 1,
          equationBadge: '$aFmt × $bFmt = 0',
          description: isArabic
              ? 'الضرب في صفر يعطي 0 دائماً.'
              : 'Multiplying by zero always equals 0.',
          technique: ComplementTechnique.direct,
          resultBoard: SorobanBoard.empty(rodCount: rods),
        ),
      );
      return steps;
    }

    var running = BigInt.zero;
    for (var posB = 0; posB < bStr.length; posB++) {
      final dB = int.parse(bStr[bStr.length - 1 - posB]);
      if (dB == 0) continue;
      final placeBName = isArabic ? _placeNameAr(posB) : _placeNameEn(posB);

      for (var posA = 0; posA < aStr.length; posA++) {
        final dA = int.parse(aStr[aStr.length - 1 - posA]);
        if (dA == 0) continue;
        final placeAName = isArabic ? _placeNameAr(posA) : _placeNameEn(posA);
        final prod = dA * dB;
        final prodPadded = prod.toString().padLeft(2, '0');
        final startPos = posA + posB;
        final startRodIdx = (rods - 1 - startPos).clamp(0, rods - 1);
        final nextRodIdx = (startRodIdx - 1).clamp(0, rods - 1);
        final startPlace =
            isArabic ? _placeNameAr(startPos) : _placeNameEn(startPos);
        final nextPlace =
            isArabic ? _placeNameAr(startPos + 1) : _placeNameEn(startPos + 1);
        final partialValue = BigInt.from(prod) * ten.pow(startPos);

        // Step 1: announce the digit multiplication & its column placement
        final announceText = isArabic
            ? 'نضرب $dB ($placeBName) × $dA ($placeAName) = $prodPadded. لأن البداية من عمود $startPlace نضع ${prodPadded[1]} في عمود $startPlace و${prodPadded[0]} في عمود $nextPlace (إضافة ${SorobanBoard.formatBigInt(partialValue)}).'
            : 'Multiply $dB ($placeBName) × $dA ($placeAName) = $prodPadded. Starting at $startPlace: put ${prodPadded[1]} in $startPlace and ${prodPadded[0]} in $nextPlace (+${SorobanBoard.formatBigInt(partialValue)}).';

        steps.add(
          SorobanStep(
            rodIndex: startRodIdx,
            highlightRods: {startRodIdx, nextRodIdx},
            equationBadge: '$dB × $dA = $prodPadded  (+$startPlace)',
            description: announceText,
            technique: ComplementTechnique.direct,
            resultBoard: SorobanBoard.fromValue(running, rodCount: rods),
          ),
        );

        // Step 2: add partial product using real Friends of 5 & 10 rules
        final addSteps = SorobanCalculator.explainAddition(
          running,
          partialValue,
          rodCount: rods,
          isArabic: isArabic,
          rightToLeft: true,
        );
        for (final s in addSteps.skip(1)) {
          steps.add(
            SorobanStep(
              rodIndex: s.rodIndex,
              highlightRods: s.effectiveHighlightRods,
              equationBadge:
                  '$dB × $dA = $prodPadded  •  ${s.equationBadge ?? ''}',
              description: isArabic
                  ? 'إضافة ناتج ($dB × $dA = $prodPadded): ${s.description}'
                  : 'Adding ($dB × $dA = $prodPadded): ${s.description}',
              technique: s.technique,
              resultBoard: s.resultBoard,
            ),
          );
        }
        running += partialValue;
      }
    }

    steps.add(
      SorobanStep(
        rodIndex: -1,
        equationBadge: '$aFmt × $bFmt = ${SorobanBoard.formatBigInt(total)}',
        description: isArabic
            ? 'انتهينا! ناتج ضرب $aFmt × $bFmt هو ${SorobanBoard.formatBigInt(total)}.'
            : 'Done! $aFmt × $bFmt = ${SorobanBoard.formatBigInt(total)}.',
        technique: ComplementTechnique.direct,
        resultBoard: SorobanBoard.fromValue(total, rodCount: rods),
      ),
    );
    return steps;
  }

  /// Builds a 3-zone composite board for Division walkthroughs:
  /// `[ Quotient (Left) | Divisor (Middle) | Dividend/Remainder (Right) ]`.
  static SorobanBoard _composeDivisionBoard({
    required int totalRods,
    required int qEnd,
    required int divStart,
    required int divEnd,
    required int remStart,
    required String quotientText,
    required BigInt divisor,
    required String remText,
  }) {
    final rods = List<SorobanRod>.filled(totalRods, const SorobanRod());

    // Quotient zone (left-to-right aligned inside 0..qEnd)
    final cleanQ = quotientText.replaceAll('.', '');
    for (var i = 0; i < cleanQ.length && i <= qEnd; i++) {
      final d = int.tryParse(cleanQ[i]);
      if (d != null) rods[i] = SorobanRod.fromDigit(d);
    }

    // Divisor zone (middle, fixed)
    final dStr = divisor.toString();
    final dLen = divEnd - divStart + 1;
    final paddedD = dStr.padLeft(dLen, '0');
    for (var i = 0; i < dLen; i++) {
      final ch = paddedD[i];
      final d = int.tryParse(ch) ?? 0;
      rods[divStart + i] = SorobanRod.fromDigit(d);
    }

    // Remainder / Dividend zone (right, aligned to right edge)
    final rLen = totalRods - remStart;
    final paddedR = remText.padLeft(rLen, '0');
    final slice =
        paddedR.length > rLen ? paddedR.substring(paddedR.length - rLen) : paddedR;
    for (var i = 0; i < slice.length; i++) {
      final d = int.tryParse(slice[i]) ?? 0;
      rods[remStart + i] = SorobanRod.fromDigit(d);
    }

    return SorobanBoard(rods);
  }

  /// Detailed 3-zone Soroban division walkthrough with **Smart Rounding
  /// Estimation & Automatic Trial/Revision** (e.g. `22274 ÷ 86 = 259`) plus
  /// step-by-step decimal expansion (`153 ÷ 4 = 38.25`).
  static List<SorobanStep> explainDivision(
    BigInt dividend,
    BigInt divisor, {
    int decimalPlaces = 0,
    int? rodCount,
    bool isArabic = true,
  }) {
    if (divisor <= BigInt.zero) {
      throw ArgumentError('Divisor must be positive.');
    }
    final dividendStr = dividend.toString();
    final divisorStr = divisor.toString();
    final safeDecimals = decimalPlaces.clamp(0, 2);

    // Reserve 3 clean non-overlapping visual zones on 11..13 rods:
    final divLen = divisorStr.length;
    final remLen = dividendStr.length + (safeDecimals > 0 ? 1 : 0);
    final qLen = math.max(
      dividendStr.length - divLen + 1 + safeDecimals,
      2,
    );
    final neededRods = qLen + 1 + divLen + 1 + remLen;
    final totalRods = (rodCount ?? math.max(11, neededRods))
        .clamp(
          math.max(9, math.min(kMaxSorobanRods, qLen + divLen + remLen)),
          kMaxSorobanRods,
        )
        .toInt();

    final actualRemLen = math.min(remLen, totalRods - 4);
    final remStart = totalRods - actualRemLen;
    final availForQAndDiv = remStart;
    final actualDivLen = math.min(divLen, math.max(1, availForQAndDiv - 3));
    final divEnd = remStart - 2 >= 0 ? remStart - 2 : remStart - 1;
    final divStart = (divEnd - actualDivLen + 1).clamp(1, divEnd).toInt();
    final qEnd = (divStart - 2 >= 0 ? divStart - 2 : divStart - 1)
        .clamp(0, totalRods - 1)
        .toInt();

    final zones = <SorobanZoneLabel>[
      SorobanZoneLabel(
        startRod: 0,
        endRod: qEnd,
        labelAr: 'الإجابة (يسار)',
        labelEn: 'Answer (Left)',
        accentHex: 0xFF1D8A77,
      ),
      SorobanZoneLabel(
        startRod: divStart,
        endRod: divEnd,
        labelAr: 'المقسوم عليه',
        labelEn: 'Divisor',
        accentHex: 0xFFB87D14,
      ),
      SorobanZoneLabel(
        startRod: remStart,
        endRod: totalRods - 1,
        labelAr: 'المسألة / الباقي',
        labelEn: 'Dividend / Rem',
        accentHex: 0xFF1F3A5F,
      ),
    ];

    final divFmt = SorobanBoard.formatBigInt(dividend);
    final dsrFmt = SorobanBoard.formatBigInt(divisor);
    final qRods = {for (var r = 0; r <= qEnd; r++) r};
    final dRods = {for (var r = divStart; r <= divEnd; r++) r};
    final rRods = {for (var r = remStart; r < totalRods; r++) r};

    final steps = <SorobanStep>[
      SorobanStep(
        rodIndex: remStart,
        highlightRods: {...dRods, ...rRods},
        zones: zones,
        equationBadge: '$divFmt ÷ $dsrFmt',
        description: isArabic
            ? 'نقسّم المعداد إلى 3 مناطق: نضع المسألة ($divFmt) على اليمين، والمقسوم عليه ($dsrFmt) في المنتصف، وستظهر الإجابة على اليسار.'
            : 'Split the abacus into 3 zones: dividend ($divFmt) on Right, divisor ($dsrFmt) in Middle, answer builds on Left.',
        technique: ComplementTechnique.initial,
        resultBoard: _composeDivisionBoard(
          totalRods: totalRods,
          qEnd: qEnd,
          divStart: divStart,
          divEnd: divEnd,
          remStart: remStart,
          quotientText: '',
          divisor: divisor,
          remText: dividendStr,
        ),
      ),
    ];

    // Integer long-division digit-by-digit walkthrough
    final digits = dividendStr.split('').map(int.parse).toList();
    var cursor = 0;
    var partial = BigInt.zero;
    final qBuffer = StringBuffer();

    // Step 1: grab minimal prefix >= divisor
    if (dividend < divisor) {
      qBuffer.write('0');
      partial = dividend;
      cursor = digits.length;
    } else {
      while (cursor < digits.length && partial < divisor) {
        partial = partial * BigInt.from(10) + BigInt.from(digits[cursor]);
        cursor++;
      }
      final takenStr = dividendStr.substring(0, cursor);
      if (cursor > 1 && isArabic) {
        final tooSmall = dividendStr.substring(0, cursor - 1);
        steps.add(
          SorobanStep(
            rodIndex: remStart,
            highlightRods: rRods,
            zones: zones,
            equationBadge: '$tooSmall < $dsrFmt → $takenStr',
            description:
                'تحديد الرقم الأول: الـ $tooSmall أصغر من $dsrFmt، فهناخد أول $cursor أرقام: $takenStr.',
            technique: ComplementTechnique.direct,
            resultBoard: _composeDivisionBoard(
              totalRods: totalRods,
              qEnd: qEnd,
              divStart: divStart,
              divEnd: divEnd,
              remStart: remStart,
              quotientText: qBuffer.toString(),
              divisor: divisor,
              remText: '$partial${dividendStr.substring(cursor)}',
            ),
          ),
        );
      } else {
        steps.add(
          SorobanStep(
            rodIndex: remStart,
            highlightRods: rRods,
            zones: zones,
            equationBadge: '$takenStr ÷ $dsrFmt',
            description: isArabic
                ? 'نبدأ بأول جزء قابل للقسمة على $dsrFmt وهو: $takenStr.'
                : 'Start with the first chunk divisible by $dsrFmt: $takenStr.',
            technique: ComplementTechnique.direct,
            resultBoard: _composeDivisionBoard(
              totalRods: totalRods,
              qEnd: qEnd,
              divStart: divStart,
              divEnd: divEnd,
              remStart: remStart,
              quotientText: qBuffer.toString(),
              divisor: divisor,
              remText: '$partial${dividendStr.substring(cursor)}',
            ),
          ),
        );
      }
    }

    var placedDecimals = 0;

    void runOneStep({required bool isDecimal}) {
      final tail = isDecimal ? '' : dividendStr.substring(cursor);
      final currentRemDisplay = '$partial$tail';
      final qPosIdx = qBuffer.toString().replaceAll('.', '').length;
      final qRod = qPosIdx <= qEnd ? qPosIdx : qEnd;

      if (divisor >= BigInt.from(10) && partial >= divisor) {
        // Smart Rounding Estimation!
        final leadDigit = int.parse(divisorStr[0]);
        final secondDigit = int.parse(divisorStr[1]);
        final roundedUp = secondDigit >= 5;
        final approxLead = (roundedUp ? leadDigit + 1 : leadDigit).clamp(1, 10);
        final approxScale = BigInt.from(10).pow(divisorStr.length - 1);
        final approxPartial = partial ~/ approxScale;
        var guess = (approxPartial ~/ BigInt.from(approxLead)).toInt().clamp(1, 9);

        steps.add(
          SorobanStep(
            rodIndex: divStart,
            highlightRods: {...dRods, ...rRods},
            zones: zones,
            decimalPlaces: placedDecimals,
            equationBadge: '$dsrFmt ≈ ${approxLead * approxScale.toInt()}  →  $approxPartial ÷ $approxLead ≈ $guess',
            description: isArabic
                ? 'التقريب الذكي: الرقم التاني في $dsrFmt هو ($secondDigit)${roundedUp ? " كبير، فنقرّبه ونعتبر أول رقم $approxLead في دماغنا" : " صغير، فنخلي أول رقم $approxLead زي ما هو"}. نسأل نفسنا: إيه اللي نضربه في $approxLead يدينا قريب من $approxPartial؟ الإجابة: $guess (لأن $guess × $approxLead = ${guess * approxLead}).'
                : 'Smart rounding: 2nd digit of $dsrFmt is $secondDigit, round lead to $approxLead. What × $approxLead is close to $approxPartial? Try $guess ($guess × $approxLead = ${guess * approxLead}).',
            technique: ComplementTechnique.direct,
            resultBoard: _composeDivisionBoard(
              totalRods: totalRods,
              qEnd: qEnd,
              divStart: divStart,
              divEnd: divEnd,
              remStart: remStart,
              quotientText: qBuffer.toString(),
              divisor: divisor,
              remText: currentRemDisplay,
            ),
          ),
        );

        // Trial & Revision loop (explicitly teaches raising or lowering guess!)
        var guard = 0;
        while (guard < 10) {
          guard++;
          final trialProd = divisor * BigInt.from(guess);
          if (trialProd > partial) {
            final nextGuess = math.max(0, guess - 1);
            steps.add(
              SorobanStep(
                rodIndex: divStart,
                highlightRods: {...dRods, ...rRods},
                zones: zones,
                decimalPlaces: placedDecimals,
                equationBadge: '$guess × $dsrFmt = ${SorobanBoard.formatBigInt(trialProd)} > $partial  →  ↓ $nextGuess',
                description: isArabic
                    ? 'تجربة التخمين ($guess): لو ضربنا $guess × $dsrFmt = ${SorobanBoard.formatBigInt(trialProd)}، وده أكبر من $partial! يبقى التخمين كبير درجة وننزّله نخليه $nextGuess.'
                    : 'Trial $guess: $guess × $dsrFmt = ${SorobanBoard.formatBigInt(trialProd)} > $partial. Too big — lower guess to $nextGuess.',
                technique: ComplementTechnique.direct,
                resultBoard: _composeDivisionBoard(
                  totalRods: totalRods,
                  qEnd: qEnd,
                  divStart: divStart,
                  divEnd: divEnd,
                  remStart: remStart,
                  quotientText: qBuffer.toString(),
                  divisor: divisor,
                  remText: currentRemDisplay,
                ),
              ),
            );
            guess = nextGuess;
            continue;
          }
          final trialRem = partial - trialProd;
          if (trialRem >= divisor) {
            final nextGuess = math.min(9, guess + 1);
            steps.add(
              SorobanStep(
                rodIndex: divStart,
                highlightRods: {...dRods, ...rRods},
                zones: zones,
                decimalPlaces: placedDecimals,
                equationBadge: '$partial − ${SorobanBoard.formatBigInt(trialProd)} = $trialRem ≥ $dsrFmt  →  ↑ $nextGuess',
                description: isArabic
                    ? 'تريكة التصحيح! لو جربنا $guess × $dsrFmt = ${SorobanBoard.formatBigInt(trialProd)} وطرحنا $partial − ${SorobanBoard.formatBigInt(trialProd)} = $trialRem. طالما الباقي ($trialRem) قد المقسوم عليه ($dsrFmt) أو أكبر منه، يبقى التخمين قليل درجة ونرفعه نخليه $nextGuess!'
                    : 'Revision! $guess × $dsrFmt = ${SorobanBoard.formatBigInt(trialProd)}, leaving remainder $trialRem ≥ $dsrFmt. Guess too small — raise to $nextGuess!',
                technique: ComplementTechnique.direct,
                resultBoard: _composeDivisionBoard(
                  totalRods: totalRods,
                  qEnd: qEnd,
                  divStart: divStart,
                  divEnd: divEnd,
                  remStart: remStart,
                  quotientText: qBuffer.toString(),
                  divisor: divisor,
                  remText: currentRemDisplay,
                ),
              ),
            );
            guess = nextGuess;
            continue;
          }
          break;
        }

        // Confirmed digit -> place on Left, multiply & subtract from Right!
        final qDigit = guess;
        final prod = divisor * BigInt.from(qDigit);
        final rem = partial - prod;
        qBuffer.write('$qDigit');

        // Sub-step A: place quotient digit + show multiplication & subtraction
        final subDetails = _describeSubtractionRules(partial, prod, isArabic);
        steps.add(
          SorobanStep(
            rodIndex: qRod,
            highlightRods: {qRod, ...rRods},
            zones: zones,
            decimalPlaces: placedDecimals,
            equationBadge: '$qDigit × $dsrFmt = ${SorobanBoard.formatBigInt(prod)}  •  $partial − ${SorobanBoard.formatBigInt(prod)} = $rem',
            description: isArabic
                ? 'نثبّت الرقم $qDigit في منطقة الإجابة (يسار). نضرب $qDigit × $dsrFmt = ${SorobanBoard.formatBigInt(prod)}، ونطرحه من $partial على اليمين ($subDetails) ← الباقي: $rem.'
                : 'Set $qDigit on Answer zone (Left). $qDigit × $dsrFmt = ${SorobanBoard.formatBigInt(prod)}. Subtract from $partial on Right ($subDetails) → remainder: $rem.',
            technique: ComplementTechnique.tenComplement,
            resultBoard: _composeDivisionBoard(
              totalRods: totalRods,
              qEnd: qEnd,
              divStart: divStart,
              divEnd: divEnd,
              remStart: remStart,
              quotientText: qBuffer.toString(),
              divisor: divisor,
              remText: '$rem$tail',
            ),
          ),
        );
        partial = rem;
      } else {
        // Direct single-digit divisor or partial < divisor (digit is 0)
        final qDigit = (partial ~/ divisor).toInt();
        final prod = divisor * BigInt.from(qDigit);
        final rem = partial - prod;
        qBuffer.write('$qDigit');
        final subDetails = prod > BigInt.zero
            ? _describeSubtractionRules(partial, prod, isArabic)
            : '';

        final msg = qDigit == 0
            ? (isArabic
                ? 'الـ $partial أصغر من $dsrFmt، فنحط 0 في الإجابة (يسار) ونكمّل تنزيل الرقم اللي عليه الدور.'
                : '$partial < $dsrFmt, place 0 in Answer zone (Left) and bring down next digit.')
            : (isArabic
                ? 'أقرب رقم نضربه في $dsrFmt ويدينا $partial أو أقل هو $qDigit (لأن $qDigit × $dsrFmt = ${SorobanBoard.formatBigInt(prod)}). نحط $qDigit على اليسار ونطرح على اليمين ($subDetails) ← الباقي: $rem.'
                : 'Closest multiple of $dsrFmt ≤ $partial is $qDigit ($qDigit × $dsrFmt = ${SorobanBoard.formatBigInt(prod)}). Place $qDigit on Left, subtract on Right ($subDetails) → rem: $rem.');

        steps.add(
          SorobanStep(
            rodIndex: qRod,
            highlightRods: {qRod, ...rRods},
            zones: zones,
            decimalPlaces: placedDecimals,
            equationBadge: qDigit == 0
                ? '$partial < $dsrFmt → 0'
                : '$qDigit × $dsrFmt = ${SorobanBoard.formatBigInt(prod)}  •  $partial − ${SorobanBoard.formatBigInt(prod)} = $rem',
            description: msg,
            technique: prod > BigInt.zero
                ? ComplementTechnique.direct
                : ComplementTechnique.direct,
            resultBoard: _composeDivisionBoard(
              totalRods: totalRods,
              qEnd: qEnd,
              divStart: divStart,
              divEnd: divEnd,
              remStart: remStart,
              quotientText: qBuffer.toString(),
              divisor: divisor,
              remText: '$rem$tail',
            ),
          ),
        );
        partial = rem;
      }
    }

    // Main integer loop
    if (dividend >= divisor) {
      runOneStep(isDecimal: false);
      while (cursor < digits.length) {
        final nextDigit = digits[cursor];
        cursor++;
        partial = partial * BigInt.from(10) + BigInt.from(nextDigit);
        steps.add(
          SorobanStep(
            rodIndex: remStart,
            highlightRods: rRods,
            zones: zones,
            equationBadge: '↓ $nextDigit  →  $partial',
            description: isArabic
                ? 'تنزيل الرقم اللي عليه الدور ($nextDigit) بجانب الباقي، فيصبح الرقم الجديد: $partial.'
                : 'Bring down the next digit ($nextDigit) beside remainder → $partial.',
            technique: ComplementTechnique.direct,
            resultBoard: _composeDivisionBoard(
              totalRods: totalRods,
              qEnd: qEnd,
              divStart: divStart,
              divEnd: divEnd,
              remStart: remStart,
              quotientText: qBuffer.toString(),
              divisor: divisor,
              remText: '$partial${dividendStr.substring(cursor)}',
            ),
          ),
        );
        runOneStep(isDecimal: false);
      }
    }

    // Decimal expansion phase (when remainder != 0 and decimals requested)
    if (partial > BigInt.zero && safeDecimals > 0) {
      qBuffer.write('.');
      steps.add(
        SorobanStep(
          rodIndex: qEnd,
          highlightRods: {...qRods, ...rRods},
          zones: zones,
          decimalPlaces: placedDecimals,
          equationBadge: '${qBuffer.toString()}  (باقي $partial)',
          description: isArabic
              ? 'خلصت الأرقام الصحيحة وتبقى باقي ($partial). نضع العلامة العشرية (.) في الإجابة ونبدأ بإضافة صفر للباقي في كل خطوة عشرية.'
              : 'Integer digits done with remainder $partial. Place a decimal point (.) and append 0 to the remainder.',
          technique: ComplementTechnique.direct,
          resultBoard: _composeDivisionBoard(
            totalRods: totalRods,
            qEnd: qEnd,
            divStart: divStart,
            divEnd: divEnd,
            remStart: remStart,
            quotientText: qBuffer.toString(),
            divisor: divisor,
            remText: '$partial',
          ),
        ),
      );
      for (var d = 0; d < safeDecimals && partial > BigInt.zero; d++) {
        partial = partial * BigInt.from(10);
        placedDecimals++;
        steps.add(
          SorobanStep(
            rodIndex: remStart,
            highlightRods: rRods,
            zones: zones,
            decimalPlaces: placedDecimals,
            equationBadge: '×10  →  $partial ÷ $dsrFmt',
            description: isArabic
                ? 'نضيف صفراً للباقي فيصبح $partial، ثم نقسمه على $dsrFmt.'
                : 'Append 0 to remainder → $partial, then divide by $dsrFmt.',
            technique: ComplementTechnique.direct,
            resultBoard: _composeDivisionBoard(
              totalRods: totalRods,
              qEnd: qEnd,
              divStart: divStart,
              divEnd: divEnd,
              remStart: remStart,
              quotientText: qBuffer.toString(),
              divisor: divisor,
              remText: '$partial',
            ),
          ),
        );
        runOneStep(isDecimal: true);
      }
    }

    final finalQStr = qBuffer.toString();
    steps.add(
      SorobanStep(
        rodIndex: -1,
        highlightRods: qRods,
        zones: zones,
        decimalPlaces: placedDecimals,
        equationBadge: '$divFmt ÷ $dsrFmt = $finalQStr',
        description: partial == BigInt.zero
            ? (isArabic
                ? 'تصفير! انتهت القسمة بدون باقي، والناتج النهائي على اليسار هو: $finalQStr.'
                : 'Remainder is 0! Final answer on Left zone: $finalQStr.')
            : (isArabic
                ? 'الناتج على اليسار هو $finalQStr (تبقى باقي صغير: $partial).'
                : 'Answer on Left zone: $finalQStr (remaining: $partial).'),
        technique: ComplementTechnique.direct,
        resultBoard: _composeDivisionBoard(
          totalRods: totalRods,
          qEnd: qEnd,
          divStart: divStart,
          divEnd: divEnd,
          remStart: remStart,
          quotientText: finalQStr,
          divisor: divisor,
          remText: '$partial',
        ),
      ),
    );
    return steps;
  }

  /// Summarizes the exact column-by-column Friends of 5/10 subtraction rules
  /// executed inside the division right zone.
  static String _describeSubtractionRules(
    BigInt partial,
    BigInt prod,
    bool isArabic,
  ) {
    final rods = math.max(5, partial.toString().length + 1)
        .clamp(kMinSorobanRods, kMaxSorobanRods);
    final subSteps = SorobanCalculator.explainSubtraction(
      partial,
      prod,
      rodCount: rods,
      isArabic: isArabic,
      rightToLeft: true,
    );
    final badges = subSteps
        .skip(1)
        .map((s) => s.equationBadge)
        .whereType<String>()
        .where((s) => s.isNotEmpty)
        .toList();
    if (badges.isEmpty) {
      return isArabic
          ? 'طرح ${SorobanBoard.formatBigInt(prod)}'
          : 'subtract ${SorobanBoard.formatBigInt(prod)}';
    }
    return badges.join('، ');
  }
}
