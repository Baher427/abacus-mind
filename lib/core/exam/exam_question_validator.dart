import '../engine/soroban_board.dart';
import '../engine/soroban_problem_generator.dart';
import '../engine/soroban_rule_engine.dart';
import 'exam_models.dart';

/// Strict mathematical & structural validation gate for Exam Sheet Studio.
class ExamQuestionValidator {
  const ExamQuestionValidator._();

  /// Returns `true` if base-10 column addition between [operands] triggers any carry.
  static bool hasAdditionCarry(List<BigInt> operands) {
    if (operands.length < 2) return false;
    var remaining = operands.map((v) => v.abs()).toList();
    while (remaining.any((v) => v > BigInt.zero)) {
      var colSum = 0;
      for (var i = 0; i < remaining.length; i++) {
        colSum += (remaining[i] % BigInt.from(10)).toInt();
        remaining[i] ~/= BigInt.from(10);
      }
      if (colSum >= 10) return true;
    }
    return false;
  }

  /// Returns `true` if subtracting [sub] from [top] triggers any base-10 borrow.
  static bool hasSubtractionBorrow(BigInt top, BigInt sub) {
    var a = top.abs();
    var b = sub.abs();
    while (b > BigInt.zero) {
      final da = (a % BigInt.from(10)).toInt();
      final db = (b % BigInt.from(10)).toInt();
      if (da < db) return true;
      a ~/= BigInt.from(10);
      b ~/= BigInt.from(10);
    }
    return false;
  }

  /// Pre-validates user constraints before generation so impossible configs
  /// return immediate friendly error keys instead of looping forever.
  static String? validateConstraint(
    ExamQuestionConstraint c,
    ExamCategory category,
  ) {
    if (category == ExamCategory.mixed && c.mixedCategories.isEmpty) {
      return 'mixed_empty';
    }
    if (c.useAbacusRules) {
      return null;
    }
    if (c.minFirst > c.maxFirst) return 'min_gt_max_first';
    if (c.minSecond > c.maxSecond) return 'min_gt_max_second';
    if (c.minFirst < 0 || c.minSecond < 0) return 'negative_bounds';

    if (category == ExamCategory.division) {
      if (c.maxSecond < 1) return 'divisor_zero';
      if (c.divisionMode == ExamDivisionMode.withRemainder && c.maxSecond < 2) {
        return 'remainder_divisor_too_small';
      }
      if (c.useCustomRange && c.maxFirst < c.minSecond) {
        return 'dividend_lt_divisor';
      }
    }

    if (category == ExamCategory.addition &&
        c.carryMode == CarryConstraint.noCarry &&
        c.operandCount == 2) {
      final minA = c.minFirst % 10;
      final minB = c.minSecond % 10;
      if (c.maxFirst < 10 && c.maxSecond < 10 && minA + minB >= 10) {
        return 'impossible_no_carry';
      }
    }

    if (category == ExamCategory.addition &&
        c.carryMode == CarryConstraint.requireCarry &&
        c.operandCount == 2 &&
        c.maxFirst < 5 &&
        c.maxSecond < 5) {
      return 'impossible_require_carry';
    }

    if (category == ExamCategory.subtraction &&
        c.borrowMode == BorrowConstraint.requireBorrow &&
        c.operandCount == 2 &&
        c.maxFirst < 10 &&
        c.maxSecond < 10) {
      return 'impossible_require_borrow';
    }

    if (category == ExamCategory.subtraction &&
        !c.allowNegativeResult &&
        c.operandCount == 2 &&
        c.maxFirst < c.minSecond) {
      return 'impossible_non_negative_sub';
    }

    return null;
  }

  /// Validates a single generated [ExamQuestion] against exact math truth and [c].
  static String? validateQuestion(
    ExamQuestion q,
    ExamQuestionConstraint c,
  ) {
    if (q.terms.isEmpty) return 'empty_terms';

    // Abacus rule delegation
    if (c.useAbacusRules &&
        (q.category == ExamCategory.addition ||
            q.category == ExamCategory.subtraction)) {
      final problem = SorobanProblem(
        id: q.id,
        operation: SorobanOperation.verticalChain,
        left: q.terms.first.value,
        right: q.terms.last.value,
        answer: q.answer,
        hintText: '',
        verticalTerms: q.terms,
        requiredRods: computeRequiredRods(
          [q.answer, ...q.terms.map((t) => t.value)],
        ),
      );
      return SorobanProblemValidator.validate(problem, c.abacusRuleConfig);
    }

    if (q.category == ExamCategory.multiplication) {
      if (q.terms.length != 2) return 'mult_terms_count';
      final expected = q.terms[0].value * q.terms[1].value;
      if (q.answer != expected) return 'mult_wrong_answer';
      return null;
    }

    if (q.category == ExamCategory.division) {
      if (q.terms.length != 2) return 'div_terms_count';
      final dividend = q.terms[0].value;
      final divisor = q.terms[1].value;
      if (divisor <= BigInt.zero) return 'div_by_zero';

      if (q.remainder != null) {
        final rem = q.remainder!;
        if (rem <= BigInt.zero || rem >= divisor) return 'div_bad_remainder';
        if (q.answer * divisor + rem != dividend) {
          return 'div_remainder_mismatch';
        }
        return null;
      }

      if (q.decimalPlaces > 0) {
        final scale = BigInt.from(10).pow(q.decimalPlaces);
        if (q.answer * divisor != dividend * scale) {
          return 'div_decimal_mismatch';
        }
        return null;
      }

      if (dividend % divisor != BigInt.zero || q.answer * divisor != dividend) {
        return 'div_exact_mismatch';
      }
      return null;
    }

    // Addition / Subtraction chains
    var running = BigInt.zero;
    for (var i = 0; i < q.terms.length; i++) {
      final t = q.terms[i];
      running = t.isSubtract ? (running - t.value) : (running + t.value);
      if (!c.allowNegativeIntermediate && running < BigInt.zero) {
        return 'negative_intermediate';
      }
    }
    if (!c.allowNegativeResult && running < BigInt.zero) {
      return 'negative_result';
    }
    if (q.answer != running) return 'add_sub_wrong_answer';

    if (q.category == ExamCategory.addition && q.terms.length >= 2) {
      final hasCarry = hasAdditionCarry(q.terms.map((t) => t.value).toList());
      if (c.carryMode == CarryConstraint.noCarry && hasCarry) {
        return 'carry_violation';
      }
      if (c.carryMode == CarryConstraint.requireCarry && !hasCarry) {
        return 'missing_required_carry';
      }
    }

    if (q.category == ExamCategory.subtraction && q.terms.length == 2) {
      final hasBorrow = hasSubtractionBorrow(q.terms[0].value, q.terms[1].value);
      if (c.borrowMode == BorrowConstraint.noBorrow && hasBorrow) {
        return 'borrow_violation';
      }
      if (c.borrowMode == BorrowConstraint.requireBorrow && !hasBorrow) {
        return 'missing_required_borrow';
      }
    }

    return null;
  }

  /// Validates an entire [GeneratedExamSnapshot] against its [ExamDocumentConfig].
  static String? validateSnapshot(
    GeneratedExamSnapshot snap,
    ExamDocumentConfig config,
  ) {
    if (snap.sectionSnapshots.length != config.sections.length) {
      return 'section_count_mismatch';
    }
    var expectedTotal = 0;
    for (var i = 0; i < config.sections.length; i++) {
      final secCfg = config.sections[i];
      final secSnap = snap.sectionSnapshots[i];
      expectedTotal += secCfg.questionCount;
      if (secSnap.sectionId != secCfg.id) return 'section_order_mismatch';
      if (secSnap.questions.length != secCfg.questionCount) {
        return 'question_count_mismatch_${secCfg.id}';
      }
      for (final q in secSnap.questions) {
        if (secCfg.category != ExamCategory.mixed) {
          final err = validateQuestion(q, secCfg.constraint);
          if (err != null) return '${secCfg.id}:${q.globalNumber}:$err';
        }
      }
      if (secCfg.category == ExamCategory.division &&
          secCfg.constraint.divisionMode != ExamDivisionMode.withRemainder) {
        for (final q in secSnap.questions) {
          if (q.remainder != null) {
            return '${secCfg.id}:${q.globalNumber}:unexpected_remainder';
          }
        }
        if (secCfg.constraint.divisionMode == ExamDivisionMode.exact) {
          for (final q in secSnap.questions) {
            if (q.decimalPlaces > 0) {
              return '${secCfg.id}:${q.globalNumber}:unexpected_decimal';
            }
          }
        } else if (secCfg.constraint.divisionMode ==
                ExamDivisionMode.terminatingDecimal &&
            !secCfg.constraint.useCustomRange) {
          final expectedDec = secCfg.constraint.decimalQuestionCount
              .clamp(0, secCfg.questionCount);
          final actualDec =
              secSnap.questions.where((q) => q.decimalPlaces > 0).length;
          if (actualDec != expectedDec) {
            return '${secCfg.id}:decimal_count_mismatch';
          }
        }
      }
    }
    if (snap.totalQuestions != expectedTotal) return 'total_count_mismatch';
    return null;
  }
}
