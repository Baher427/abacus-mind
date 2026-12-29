import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:abacus_mind/core/engine/achievements_catalog.dart';
import 'package:abacus_mind/core/engine/soroban_board.dart';
import 'package:abacus_mind/core/engine/soroban_curriculum_v10.dart';
import 'package:abacus_mind/core/engine/soroban_problem_generator.dart';
import 'package:abacus_mind/core/engine/soroban_rule_engine.dart';
import 'package:abacus_mind/core/engine/tutorial_curriculum.dart';
import 'package:abacus_mind/core/theme/soroban_theme.dart';
import 'package:abacus_mind/core/theme/stickers_catalog.dart';

void main() {
  group('SorobanProblemGenerator', () {
    test('generates valid exact problems for every operation and difficulty', () {
      final generator = SorobanProblemGenerator(Random(42));
      for (final op in SorobanOperation.values) {
        for (final diff in Difficulty.values) {
          for (var i = 0; i < 15; i++) {
            final p = generator.generate(
              operation: op,
              difficulty: diff,
              rodCount: kMaxSorobanRods,
            );
            expect(p.answer >= BigInt.zero, isTrue);
            expect(p.requiredRods, inInclusiveRange(kMinSorobanRods, kMaxSorobanRods));
            expect(p.answer <= SorobanBoard.maxValueForRods(p.requiredRods), isTrue);
            expect(p.verticalTerms.length, greaterThanOrEqualTo(2));

            if (p.operation == SorobanOperation.verticalChain) {
              var running = BigInt.zero;
              for (var r = 0; r < p.verticalTerms.length; r++) {
                final t = p.verticalTerms[r];
                running = t.isSubtract ? running - t.value : running + t.value;
                expect(running >= BigInt.zero, isTrue);
              }
              expect(running, p.answer);
            } else {
              expect(
                SorobanCalculator.evaluate(p.operation, p.left, p.right),
                p.answer,
              );
              if (p.operation == SorobanOperation.division) {
                expect(p.left % p.right, BigInt.zero);
              }
            }
          }
        }
      }
    });

    test('generates exact 2, 5, 10, 12, and 15-row vertical chains with safe fixed rods', () {
      final generator = SorobanProblemGenerator(Random(7));
      for (final rows in [2, 5, 10, 12, 15]) {
        for (final diff in Difficulty.values) {
          final p = generator.generateVerticalChain(
            rowCount: rows,
            difficulty: diff,
          );
          expect(p.verticalTerms.length, rows);
          var running = BigInt.zero;
          var peak = BigInt.zero;
          for (final t in p.verticalTerms) {
            running = t.isSubtract ? running - t.value : running + t.value;
            expect(running >= BigInt.zero, isTrue);
            if (running > peak) peak = running;
          }
          expect(running, p.answer);
          expect(
            SorobanBoard.maxValueForRods(p.requiredRods) >= peak,
            isTrue,
            reason: 'Fixed rods ${p.requiredRods} must hold peak $peak',
          );
        }
      }
    });

    test('runningTotals matches exact cumulative subtotals for vertical chains and is empty for mult/div', () {
      final generator = SorobanProblemGenerator(Random(99));
      final chain = generator.generateVerticalChain(
        rowCount: 10,
        difficulty: Difficulty.medium,
        allowSubtraction: true,
      );
      final totals = chain.runningTotals;
      expect(totals.length, 10);
      var acc = BigInt.zero;
      for (var i = 0; i < chain.verticalTerms.length; i++) {
        final t = chain.verticalTerms[i];
        acc = t.isSubtract ? acc - t.value : acc + t.value;
        expect(totals[i], acc);
      }
      expect(totals.last, chain.answer);

      final mult = generator.generate(
        operation: SorobanOperation.multiplication1Digit,
        difficulty: Difficulty.easy,
      );
      expect(mult.runningTotals, isEmpty);

      final div = generator.generate(
        operation: SorobanOperation.division,
        difficulty: Difficulty.easy,
      );
      expect(div.runningTotals, isEmpty);
    });
  });

  group('TutorialCurriculum V10 (110 lessons / 12 chapters)', () {
    test('contains 12 chapters, 110 unique lessons, sequential unlock, and valid demo frames', () {
      expect(kSorobanChapters110.length, 12);
      expect(kAllSorobanLessons.length, 110);
      expect(kTotalTutorialSteps, 110);

      final seenIds = <String>{};
      for (var i = 0; i < kAllSorobanLessons.length; i++) {
        final l = kAllSorobanLessons[i];
        expect(l.orderIndex, i);
        expect(seenIds.add(l.id), isTrue, reason: 'Duplicate ${l.id}');
        expect(l.demoFrames, isNotEmpty);
        final max = SorobanBoard.maxValueForRods(l.rodCount).toInt();
        for (final f in l.demoFrames) {
          expect(f.boardValue, inInclusiveRange(0, max));
        }
      }

      expect(isLessonUnlocked(0, const {}), isTrue);
      expect(isLessonUnlocked(1, const {}), isFalse);
      expect(isLessonUnlocked(1, {kAllSorobanLessons[0].id}), isTrue);
      expect(isLessonUnlocked(2, {kAllSorobanLessons[0].id}), isFalse);
    });

    test('30 sorted themes and 496 organized kid-safe WebP stickers (6 clean categories)', () {
      expect(kSorobanThemes.length, 30);
      expect(themesForCategory(MaterialCategory.wood).length, 10);
      expect(themesForCategory(MaterialCategory.glass).length, 10);
      expect(themesForCategory(MaterialCategory.ceramic).length, 10);

      expect(kSorobanStickers.length, 496);
      expect(kMixedStickers.length, 496);
      final stickerIds = kSorobanStickers.map((s) => s.id).toSet();
      expect(stickerIds.length, 496);

      // Verify exact counts across 6 clean categories (removed hc/space/jp/award/old math)
      expect(StickerCategory.values.length, 6);
      expect(Directory('assets/stickers/anime').existsSync(), isFalse);
      expect(Directory('assets/stickers/heroes_cartoon').existsSync(), isFalse);
      expect(Directory('assets/stickers/study').existsSync(), isFalse);
      expect(stickersForCategory(StickerCategory.cartoonAnime).length, 230);
      expect(stickersForCategory(StickerCategory.study).length, 80);
      expect(stickersForCategory(StickerCategory.motivation).length, 50);
      expect(stickersForCategory(StickerCategory.animals).length, 50);
      expect(stickersForCategory(StickerCategory.nature).length, 46);
      expect(stickersForCategory(StickerCategory.sweets).length, 40);

      // Safety & quality audit: 100% WebP files on disk, 0 forbidden keywords!
      const forbidden = ['rainbow', 'lgbt', 'pride', 'unicorn', 'vampire', 'alien', 'beer', 'wine', 'kiss'];
      var webpCount = 0;
      for (final s in kSorobanStickers) {
        final lowerEn = s.nameEn.toLowerCase();
        for (final word in forbidden) {
          expect(
            lowerEn.contains(word),
            isFalse,
            reason: '${s.id} (${s.nameEn}) contains forbidden keyword "$word"',
          );
        }
        expect(s.assetPath, isNotNull, reason: '${s.id} must be a WebP asset');
        expect(s.svgMarkup, isNull, reason: '${s.id} must not be a flat SVG');
        webpCount++;
        expect(
          File(s.assetPath!).existsSync(),
          isTrue,
          reason: 'Missing WebP asset file: ${s.assetPath}',
        );
      }
      expect(webpCount, 496);

      // PlacedSticker JSON round-trip check (including visible toggle)
      const placed = PlacedSticker(
        instanceId: 'p1',
        stickerId: 'ca_1',
        x: 0.32,
        y: 0.68,
        scale: 1.4,
        rotation: 0.35,
        opacity: 0.85,
        visible: false,
      );
      final decoded = PlacedSticker.fromJson(placed.toJson());
      expect(decoded.instanceId, 'p1');
      expect(decoded.stickerId, 'ca_1');
      expect(decoded.x, closeTo(0.32, 0.001));
      expect(decoded.y, closeTo(0.68, 0.001));
      expect(decoded.scale, closeTo(1.4, 0.001));
      expect(decoded.rotation, closeTo(0.35, 0.001));
      expect(decoded.opacity, closeTo(0.85, 0.001));
      expect(decoded.visible, isFalse);

      // Legacy migration fallbacks for removed IDs
      expect(findStickerById('hc_1')?.id, 'ca_1');
      expect(findStickerById('hero_1')?.id, 'ca_1');
      expect(findStickerById('cartoon_2')?.id, 'ca_2');
      expect(findStickerById('anime_1')?.id, 'ca_1');
      expect(findStickerById('math_1')?.id, 'study_1');
      expect(findStickerById('space_1')?.id, 'mot_1');
      expect(findStickerById('jp_1')?.id, 'mot_1');
      expect(findStickerById('award_1')?.id, 'mot_1');

      // Verify Chapters 11-12 include Multiplication & Division lessons
      final multLessons = kAllSorobanLessons.where(
        (l) =>
            l.lessonOperation == SorobanOperation.multiplication1Digit ||
            l.lessonOperation == SorobanOperation.multiplication2Digit,
      );
      final divLessons = kAllSorobanLessons.where(
        (l) => l.lessonOperation == SorobanOperation.division,
      );
      expect(multLessons.length, 8);
      expect(divLessons.length, 4);
    });

    test('FULL V16 AUDIT: all vertical-chain lessons hit EXACT taught rule with 0 leaks & 0 zero-terms', () {
      final engine = SorobanRuleEngine(Random(2026));
      for (final lesson in kAllSorobanLessons) {
        if (lesson.isDirectValueMatch ||
            lesson.lessonOperation != SorobanOperation.verticalChain) {
          continue;
        }
        final batch = engine.generateDrillBatch(
          lesson.ruleConfig,
          count: 10,
          requireTargetRuleHit: true,
        );
        expect(batch.length, 10, reason: 'Lesson ${lesson.id}');
        for (final p in batch) {
          final err = SorobanProblemValidator.validate(
            p,
            lesson.ruleConfig,
            requireTargetRuleHit: true,
          );
          expect(
            err,
            isNull,
            reason: 'Lesson ${lesson.id} (${lesson.titleEn}) failed validation: $err',
          );
        }
      }

      // Specifically verify Chapter 9 per-digit demo frames match exact formulas.
      final c9l2 = kAllSorobanLessons.firstWhere((l) => l.id == 'c9_l2');
      expect(c9l2.demoFrames.last.boardValue - c9l2.demoFrames.first.boardValue, 7);
      final c9l3 = kAllSorobanLessons.firstWhere((l) => l.id == 'c9_l3');
      expect(c9l3.demoFrames.last.boardValue - c9l3.demoFrames.first.boardValue, 8);
      final c9l4 = kAllSorobanLessons.firstWhere((l) => l.id == 'c9_l4');
      expect(c9l4.demoFrames.last.boardValue - c9l4.demoFrames.first.boardValue, 9);
      final c9l8 = kAllSorobanLessons.firstWhere((l) => l.id == 'c9_l8');
      expect(c9l8.demoFrames.first.boardValue - c9l8.demoFrames.last.boardValue, 9);

      // Chapter 2 odd lessons titled '+' must NOT allow subtraction.
      final c2l3 = kAllSorobanLessons.firstWhere((l) => l.id == 'c2_l3');
      expect(c2l3.ruleConfig.allowSubtraction, isFalse);
    });
  });

  group('AchievementsCatalog', () {
    test('contains 20 unique badges and unlocks accurately from stats', () {
      expect(kAchievementsCatalog.length, 20);
      final ids = kAchievementsCatalog.map((a) => a.id).toSet();
      expect(ids.length, 20);

      const fresh = PlayerStats();
      for (final a in kAchievementsCatalog) {
        expect(a.isMet(fresh), isFalse);
      }

      final active = const PlayerStats(
        totalProblemsSolved: 15,
        completedTutorialSteps: 110,
        freeTargetSolved: 5,
        bestRelaxStreak: 10,
        easyChallengesWon: 1,
        mediumChallengesWon: 1,
        hardChallengesWon: 1,
        perfectChallenges: 1,
        fastestChallengeSeconds: 32,
        multiplicationSolved: 6,
        divisionSolved: 4,
        themesTried: {'unshu_tsuge', 'kyoto_rosewood', 'midnight_sumi'},
        flashSolved: 10,
        bestFlashStreak: 15,
        flashSessionsCompleted: 3,
        fastFlashSolved: 5,
        ruleDirectSolved: 10,
        ruleSmall5Solved: 15,
        ruleBig10Solved: 15,
      );
      for (final a in kAchievementsCatalog) {
        expect(a.isMet(active), isTrue, reason: '${a.id} should be unlocked');
      }
    });
  });
}
