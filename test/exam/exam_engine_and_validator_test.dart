import 'dart:io';

import 'package:abacus_mind/core/engine/soroban_rule_engine.dart';
import 'package:abacus_mind/core/exam/exam_models.dart';
import 'package:abacus_mind/core/exam/exam_question_engine.dart';
import 'package:abacus_mind/core/exam/exam_question_validator.dart';
import 'package:abacus_mind/core/exam/exam_storage_repository.dart';
import 'package:abacus_mind/features/exam_studio/exam_studio_controller.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ExamQuestionEngine & Validator', () {
    test('all Addition presets generate valid exact answers', () {
      final engine = ExamQuestionEngine();
      for (final preset in ExamQuestionConstraint.presetsForCategory(
        ExamCategory.addition,
      )) {
        final cfg = ExamDocumentConfig(
          id: 't_$preset',
          name: preset,
          metadata: const ExamMetadata(title: 'Add'),
          sections: [
            ExamSectionConfig(
              id: 's1',
              title: preset,
              category: ExamCategory.addition,
              questionCount: 15,
              constraint: ExamQuestionConstraint.forPreset(preset),
            ),
          ],
          createdAtIso: '2026-01-01',
          updatedAtIso: '2026-01-01',
        );
        final snap = engine.generateExam(cfg, seed: 42);
        expect(ExamQuestionValidator.validateSnapshot(snap, cfg), isNull,
            reason: 'Failed preset $preset');
        expect(snap.totalQuestions, 15);
      }
    });

    test('strict carry / noCarry addition constraints hold 100%', () {
      final engine = ExamQuestionEngine();
      for (final mode in [
        CarryConstraint.noCarry,
        CarryConstraint.requireCarry,
      ]) {
        final cfg = ExamDocumentConfig(
          id: 'c_${mode.name}',
          name: 'Carry',
          metadata: const ExamMetadata(),
          sections: [
            ExamSectionConfig(
              id: 's1',
              title: 'Add',
              category: ExamCategory.addition,
              questionCount: 30,
              constraint: ExamQuestionConstraint.forPreset('add_2d_2d')
                  .copyWith(carryMode: mode),
            ),
          ],
          createdAtIso: '2026-01-01',
          updatedAtIso: '2026-01-01',
        );
        final snap = engine.generateExam(cfg, seed: 101);
        expect(ExamQuestionValidator.validateSnapshot(snap, cfg), isNull);
        for (final q in snap.allQuestions) {
          final hasCarry = ExamQuestionValidator.hasAdditionCarry(
            q.terms.map((t) => t.value).toList(),
          );
          if (mode == CarryConstraint.noCarry) expect(hasCarry, isFalse);
          if (mode == CarryConstraint.requireCarry) expect(hasCarry, isTrue);
        }
      }
    });

    test('strict borrow / noBorrow & all Subtraction presets hold 100%', () {
      final engine = ExamQuestionEngine();
      for (final preset in ExamQuestionConstraint.presetsForCategory(
        ExamCategory.subtraction,
      )) {
        final cfg = ExamDocumentConfig(
          id: 't_$preset',
          name: preset,
          metadata: const ExamMetadata(),
          sections: [
            ExamSectionConfig(
              id: 's1',
              title: preset,
              category: ExamCategory.subtraction,
              questionCount: 15,
              constraint: ExamQuestionConstraint.forPreset(preset),
            ),
          ],
          createdAtIso: '2026-01-01',
          updatedAtIso: '2026-01-01',
        );
        final snap = engine.generateExam(cfg, seed: 77);
        expect(ExamQuestionValidator.validateSnapshot(snap, cfg), isNull,
            reason: 'Failed preset $preset');
      }

      for (final mode in [
        BorrowConstraint.noBorrow,
        BorrowConstraint.requireBorrow,
      ]) {
        final cfg = ExamDocumentConfig(
          id: 'b_${mode.name}',
          name: 'Borrow',
          metadata: const ExamMetadata(),
          sections: [
            ExamSectionConfig(
              id: 's1',
              title: 'Sub',
              category: ExamCategory.subtraction,
              questionCount: 30,
              constraint: ExamQuestionConstraint.forPreset('sub_2d_2d')
                  .copyWith(borrowMode: mode),
            ),
          ],
          createdAtIso: '2026-01-01',
          updatedAtIso: '2026-01-01',
        );
        final snap = engine.generateExam(cfg, seed: 202);
        expect(ExamQuestionValidator.validateSnapshot(snap, cfg), isNull);
      }
    });

    test('all Multiplication & Division presets incl. remainders & decimals', () {
      final engine = ExamQuestionEngine();
      for (final preset in [
        ...ExamQuestionConstraint.presetsForCategory(ExamCategory.multiplication),
        ...ExamQuestionConstraint.presetsForCategory(ExamCategory.division),
        'mix_all',
      ]) {
        final cat = preset.startsWith('mul')
            ? ExamCategory.multiplication
            : (preset.startsWith('div')
                ? ExamCategory.division
                : ExamCategory.mixed);
        final cfg = ExamDocumentConfig(
          id: 'md_$preset',
          name: preset,
          metadata: const ExamMetadata(),
          sections: [
            ExamSectionConfig(
              id: 's1',
              title: preset,
              category: cat,
              questionCount: 20,
              constraint: ExamQuestionConstraint.forPreset(preset),
            ),
          ],
          createdAtIso: '2026-01-01',
          updatedAtIso: '2026-01-01',
        );
        final snap = engine.generateExam(cfg, seed: 303);
        expect(ExamQuestionValidator.validateSnapshot(snap, cfg), isNull,
            reason: 'Failed preset $preset');
        expect(
          ExamQuestionConstraint.presetsForCategory(ExamCategory.division)
              .contains('div_remainder'),
          isFalse,
        );
        if (preset == 'div_decimal') {
          for (final q in snap.allQuestions) {
            expect(q.remainder, isNull);
          }
        }
      }
    });

    test('multi-section exact allocation 15+10+12+8=45 & deterministic seed', () {
      final cfg = ExamDocumentConfig(
        id: 'full45',
        name: 'Full 45',
        metadata: const ExamMetadata(title: 'Midterm'),
        targetTotalQuestions: 45,
        sections: [
          ExamSectionConfig(
            id: 'a',
            title: 'Add',
            category: ExamCategory.addition,
            questionCount: 15,
            constraint: ExamQuestionConstraint.forPreset('add_abacus_rules'),
          ),
          ExamSectionConfig(
            id: 's',
            title: 'Sub',
            category: ExamCategory.subtraction,
            questionCount: 10,
            constraint: ExamQuestionConstraint.forPreset('sub_2d_2d'),
          ),
          ExamSectionConfig(
            id: 'm',
            title: 'Mul',
            category: ExamCategory.multiplication,
            questionCount: 12,
            constraint: ExamQuestionConstraint.forPreset('mul_2x1'),
          ),
          ExamSectionConfig(
            id: 'd',
            title: 'Div',
            category: ExamCategory.division,
            questionCount: 8,
            constraint: ExamQuestionConstraint.forPreset('div_3d_1d'),
          ),
        ],
        createdAtIso: '2026-01-01',
        updatedAtIso: '2026-01-01',
      );
      expect(cfg.isAllocationValid, isTrue);
      expect(cfg.allocatedQuestions, 45);
      expect(cfg.remainingQuestions, 0);

      final engine = ExamQuestionEngine();
      final snap1 = engine.generateExam(cfg, seed: 999);
      final snap2 = engine.generateExam(cfg, seed: 999);
      expect(snap1.totalQuestions, 45);
      expect(
        snap1.allQuestions.map((q) => q.signature).toList(),
        snap2.allQuestions.map((q) => q.signature).toList(),
      );
      expect(ExamQuestionValidator.validateSnapshot(snap1, cfg), isNull);
    });

    test('impossible constraints are rejected cleanly before generation', () {
      expect(
        ExamQuestionValidator.validateConstraint(
          const ExamQuestionConstraint(minFirst: 50, maxFirst: 10),
          ExamCategory.addition,
        ),
        isNotNull,
      );
      expect(
        ExamQuestionValidator.validateConstraint(
          const ExamQuestionConstraint(
            minFirst: 8,
            maxFirst: 9,
            minSecond: 8,
            maxSecond: 9,
            carryMode: CarryConstraint.noCarry,
          ),
          ExamCategory.addition,
        ),
        'impossible_no_carry',
      );
      expect(
        ExamQuestionValidator.validateConstraint(
          const ExamQuestionConstraint(
            divisionMode: ExamDivisionMode.withRemainder,
            minSecond: 1,
            maxSecond: 1,
          ),
          ExamCategory.division,
        ),
        'remainder_divisor_too_small',
      );
      expect(
        ExamQuestionValidator.validateConstraint(
          const ExamQuestionConstraint(mixedCategories: {}),
          ExamCategory.mixed,
        ),
        'mixed_empty',
      );
      expect(formatExamNumerals('123.45', ExamNumeralStyle.arabicIndic), '١٢٣.٤٥');
      expect(formatExamNumerals('123.45', ExamNumeralStyle.western), '123.45');
    });

    test('Division decimalQuestionCount supports 0, partial k, and full count without remainders', () {
      final engine = ExamQuestionEngine();
      for (final (mode, reqDec) in [
        (ExamDivisionMode.exact, 0),
        (ExamDivisionMode.terminatingDecimal, 3),
        (ExamDivisionMode.terminatingDecimal, 10),
      ]) {
        final cfg = ExamDocumentConfig(
          id: 'div_${mode.name}_$reqDec',
          name: 'Div test',
          metadata: const ExamMetadata(),
          sections: [
            ExamSectionConfig(
              id: 'div1',
              title: 'القسمة',
              category: ExamCategory.division,
              questionCount: 10,
              displayStyle: QuestionDisplayStyle.horizontal,
              constraint: ExamQuestionConstraint.forPreset('div_3d_1d').copyWith(
                divisionMode: mode,
                decimalQuestionCount: reqDec,
              ),
            ),
          ],
          createdAtIso: '2026-01-01',
          updatedAtIso: '2026-01-01',
        );
        final snap = engine.generateExam(cfg, seed: 404 + reqDec);
        expect(ExamQuestionValidator.validateSnapshot(snap, cfg), isNull,
            reason: 'mode=${mode.name} reqDec=$reqDec');
        final decCount =
            snap.allQuestions.where((q) => q.decimalPlaces > 0).length;
        expect(decCount, reqDec);
        expect(snap.allQuestions.every((q) => q.remainder == null), isTrue);
      }
    });

    test('kSelectableExamCategories and blank config exclude standalone subtraction', () {
      expect(kSelectableExamCategories.contains(ExamCategory.subtraction), isFalse);
      final blank = ExamDocumentConfig.blank(isArabic: true);
      expect(
        blank.sections.any((s) => s.category == ExamCategory.subtraction),
        isFalse,
      );
      expect(blank.metadata.showDuration, isTrue);
      expect(blank.metadata.durationMinutes, isNull);
    });

    test('Abacus rule-based exam delegates to SorobanRuleEngine cleanly', () {
      final cfg = ExamDocumentConfig(
        id: 'abacus_rule',
        name: 'Small5',
        metadata: const ExamMetadata(),
        sections: [
          ExamSectionConfig(
            id: 'r1',
            title: 'Small Friends +4',
            category: ExamCategory.addition,
            questionCount: 10,
            constraint: const ExamQuestionConstraint(
              useAbacusRules: true,
              operandCount: 5,
              abacusRuleConfig: SorobanRuleConfig(
                digits: 1,
                rowCount: 5,
                allowSubtraction: false,
                ruleMode: SorobanRuleMode.smallFriends5,
                smallFriendsAdd: {4},
              ),
            ),
          ),
        ],
        createdAtIso: '2026-01-01',
        updatedAtIso: '2026-01-01',
      );
      final snap = ExamQuestionEngine().generateExam(cfg, seed: 55);
      expect(ExamQuestionValidator.validateSnapshot(snap, cfg), isNull);
    });
  });

  group('ExamStorageRepository & ExamStudioController', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('exam_studio_test_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('save, reopen, duplicate, reorder, reroll & delete round-trip', () async {
      final repo = ExamStorageRepository(rootOverride: tempDir);
      final ctrl = ExamStudioController(repository: repo, initialArabic: true);
      ctrl.startNewExam(
        preset: ExamTemplatePreset.professional,
        isArabic: true,
      );
      final snapBefore = ctrl.ensureSnapshotGenerated(seed: 123);
      final firstGlobalBefore = snapBefore.allQuestions.first.signature;
      await ctrl.saveCurrentExam();

      await ctrl.loadSavedTemplates();
      expect(ctrl.savedTemplates.length, 1);

      // Reorder section 0 -> end and confirm snapshot renumbers contiguously.
      final origFirstSecId = ctrl.config.sections.first.id;
      ctrl.reorderSections(0, ctrl.config.sections.length);
      expect(ctrl.config.sections.last.id, origFirstSecId);
      final snapAfter = ctrl.snapshot!;
      for (var i = 0; i < snapAfter.allQuestions.length; i++) {
        expect(snapAfter.allQuestions[i].globalNumber, i + 1);
      }

      // Single-question reroll updates only that slot.
      ctrl.rerollQuestion(ctrl.config.sections.first.id, 0);
      expect(
        ctrl.snapshot!.allQuestions.first.signature != firstGlobalBefore,
        isTrue,
      );

      // Duplicate & delete
      final savedId = ctrl.savedTemplates.first.id;
      await ctrl.duplicateSavedExam(savedId);
      expect(ctrl.savedTemplates.length, 2);
      await ctrl.deleteSavedExam(savedId);
      expect(ctrl.savedTemplates.length, 1);
    });
  });
}
