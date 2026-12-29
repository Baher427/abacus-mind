import 'package:flutter_test/flutter_test.dart';
import 'package:simple_soroban/core/engine/soroban_board.dart';
import 'package:simple_soroban/core/engine/soroban_rod.dart';

void main() {
  group('SorobanRod', () {
    test('encodes and decodes every digit 0..9 accurately', () {
      for (var d = 0; d <= 9; d++) {
        final rod = SorobanRod.fromDigit(d);
        expect(rod.digitValue, d);
        expect(rod.heavenActive, d >= 5);
        expect(rod.earthActiveCount, d % 5);
      }
    });

    test('rejects out-of-range digits', () {
      expect(() => SorobanRod.fromDigit(-1), throwsRangeError);
      expect(() => SorobanRod.fromDigit(10), throwsRangeError);
    });

    test('authentic earth bead group sliding works both directions', () {
      var rod = const SorobanRod();
      // Tapping bottom earth bead (index 3) pushes all 4 up.
      rod = rod.tapEarthBead(3);
      expect(rod.earthActiveCount, 4);
      expect(rod.digitValue, 4);

      // Tapping second earth bead (index 1) pulls beads 1, 2, 3 down leaving 1 active.
      rod = rod.tapEarthBead(1);
      expect(rod.earthActiveCount, 1);
      expect(rod.digitValue, 1);

      // Toggle heaven bead adds 5.
      rod = rod.toggleHeaven();
      expect(rod.digitValue, 6);

      // Tapping active bead 0 clears all earth beads leaving 5.
      rod = rod.tapEarthBead(0);
      expect(rod.digitValue, 5);
    });
  });

  group('SorobanBoard', () {
    test('round-trips zero, multi-digit, and 13-digit max values', () {
      expect(SorobanBoard.empty(rodCount: 9).value, BigInt.zero);

      final max13 = BigInt.parse('9999999999999');
      final board = SorobanBoard.fromValue(max13, rodCount: 13);
      expect(board.value, max13);
      expect(board.formattedValue, '9,999,999,999,999');
    });

    test('rejects invalid rod counts and overflow values', () {
      expect(() => SorobanBoard.empty(rodCount: 4), throwsRangeError);
      expect(() => SorobanBoard.empty(rodCount: 14), throwsRangeError);
      expect(
        () => SorobanBoard.fromValue(BigInt.from(-1), rodCount: 5),
        throwsRangeError,
      );
      expect(
        () => SorobanBoard.fromValue(BigInt.from(100000), rodCount: 5),
        throwsRangeError,
      );
    });

    test('marks Japanese unit dots every 3rd rod from right', () {
      final board = SorobanBoard.empty(rodCount: 9);
      final dotIndices = [
        for (var i = 0; i < board.rodCount; i++)
          if (board.hasUnitDot(i)) i,
      ];
      // For 9 rods (indices 0..8): units=8, thousands=5, millions=2.
      expect(dotIndices, [2, 5, 8]);
    });
  });

  group('SorobanCalculator', () {
    test('evaluates all basic arithmetic operations and guards invalid inputs', () {
      expect(
        SorobanCalculator.evaluate(
          SorobanOperation.addition,
          BigInt.from(47),
          BigInt.from(38),
        ),
        BigInt.from(85),
      );
      expect(
        SorobanCalculator.evaluate(
          SorobanOperation.subtraction,
          BigInt.from(52),
          BigInt.from(17),
        ),
        BigInt.from(35),
      );
      expect(
        SorobanCalculator.evaluate(
          SorobanOperation.multiplication2Digit,
          BigInt.from(14),
          BigInt.from(12),
        ),
        BigInt.from(168),
      );
      expect(
        SorobanCalculator.evaluate(
          SorobanOperation.division,
          BigInt.from(144),
          BigInt.from(12),
        ),
        BigInt.from(12),
      );
      expect(
        () => SorobanCalculator.evaluate(
          SorobanOperation.division,
          BigInt.from(10),
          BigInt.zero,
        ),
        throwsArgumentError,
      );
      expect(
        () => SorobanCalculator.evaluate(
          SorobanOperation.subtraction,
          BigInt.from(5),
          BigInt.from(9),
        ),
        throwsArgumentError,
      );
    });

    test('explainAddition is exact across direct, 5-comp, 10-comp, and carries', () {
      const cases = [
        (0, 0),
        (2, 2),
        (3, 4),
        (4, 2),
        (7, 5),
        (9, 8),
        (47, 38),
        (99, 1),
        (999, 999),
        (123456, 654321),
      ];
      for (final (a, b) in cases) {
        final steps = SorobanCalculator.explainAddition(
          BigInt.from(a),
          BigInt.from(b),
          rodCount: 9,
        );
        expect(steps.first.resultBoard.value, BigInt.from(a));
        expect(steps.last.resultBoard.value, BigInt.from(a + b));
      }

      // Verify specific pedagogical technique classification.
      final fiveComp = SorobanCalculator.explainAddition(
        BigInt.from(3),
        BigInt.from(4),
      );
      expect(fiveComp.last.technique, ComplementTechnique.fiveComplement);

      final tenComp = SorobanCalculator.explainAddition(
        BigInt.from(9),
        BigInt.from(8),
      );
      expect(tenComp.last.technique, ComplementTechnique.tenComplement);

      final mixedComp = SorobanCalculator.explainAddition(
        BigInt.from(6),
        BigInt.from(7),
      );
      expect(mixedComp.last.technique, ComplementTechnique.mixedComplement);
    });

    test('explainSubtraction is exact across direct, 5-comp, and borrows', () {
      const cases = [
        (0, 0),
        (9, 4),
        (6, 2),
        (52, 17),
        (100, 1),
        (1000, 777),
        (50420, 19875),
      ];
      for (final (a, b) in cases) {
        final steps = SorobanCalculator.explainSubtraction(
          BigInt.from(a),
          BigInt.from(b),
          rodCount: 9,
        );
        expect(steps.first.resultBoard.value, BigInt.from(a));
        expect(steps.last.resultBoard.value, BigInt.from(a - b));
      }

      final fiveBorrow = SorobanCalculator.explainSubtraction(
        BigInt.from(6),
        BigInt.from(2),
      );
      expect(fiveBorrow.last.technique, ComplementTechnique.fiveComplement);

      final tenBorrow = SorobanCalculator.explainSubtraction(
        BigInt.from(11),
        BigInt.from(9),
      );
      expect(tenBorrow.last.technique, ComplementTechnique.tenComplement);

      final mixedBorrow = SorobanCalculator.explainSubtraction(
        BigInt.from(12),
        BigInt.from(7),
      );
      expect(mixedBorrow.last.technique, ComplementTechnique.mixedComplement);
    });
  });
}
