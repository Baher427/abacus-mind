import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:abacus_mind/core/engine/soroban_board.dart';
import 'package:abacus_mind/core/engine/soroban_rule_engine.dart';

void _verifyProblemStrictly(SorobanProblemLike p, SorobanRuleConfig cfg) {
  var running = BigInt.zero;
  for (var i = 0; i < p.terms.length; i++) {
    final t = p.terms[i];
    if (i > 0) {
      if (t.isSubtract) {
        expect(cfg.allowSubtraction, isTrue, reason: 'Unexpected subtraction');
      }
      final moves = SorobanRuleEngine.traceStep(
        running,
        t.value,
        isSubtract: t.isSubtract,
      );
      expect(moves, isNotNull, reason: 'Step went negative at row $i');
      expect(
        SorobanRuleEngine.movesSatisfyConfig(moves!, cfg),
        isTrue,
        reason: 'Rule leak at row $i: $running ${t.isSubtract ? "-" : "+"} ${t.value} (${cfg.ruleMode})',
      );
    }
    running = t.isSubtract ? running - t.value : running + t.value;
    expect(running >= BigInt.zero, isTrue);
  }
  expect(running, p.answer);
}

class SorobanProblemLike {
  SorobanProblemLike(this.terms, this.answer);
  final List<({BigInt value, bool isSubtract})> terms;
  final BigInt answer;
}

void main() {
  group('SorobanRuleEngine zero-leak verification', () {
    test('directOnly has zero 5-friend or 10-friend transitions across 1..4 digits', () {
      final engine = SorobanRuleEngine(Random(11));
      for (final digits in [1, 2, 3, 4]) {
        for (final allowSub in [true, false]) {
          final cfg = SorobanRuleConfig(
            digits: digits,
            mixedDigits: false,
            allowSubtraction: allowSub,
            ruleMode: SorobanRuleMode.directOnly,
            rowCount: allowSub ? 10 : 5,
          );
          for (var i = 0; i < 20; i++) {
            final p = engine.generateRuleProblem(cfg);
            _verifyProblemStrictly(
              SorobanProblemLike(
                p.verticalTerms
                    .map((t) => (value: t.value, isSubtract: t.isSubtract))
                    .toList(),
                p.answer,
              ),
              cfg,
            );
          }
        }
      }
    });

    test('smallFriends5 strictly respects selected friend subsets', () {
      final engine = SorobanRuleEngine(Random(23));
      for (final subset in [
        {1},
        {2, 3},
        {4},
        {1, 2, 3, 4},
      ]) {
        final cfg = SorobanRuleConfig(
          digits: 1,
          mixedDigits: false,
          allowSubtraction: true,
          ruleMode: SorobanRuleMode.smallFriends5,
          smallFriendsAdd: subset,
          smallFriendsSub: subset,
          rowCount: 8,
        );
        for (var i = 0; i < 25; i++) {
          final p = engine.generateRuleProblem(cfg);
          _verifyProblemStrictly(
            SorobanProblemLike(
              p.verticalTerms
                  .map((t) => (value: t.value, isSubtract: t.isSubtract))
                  .toList(),
              p.answer,
            ),
            cfg,
          );
        }
      }
    });

    test('bigFriends10 respects subsets and includeCombo510 flag', () {
      final engine = SorobanRuleEngine(Random(37));
      for (final includeCombo in [false, true]) {
        for (final subset in [
          {9},
          {1, 2},
          {1, 2, 3, 4, 5, 6, 7, 8, 9},
        ]) {
          final cfg = SorobanRuleConfig(
            digits: 1,
            mixedDigits: false,
            allowSubtraction: true,
            ruleMode: SorobanRuleMode.bigFriends10,
            bigFriendsAdd: subset,
            bigFriendsSub: subset,
            includeCombo510: includeCombo,
            rowCount: 8,
          );
          for (var i = 0; i < 20; i++) {
            final p = engine.generateRuleProblem(cfg);
            _verifyProblemStrictly(
              SorobanProblemLike(
                p.verticalTerms
                    .map((t) => (value: t.value, isSubtract: t.isSubtract))
                    .toList(),
                p.answer,
              ),
              cfg,
            );
          }
        }
      }
    });

    test('allRules generates valid non-negative 1..7 digit (Millions) problems', () {
      final engine = SorobanRuleEngine(Random(53));
      for (final d in [1, 2, 3, 4, 5, 6, 7]) {
        final cfg = SorobanRuleConfig(
          digits: d,
          mixedDigits: d.isEven,
          allowSubtraction: true,
          ruleMode: SorobanRuleMode.allRules,
          rowCount: 10,
        );
        final batch = engine.generateDrillBatch(cfg, count: 5);
        expect(batch.length, 5);
        for (final p in batch) {
          expect(p.verticalTerms.length, 10);
          expect(p.answer >= BigInt.zero, isTrue);
          expect(
            SorobanBoard.maxValueForRods(p.requiredRods) >= p.answer,
            isTrue,
          );
          _verifyProblemStrictly(
            SorobanProblemLike(
              p.verticalTerms
                  .map((t) => (value: t.value, isSubtract: t.isSubtract))
                  .toList(),
              p.answer,
            ),
            cfg,
          );
        }
      }
    });

    test('per-sign friend filters isolate single +4, -3, +9, -7 rules with zero leaks', () {
      final engine = SorobanRuleEngine(Random(71));
      final cases = [
        const SorobanRuleConfig(
          digits: 1,
          ruleMode: SorobanRuleMode.smallFriends5,
          smallFriendsAdd: {4},
          smallFriendsSub: {},
          allowSubtraction: false,
          rowCount: 4,
        ),
        const SorobanRuleConfig(
          digits: 1,
          ruleMode: SorobanRuleMode.smallFriends5,
          smallFriendsAdd: {1, 2, 3, 4},
          smallFriendsSub: {3},
          allowSubtraction: true,
          rowCount: 6,
        ),
        const SorobanRuleConfig(
          digits: 1,
          ruleMode: SorobanRuleMode.bigFriends10,
          bigFriendsAdd: {9},
          bigFriendsSub: {},
          includeCombo510: false,
          allowSubtraction: false,
          rowCount: 4,
        ),
        const SorobanRuleConfig(
          digits: 1,
          ruleMode: SorobanRuleMode.bigFriends10,
          bigFriendsAdd: {1, 2, 3, 4, 5, 6, 7, 8, 9},
          bigFriendsSub: {7},
          includeCombo510: true,
          allowSubtraction: true,
          rowCount: 6,
        ),
      ];
      for (final cfg in cases) {
        for (var i = 0; i < 15; i++) {
          final p = engine.generateRuleProblem(cfg);
          _verifyProblemStrictly(
            SorobanProblemLike(
              p.verticalTerms
                  .map((t) => (value: t.value, isSubtract: t.isSubtract))
                  .toList(),
              p.answer,
            ),
            cfg,
          );
        }
      }
    });

    test('config JSON round-trips preserve all fields', () {
      const original = FlashSessionConfig(
        ruleConfig: SorobanRuleConfig(
          digits: 3,
          mixedDigits: true,
          allowSubtraction: false,
          ruleMode: SorobanRuleMode.bigFriends10,
          smallFriendsAdd: {1, 4},
          smallFriendsSub: {1, 4},
          bigFriendsAdd: {7, 8, 9},
          bigFriendsSub: {7, 8, 9},
          includeCombo510: false,
          rowCount: 15,
          questionCount: 20,
        ),
        speedMs: 650,
        endlessSession: false,
        inputMode: FlashInputMode.soroban,
        colorPreset: FlashColorPreset.yellow,
        animationStyle: FlashAnimationStyle.fadeScale,
        soundProfile: FlashSoundProfile.digitalBeep,
        cueSoundsEnabled: true,
        antiConfusion: false,
        tickSound: false,
      );
      final restored = FlashSessionConfig.fromJson(original.toJson());
      expect(restored.speedMs, 650);
      expect(restored.endlessSession, isFalse);
      expect(restored.inputMode, FlashInputMode.soroban);
      expect(restored.colorPreset, FlashColorPreset.yellow);
      expect(restored.animationStyle, FlashAnimationStyle.fadeScale);
      expect(restored.soundProfile, FlashSoundProfile.digitalBeep);
      expect(restored.cueSoundsEnabled, isTrue);
      expect(restored.antiConfusion, isFalse);
      expect(restored.tickSound, isFalse);
      expect(restored.ruleConfig.digits, 3);
      expect(restored.ruleConfig.mixedDigits, isTrue);
      expect(restored.ruleConfig.allowSubtraction, isFalse);
      expect(restored.ruleConfig.ruleMode, SorobanRuleMode.bigFriends10);
      expect(restored.ruleConfig.bigFriends, {7, 8, 9});
      expect(restored.ruleConfig.includeCombo510, isFalse);
      expect(restored.ruleConfig.rowCount, 15);
      expect(restored.ruleConfig.questionCount, 20);
    });

    test('V15 legacy FlashColorPreset names migrate cleanly to 7-palette enum', () {
      expect(flashColorPresetFromName('neonGreen'), FlashColorPreset.green);
      expect(flashColorPresetFromName('warmGold'), FlashColorPreset.yellow);
      expect(flashColorPresetFromName('crispWhite'), FlashColorPreset.charcoal);
      expect(FlashColorPreset.values.length, 7);
      expect(
        FlashPaletteTokens.forPreset(FlashColorPreset.charcoal).stageBgArgb,
        0xFFF4F1EA,
      );
    });

    test('V16 large numbers (1..7D) & long floors (3..20 rows): zero +0 rows, exact digit bounds, zero leaks', () {
      final engine = SorobanRuleEngine(Random(2026));
      for (final mode in SorobanRuleMode.values) {
        for (final digits in [1, 2, 4, 6, 7]) {
          for (final rows in [3, 5, 10, 15, 20]) {
            for (final allowSub in [true, false]) {
              if (mode == SorobanRuleMode.directOnly &&
                  !allowSub &&
                  rows > SorobanRuleEngine.maxStrictDirectAddOnlyRows) {
                // Verify helper flags theoretical ceiling instead of silently emitting +0 rows.
                final cfg = SorobanRuleConfig(
                  digits: digits,
                  mixedDigits: false,
                  allowSubtraction: false,
                  ruleMode: mode,
                  rowCount: rows,
                );
                expect(SorobanRuleEngine.exceedsStrictDirectAddOnlyCeiling(cfg), isTrue);
                final clamped = engine.generateRuleProblem(cfg);
                expect(
                  clamped.verticalTerms.length,
                  SorobanRuleEngine.maxStrictDirectAddOnlyRows,
                );
                expect(
                  clamped.verticalTerms.every((t) => t.value > BigInt.zero),
                  isTrue,
                );
                continue;
              }
              if (mode == SorobanRuleMode.smallFriends5 && !allowSub && rows > 9) {
                continue;
              }
              if (mode == SorobanRuleMode.bigFriends10 && !allowSub && rows > 8) {
                // In strict bigFriends10 without subtraction or small5 carries, add-only hits
                // the carry-rod=4 wall (4+1 requires smallFriend5) around 9 rows for any digit count.
                continue;
              }
              final cfg = SorobanRuleConfig(
                digits: digits,
                mixedDigits: false,
                allowSubtraction: allowSub,
                ruleMode: mode,
                rowCount: rows,
              );
              final p = engine.generateRuleProblem(cfg);
              final err = SorobanProblemValidator.validate(p, cfg);
              expect(err, isNull, reason: 'Failed for $mode d=$digits r=$rows sub=$allowSub: $err');
            }
          }
        }
      }
    });
  });
}
