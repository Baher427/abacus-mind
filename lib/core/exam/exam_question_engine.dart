import 'dart:math';

import '../engine/soroban_board.dart';
import '../engine/soroban_problem_generator.dart';
import '../engine/soroban_rule_engine.dart';
import 'exam_models.dart';
import 'exam_question_validator.dart';

/// Deterministic, seeded exam worksheet generator that reuses [SorobanRuleEngine]
/// and [SorobanProblemGenerator] directly for Abacus rules and standard mult/div.
class ExamQuestionEngine {
  ExamQuestionEngine({Random? random}) : _fallbackRandom = random;

  final Random? _fallbackRandom;

  /// Generates a complete immutable [GeneratedExamSnapshot] honoring exact
  /// section order, exact question counts, and strict mathematical validation.
  GeneratedExamSnapshot generateExam(
    ExamDocumentConfig config, {
    int? seed,
  }) {
    final resolvedSeed = seed ?? DateTime.now().microsecondsSinceEpoch;
    final rng = _fallbackRandom ?? Random(resolvedSeed);
    final sectionSnaps = <GeneratedExamSection>[];
    var globalNumber = 1;

    for (final sec in config.sections) {
      final seen = <String>{};
      final questions = <ExamQuestion>[];
      List<bool>? decimalSlots;
      if (sec.category == ExamCategory.division &&
          sec.constraint.divisionMode != ExamDivisionMode.withRemainder) {
        final decCount = sec.constraint.divisionMode == ExamDivisionMode.exact
            ? 0
            : sec.constraint.decimalQuestionCount.clamp(0, sec.questionCount);
        decimalSlots = List<bool>.generate(
          sec.questionCount,
          (idx) => idx < decCount,
        )..shuffle(rng);
      }
      for (var i = 0; i < sec.questionCount; i++) {
        final q = _generateForSection(
          sec,
          rng: rng,
          globalNumber: globalNumber++,
          sectionNumber: i + 1,
          indexInSection: i,
          avoidSignatures: seen,
          forceDecimal: decimalSlots?[i],
        );
        seen.add(q.signature);
        questions.add(q);
      }
      sectionSnaps.add(
        GeneratedExamSection(
          sectionId: sec.id,
          sectionTitle: sec.title,
          sectionInstructions: sec.instructions,
          category: sec.category,
          displayStyle: sec.displayStyle,
          columnPlacement: sec.columnPlacement,
          questions: questions,
        ),
      );
    }

    return GeneratedExamSnapshot(
      configId: config.id,
      seed: resolvedSeed,
      generatedAtIso: DateTime.now().toIso8601String(),
      sectionSnapshots: sectionSnaps,
    );
  }

  /// Generates one replacement question for single-question re-roll in Step 3.
  ExamQuestion generateSingleQuestion(
    ExamSectionConfig section, {
    required int globalNumber,
    required int sectionNumber,
    int? seed,
    Set<String> avoidSignatures = const {},
  }) {
    final rng = _fallbackRandom ??
        Random(seed ?? DateTime.now().microsecondsSinceEpoch);
    return _generateForSection(
      section,
      rng: rng,
      globalNumber: globalNumber,
      sectionNumber: sectionNumber,
      indexInSection: sectionNumber - 1,
      avoidSignatures: avoidSignatures,
    );
  }

  ExamQuestion _generateForSection(
    ExamSectionConfig section, {
    required Random rng,
    required int globalNumber,
    required int sectionNumber,
    required int indexInSection,
    required Set<String> avoidSignatures,
    bool? forceDecimal,
  }) {
    final c = section.constraint;
    final effectiveCategory = section.category == ExamCategory.mixed
        ? _pickMixedCategory(c, indexInSection)
        : section.category;

    final maxAttempts = 350;
    ExamQuestion? candidate;

    for (var attempt = 0; attempt < maxAttempts; attempt++) {
      candidate = _buildAttempt(
        section: section,
        category: effectiveCategory,
        c: c,
        rng: rng,
        globalNumber: globalNumber,
        sectionNumber: sectionNumber,
        strictMode: attempt < 260,
        forceDecimal: forceDecimal,
      );

      final checkConstraint = section.category == ExamCategory.mixed
          ? c.copyWith(
              carryMode: CarryConstraint.any,
              borrowMode: BorrowConstraint.any,
              useAbacusRules: false,
            )
          : c;
      if (ExamQuestionValidator.validateQuestion(candidate, checkConstraint) !=
          null) {
        continue;
      }
      if (attempt < 220 && avoidSignatures.contains(candidate.signature)) {
        continue;
      }
      return candidate;
    }

    // Constructive guaranteed-valid fallback preserving exact count.
    return _buildConstructiveFallback(
      section: section,
      category: effectiveCategory,
      c: c,
      globalNumber: globalNumber,
      sectionNumber: sectionNumber,
      forceDecimal: forceDecimal,
    );
  }

  ExamCategory _pickMixedCategory(ExamQuestionConstraint c, int index) {
    final list = c.mixedCategories
        .where((e) => e != ExamCategory.mixed)
        .toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    if (list.isEmpty) return ExamCategory.addition;
    return list[index % list.length];
  }

  ExamQuestion _buildAttempt({
    required ExamSectionConfig section,
    required ExamCategory category,
    required ExamQuestionConstraint c,
    required Random rng,
    required int globalNumber,
    required int sectionNumber,
    required bool strictMode,
    bool? forceDecimal,
  }) {
    final id = '${section.id}_q$sectionNumber';
    final isVerticalDefault =
        section.displayStyle == QuestionDisplayStyle.vertical ||
            (c.operandCount > 2) ||
            c.useAbacusRules;

    // 1. Abacus Rule-Based Engine Reuse
    if (c.useAbacusRules &&
        (category == ExamCategory.addition ||
            category == ExamCategory.subtraction)) {
      final ruleEngine = SorobanRuleEngine(rng);
      final rc = c.abacusRuleConfig.copyWith(
        rowCount: c.abacusRuleConfig.rowCount.clamp(2, 15),
        allowSubtraction: category == ExamCategory.subtraction
            ? true
            : c.abacusRuleConfig.allowSubtraction,
      );
      final problem = ruleEngine.generateRuleProblem(
        rc,
        maxRods: kMaxSorobanRods,
        requireTargetRuleHit: strictMode &&
            rc.ruleMode != SorobanRuleMode.allRules &&
            rc.ruleMode != SorobanRuleMode.directOnly,
      );
      return ExamQuestion(
        id: id,
        sectionId: section.id,
        globalNumber: globalNumber,
        sectionNumber: sectionNumber,
        category: category,
        terms: problem.verticalTerms,
        displayExpression: problem.displayExpression,
        answer: problem.answer,
        isVertical: true,
      );
    }

    // 2. Addition (2-operand or multi-number chain)
    if (category == ExamCategory.addition) {
      if (c.operandCount > 2) {
        final (lo, hi) = c.useCustomRange
            ? (c.minFirst, c.maxFirst)
            : ExamQuestionConstraint.rangeForDigits(c.firstDigits);
        final terms = <VerticalTerm>[];
        var sum = BigInt.zero;
        for (var i = 0; i < c.operandCount; i++) {
          final v = _pickInt(rng, max(1, lo), max(1, hi));
          terms.add(VerticalTerm(value: BigInt.from(v)));
          sum += BigInt.from(v);
        }
        final expr =
            terms.map((t) => SorobanBoard.formatBigInt(t.value)).join(' + ');
        return ExamQuestion(
          id: id,
          sectionId: section.id,
          globalNumber: globalNumber,
          sectionNumber: sectionNumber,
          category: ExamCategory.addition,
          terms: terms,
          displayExpression: expr,
          answer: sum,
          isVertical: section.displayStyle != QuestionDisplayStyle.horizontal,
        );
      }

      final a = _pickAddOperand(rng, c.minFirst, c.maxFirst);
      final b = c.carryMode == CarryConstraint.noCarry
          ? _pickNoCarryPartner(rng, a, c.minSecond, c.maxSecond)
          : _pickInt(rng, c.minSecond, c.maxSecond);
      final ba = BigInt.from(a);
      final bb = BigInt.from(b);
      return ExamQuestion(
        id: id,
        sectionId: section.id,
        globalNumber: globalNumber,
        sectionNumber: sectionNumber,
        category: ExamCategory.addition,
        terms: [VerticalTerm(value: ba), VerticalTerm(value: bb)],
        displayExpression:
            '${SorobanBoard.formatBigInt(ba)} + ${SorobanBoard.formatBigInt(bb)}',
        answer: ba + bb,
        isVertical: isVerticalDefault,
      );
    }

    // 3. Subtraction (2-operand or multi-step chain)
    if (category == ExamCategory.subtraction) {
      if (c.operandCount > 2) {
        final (lo, hi) = c.useCustomRange
            ? (c.minFirst, c.maxFirst)
            : ExamQuestionConstraint.rangeForDigits(c.firstDigits);
        final first = _pickInt(rng, max(2, lo), max(2, hi));
        final terms = <VerticalTerm>[VerticalTerm(value: BigInt.from(first))];
        var running = first;
        for (var i = 1; i < c.operandCount; i++) {
          final isSub = i == 1 || rng.nextDouble() < 0.6;
          if (isSub && (c.allowNegativeIntermediate || running > lo)) {
            final maxSub = c.allowNegativeIntermediate
                ? hi
                : min(hi, max(1, running));
            final minSub = min(max(1, lo), maxSub);
            final v = _pickInt(rng, minSub, maxSub);
            terms.add(VerticalTerm(value: BigInt.from(v), isSubtract: true));
            running -= v;
          } else {
            final v = _pickInt(rng, max(1, lo), max(1, hi));
            terms.add(VerticalTerm(value: BigInt.from(v)));
            running += v;
          }
        }
        final expr = terms
            .asMap()
            .entries
            .map(
              (e) => e.key == 0
                  ? SorobanBoard.formatBigInt(e.value.value)
                  : '${e.value.isSubtract ? '−' : '+'} ${SorobanBoard.formatBigInt(e.value.value)}',
            )
            .join(' ');
        return ExamQuestion(
          id: id,
          sectionId: section.id,
          globalNumber: globalNumber,
          sectionNumber: sectionNumber,
          category: ExamCategory.subtraction,
          terms: terms,
          displayExpression: expr,
          answer: BigInt.from(running),
          isVertical: section.displayStyle != QuestionDisplayStyle.horizontal,
        );
      }

      var a = _pickInt(rng, c.minFirst, c.maxFirst);
      var b = c.borrowMode == BorrowConstraint.noBorrow
          ? _pickNoBorrowSubtrahend(rng, a, c.minSecond, c.maxSecond)
          : _pickInt(rng, c.minSecond, c.maxSecond);
      if (!c.allowNegativeResult && b > a) {
        final tmp = a;
        a = b;
        b = tmp;
      }
      final ba = BigInt.from(a);
      final bb = BigInt.from(b);
      return ExamQuestion(
        id: id,
        sectionId: section.id,
        globalNumber: globalNumber,
        sectionNumber: sectionNumber,
        category: ExamCategory.subtraction,
        terms: [
          VerticalTerm(value: ba),
          VerticalTerm(value: bb, isSubtract: true),
        ],
        displayExpression:
            '${SorobanBoard.formatBigInt(ba)} − ${SorobanBoard.formatBigInt(bb)}',
        answer: ba - bb,
        isVertical: isVerticalDefault,
      );
    }

    // 4. Multiplication (reuses SorobanProblemGenerator for digit presets)
    if (category == ExamCategory.multiplication) {
      if (!c.useCustomRange) {
        final gen = SorobanProblemGenerator(rng);
        final p = gen.generateCustomMultiplication(
          firstDigits: c.firstDigits.clamp(1, 5),
          secondDigits: c.secondDigits.clamp(1, 5),
          rodCount: kMaxSorobanRods,
        );
        return ExamQuestion(
          id: id,
          sectionId: section.id,
          globalNumber: globalNumber,
          sectionNumber: sectionNumber,
          category: ExamCategory.multiplication,
          terms: p.verticalTerms,
          displayExpression: p.displayExpression,
          answer: p.answer,
          isVertical: section.displayStyle == QuestionDisplayStyle.vertical,
        );
      }

      final ba = BigInt.from(_pickInt(rng, c.minFirst, c.maxFirst));
      final bb = BigInt.from(_pickInt(rng, c.minSecond, c.maxSecond));
      return ExamQuestion(
        id: id,
        sectionId: section.id,
        globalNumber: globalNumber,
        sectionNumber: sectionNumber,
        category: ExamCategory.multiplication,
        terms: [
          VerticalTerm(value: ba),
          VerticalTerm(value: bb, operatorSymbol: '×'),
        ],
        displayExpression:
            '${SorobanBoard.formatBigInt(ba)} × ${SorobanBoard.formatBigInt(bb)}',
        answer: ba * bb,
        isVertical: section.displayStyle == QuestionDisplayStyle.vertical,
      );
    }

    // 5. Division (exact / terminating decimal / with remainder)
    if (c.divisionMode == ExamDivisionMode.withRemainder) {
      final minD = max(2, c.minSecond);
      final maxD = max(minD, c.maxSecond);
      final divisor = _pickInt(rng, minD, maxD);
      final qMin = max(1, (c.minFirst + divisor - 1) ~/ divisor);
      final qMax = max(qMin, c.maxFirst ~/ divisor);
      final quotient = _pickInt(rng, qMin, qMax);
      final remainder = _pickInt(rng, 1, divisor - 1);
      final dividend = quotient * divisor + remainder;
      final ba = BigInt.from(dividend);
      final bb = BigInt.from(divisor);
      return ExamQuestion(
        id: id,
        sectionId: section.id,
        globalNumber: globalNumber,
        sectionNumber: sectionNumber,
        category: ExamCategory.division,
        terms: [
          VerticalTerm(value: ba),
          VerticalTerm(value: bb, operatorSymbol: '÷'),
        ],
        displayExpression:
            '${SorobanBoard.formatBigInt(ba)} ÷ ${SorobanBoard.formatBigInt(bb)}',
        answer: BigInt.from(quotient),
        remainder: BigInt.from(remainder),
        isVertical: section.displayStyle == QuestionDisplayStyle.vertical,
      );
    }

    final wantDecimal = forceDecimal ??
        (c.divisionMode == ExamDivisionMode.terminatingDecimal &&
            c.decimalQuestionCount > 0);

    if (!c.useCustomRange) {
      final gen = SorobanProblemGenerator(rng);
      if (wantDecimal) {
        for (var tries = 0; tries < 25; tries++) {
          final p = gen.generateCustomDivision(
            dividendDigits: c.firstDigits.clamp(1, 6),
            divisorDigits: c.secondDigits.clamp(1, 5),
            allowDecimals: true,
            rodCount: kMaxSorobanRods,
          );
          if (p.decimalPlaces > 0) {
            return ExamQuestion(
              id: id,
              sectionId: section.id,
              globalNumber: globalNumber,
              sectionNumber: sectionNumber,
              category: ExamCategory.division,
              terms: p.verticalTerms,
              displayExpression: p.displayExpression,
              answer: p.answer,
              decimalPlaces: p.decimalPlaces,
              isVertical: section.displayStyle == QuestionDisplayStyle.vertical,
            );
          }
        }
        // Guaranteed terminating-decimal fallback scaled to digit bounds.
        final (dLo, dHi) =
            ExamQuestionConstraint.rangeForDigits(c.secondDigits.clamp(1, 5));
        final (nLo, nHi) =
            ExamQuestionConstraint.rangeForDigits(c.firstDigits.clamp(1, 6));
        final built = _buildTerminatingDecimalDivision(
          rng: rng,
          minDividend: nLo,
          maxDividend: nHi,
          minDivisor: max(2, dLo),
          maxDivisor: max(2, dHi),
        );
        if (built != null) {
          final (dividend, divisor, scaledAns, dp) = built;
          final ba = BigInt.from(dividend);
          final bb = BigInt.from(divisor);
          return ExamQuestion(
            id: id,
            sectionId: section.id,
            globalNumber: globalNumber,
            sectionNumber: sectionNumber,
            category: ExamCategory.division,
            terms: [
              VerticalTerm(value: ba),
              VerticalTerm(value: bb, operatorSymbol: '÷'),
            ],
            displayExpression:
                '${SorobanBoard.formatBigInt(ba)} ÷ ${SorobanBoard.formatBigInt(bb)}',
            answer: scaledAns,
            decimalPlaces: dp,
            isVertical: section.displayStyle == QuestionDisplayStyle.vertical,
          );
        }
      }
      final p = gen.generateCustomDivision(
        dividendDigits: c.firstDigits.clamp(1, 6),
        divisorDigits: c.secondDigits.clamp(1, 5),
        allowDecimals: false,
        rodCount: kMaxSorobanRods,
      );
      return ExamQuestion(
        id: id,
        sectionId: section.id,
        globalNumber: globalNumber,
        sectionNumber: sectionNumber,
        category: ExamCategory.division,
        terms: p.verticalTerms,
        displayExpression: p.displayExpression,
        answer: p.answer,
        decimalPlaces: 0,
        isVertical: section.displayStyle == QuestionDisplayStyle.vertical,
      );
    }

    // Custom range exact / terminating-decimal division
    if (wantDecimal) {
      final built = _buildTerminatingDecimalDivision(
        rng: rng,
        minDividend: c.minFirst,
        maxDividend: c.maxFirst,
        minDivisor: max(2, c.minSecond),
        maxDivisor: max(2, c.maxSecond),
      );
      if (built != null) {
        final (dividend, divisor, scaledAns, dp) = built;
        final ba = BigInt.from(dividend);
        final bb = BigInt.from(divisor);
        return ExamQuestion(
          id: id,
          sectionId: section.id,
          globalNumber: globalNumber,
          sectionNumber: sectionNumber,
          category: ExamCategory.division,
          terms: [
            VerticalTerm(value: ba),
            VerticalTerm(value: bb, operatorSymbol: '÷'),
          ],
          displayExpression:
              '${SorobanBoard.formatBigInt(ba)} ÷ ${SorobanBoard.formatBigInt(bb)}',
          answer: scaledAns,
          decimalPlaces: dp,
          isVertical: section.displayStyle == QuestionDisplayStyle.vertical,
        );
      }
    }
    final minDiv = max(1, c.minSecond);
    final maxDiv = max(minDiv, c.maxSecond);
    final divisor = _pickInt(rng, minDiv, maxDiv);
    final qMin = max(1, (c.minFirst + divisor - 1) ~/ divisor);
    final qMax = max(qMin, c.maxFirst ~/ divisor);
    final quotient = _pickInt(rng, qMin, qMax);
    final dividend = quotient * divisor;
    final ba = BigInt.from(dividend);
    final bb = BigInt.from(divisor);
    return ExamQuestion(
      id: id,
      sectionId: section.id,
      globalNumber: globalNumber,
      sectionNumber: sectionNumber,
      category: ExamCategory.division,
      terms: [
        VerticalTerm(value: ba),
        VerticalTerm(value: bb, operatorSymbol: '÷'),
      ],
      displayExpression:
          '${SorobanBoard.formatBigInt(ba)} ÷ ${SorobanBoard.formatBigInt(bb)}',
      answer: BigInt.from(quotient),
      isVertical: section.displayStyle == QuestionDisplayStyle.vertical,
    );
  }

  /// Picks a terminating-decimal division (`dividend ÷ divisor`) whose quotient
  /// terminates cleanly in 1..3 decimal places (only prime factors 2 & 5 in the
  /// reduced denominator). Returns `null` if no valid divisor fits the range.
  (int, int, BigInt, int)? _buildTerminatingDecimalDivision({
    required Random rng,
    required int minDividend,
    required int maxDividend,
    required int minDivisor,
    required int maxDivisor,
  }) {
    final loD = max(2, min(minDivisor, maxDivisor));
    final hiD = max(loD, maxDivisor);
    final loN = max(1, min(minDividend, maxDividend));
    final hiN = max(loN, maxDividend);

    final candidates = <int>[];
    final cap = min(hiD, loD + 200);
    for (var d = loD; d <= cap; d++) {
      final dp = _terminatingPlacesForDivisor(d);
      if (dp != null && dp <= 3) candidates.add(d);
    }
    if (candidates.isEmpty) {
      // Sample randomly in very wide custom ranges (e.g. 10..99).
      for (final base in [2, 4, 5, 8, 10, 16, 20, 25, 40, 50, 80, 100, 125, 200]) {
        if (base >= loD && base <= hiD) candidates.add(base);
      }
    }
    if (candidates.isEmpty) return null;

    candidates.shuffle(rng);
    for (final divisor in candidates) {
      for (var tries = 0; tries < 40; tries++) {
        final dividend = _pickInt(rng, loN, hiN);
        final rem = dividend % divisor;
        if (rem == 0) continue;
        final dp = _terminatingPlacesForReduced(dividend, divisor);
        if (dp >= 1 && dp <= 3) {
          final scale = BigInt.from(10).pow(dp);
          final numBig = BigInt.from(dividend) * scale;
          final divBig = BigInt.from(divisor);
          if (numBig % divBig == BigInt.zero) {
            return (dividend, divisor, numBig ~/ divBig, dp);
          }
        }
      }
    }
    return null;
  }

  static int? _terminatingPlacesForDivisor(int d) {
    var x = d;
    var twos = 0;
    var fives = 0;
    while (x % 2 == 0) {
      x ~/= 2;
      twos++;
    }
    while (x % 5 == 0) {
      x ~/= 5;
      fives++;
    }
    if (x != 1) return null;
    return max(twos, fives);
  }

  static int _terminatingPlacesForReduced(int n, int d) {
    var x = d ~/ n.gcd(d);
    var twos = 0;
    var fives = 0;
    while (x % 2 == 0) {
      x ~/= 2;
      twos++;
    }
    while (x % 5 == 0) {
      x ~/= 5;
      fives++;
    }
    if (x != 1) return -1;
    return max(twos, fives);
  }

  ExamQuestion _buildConstructiveFallback({
    required ExamSectionConfig section,
    required ExamCategory category,
    required ExamQuestionConstraint c,
    required int globalNumber,
    required int sectionNumber,
    bool? forceDecimal,
  }) {
    final id = '${section.id}_q${sectionNumber}_fb';
    switch (category) {
      case ExamCategory.addition:
      case ExamCategory.mixed:
        final a = max(1, c.minFirst);
        final b = max(1, c.minSecond);
        final ba = BigInt.from(a);
        final bb = BigInt.from(b);
        return ExamQuestion(
          id: id,
          sectionId: section.id,
          globalNumber: globalNumber,
          sectionNumber: sectionNumber,
          category: ExamCategory.addition,
          terms: [VerticalTerm(value: ba), VerticalTerm(value: bb)],
          displayExpression: '$a + $b',
          answer: ba + bb,
          isVertical: section.displayStyle == QuestionDisplayStyle.vertical,
        );
      case ExamCategory.subtraction:
        final b = max(1, min(c.minSecond, c.maxFirst));
        final a = max(b, c.minFirst);
        final ba = BigInt.from(a);
        final bb = BigInt.from(b);
        return ExamQuestion(
          id: id,
          sectionId: section.id,
          globalNumber: globalNumber,
          sectionNumber: sectionNumber,
          category: ExamCategory.subtraction,
          terms: [
            VerticalTerm(value: ba),
            VerticalTerm(value: bb, isSubtract: true),
          ],
          displayExpression: '$a − $b',
          answer: ba - bb,
          isVertical: section.displayStyle == QuestionDisplayStyle.vertical,
        );
      case ExamCategory.multiplication:
        final a = max(2, c.minFirst);
        final b = max(2, c.minSecond);
        final ba = BigInt.from(a);
        final bb = BigInt.from(b);
        return ExamQuestion(
          id: id,
          sectionId: section.id,
          globalNumber: globalNumber,
          sectionNumber: sectionNumber,
          category: ExamCategory.multiplication,
          terms: [
            VerticalTerm(value: ba),
            VerticalTerm(value: bb, operatorSymbol: '×'),
          ],
          displayExpression: '$a × $b',
          answer: ba * bb,
          isVertical: section.displayStyle == QuestionDisplayStyle.vertical,
        );
      case ExamCategory.division:
        final wantDec = forceDecimal ??
            (c.divisionMode == ExamDivisionMode.terminatingDecimal &&
                c.decimalQuestionCount > 0);
        if (wantDec && c.divisionMode != ExamDivisionMode.withRemainder) {
          final q = max(1, c.minFirst ~/ 2);
          final dividend = q * 2 + 1;
          final ba = BigInt.from(dividend);
          final bb = BigInt.from(2);
          return ExamQuestion(
            id: id,
            sectionId: section.id,
            globalNumber: globalNumber,
            sectionNumber: sectionNumber,
            category: ExamCategory.division,
            terms: [
              VerticalTerm(value: ba),
              VerticalTerm(value: bb, operatorSymbol: '÷'),
            ],
            displayExpression: '$dividend ÷ 2',
            answer: BigInt.from(q * 10 + 5),
            decimalPlaces: 1,
            isVertical: section.displayStyle == QuestionDisplayStyle.vertical,
          );
        }
        final d = max(2, c.minSecond);
        final q = max(2, c.minFirst ~/ d);
        final rem = c.divisionMode == ExamDivisionMode.withRemainder ? 1 : 0;
        final dividend = q * d + rem;
        final ba = BigInt.from(dividend);
        final bb = BigInt.from(d);
        return ExamQuestion(
          id: id,
          sectionId: section.id,
          globalNumber: globalNumber,
          sectionNumber: sectionNumber,
          category: ExamCategory.division,
          terms: [
            VerticalTerm(value: ba),
            VerticalTerm(value: bb, operatorSymbol: '÷'),
          ],
          displayExpression: '$dividend ÷ $d',
          answer: BigInt.from(q),
          remainder: rem > 0 ? BigInt.from(rem) : null,
          isVertical: section.displayStyle == QuestionDisplayStyle.vertical,
        );
    }
  }

  int _pickInt(Random rng, int lo, int hi) {
    final a = min(lo, hi);
    final b = max(lo, hi);
    if (a == b) return a;
    return a + rng.nextInt(b - a + 1);
  }

  int _pickAddOperand(Random rng, int lo, int hi) => _pickInt(rng, lo, hi);

  int _pickNoCarryPartner(Random rng, int a, int minB, int maxB) {
    final lo = min(minB, maxB);
    final hi = max(minB, maxB);
    // Construct digit-by-digit when possible for fast convergence.
    final maxDigits = max(a.toString().length, hi.toString().length);
    for (var tries = 0; tries < 25; tries++) {
      var val = 0;
      var place = 1;
      var remA = a;
      for (var d = 0; d < maxDigits; d++) {
        final da = remA % 10;
        remA ~/= 10;
        final allowedMax = 9 - da;
        final digit = allowedMax <= 0 ? 0 : rng.nextInt(allowedMax + 1);
        val += digit * place;
        place *= 10;
      }
      if (val >= lo && val <= hi) return val;
    }
    return _pickInt(rng, lo, hi);
  }

  int _pickNoBorrowSubtrahend(Random rng, int a, int minB, int maxB) {
    final lo = min(minB, maxB);
    final hi = min(max(minB, maxB), a);
    if (lo > hi) return _pickInt(rng, minB, maxB);
    final digits = a.toString().length;
    for (var tries = 0; tries < 25; tries++) {
      var val = 0;
      var place = 1;
      var remA = a;
      for (var d = 0; d < digits; d++) {
        final da = remA % 10;
        remA ~/= 10;
        final digit = da <= 0 ? 0 : rng.nextInt(da + 1);
        val += digit * place;
        place *= 10;
      }
      if (val >= lo && val <= hi) return val;
    }
    return _pickInt(rng, lo, hi);
  }
}
