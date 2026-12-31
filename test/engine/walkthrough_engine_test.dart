import 'package:abacus_mind/core/engine/soroban_problem_generator.dart';
import 'package:abacus_mind/core/engine/soroban_walkthrough_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SorobanWalkthroughEngine — teacher-style RTL, Mult & 3-Zone Division', () {
    test('exact voice-note problem #1: 5+10+82-4+79-36+94-85 = 145', () {
      final terms = [
        VerticalTerm(value: BigInt.from(5), isSubtract: false),
        VerticalTerm(value: BigInt.from(10), isSubtract: false),
        VerticalTerm(value: BigInt.from(82), isSubtract: false),
        VerticalTerm(value: BigInt.from(4), isSubtract: true),
        VerticalTerm(value: BigInt.from(79), isSubtract: false),
        VerticalTerm(value: BigInt.from(36), isSubtract: true),
        VerticalTerm(value: BigInt.from(94), isSubtract: false),
        VerticalTerm(value: BigInt.from(85), isSubtract: true),
      ];
      final steps = SorobanWalkthroughEngine.explainVerticalChain(
        terms,
        isArabic: true,
      );
      expect(steps.last.resultBoard.value, BigInt.from(145));
      expect(steps.any((s) => s.description.contains('أصدقاء الخمسة')), isTrue);
      expect(steps.any((s) => s.description.contains('أصدقاء العشرة')), isTrue);
    });

    test('exact voice-note problem #2: 5+61+37-38+92-25+63 = 195 (cascade borrow)', () {
      final terms = [
        VerticalTerm(value: BigInt.from(5), isSubtract: false),
        VerticalTerm(value: BigInt.from(61), isSubtract: false),
        VerticalTerm(value: BigInt.from(37), isSubtract: false),
        VerticalTerm(value: BigInt.from(38), isSubtract: true),
        VerticalTerm(value: BigInt.from(92), isSubtract: false),
        VerticalTerm(value: BigInt.from(25), isSubtract: true),
        VerticalTerm(value: BigInt.from(63), isSubtract: false),
      ];
      final steps = SorobanWalkthroughEngine.explainVerticalChain(
        terms,
        isArabic: true,
      );
      expect(steps.last.resultBoard.value, BigInt.from(195));
      // Must narrate cascade borrow over 0 (103 - 8)!
      expect(
        steps.any((s) => s.description.contains('فارغ 0')),
        isTrue,
      );
    });

    test('15-row chain reaching billions validates accurately', () {
      final terms = <VerticalTerm>[
        VerticalTerm(value: BigInt.from(1200000000), isSubtract: false),
        for (var i = 0; i < 14; i++)
          VerticalTerm(
            value: BigInt.from(100000000 + i * 1000000),
            isSubtract: i.isOdd,
          ),
      ];
      final expected = terms.fold<BigInt>(
        BigInt.zero,
        (acc, t) => t.isSubtract ? acc - t.value : acc + t.value,
      );
      final steps = SorobanWalkthroughEngine.explainVerticalChain(
        terms,
        isArabic: true,
      );
      expect(steps.last.resultBoard.value, expected);
      expect(steps.last.resultBoard.rodCount, 10);
    });

    test('Multiplication: 2 x 85 = 170, 34 x 25 = 850, and 06 two-digit padding', () {
      final s1 = SorobanWalkthroughEngine.explainMultiplication(
        BigInt.from(85),
        BigInt.from(2),
        isArabic: true,
      );
      expect(s1.first.resultBoard.value, BigInt.zero);
      expect(s1.last.resultBoard.value, BigInt.from(170));
      expect(s1.any((s) => s.description.contains('العشرات')), isTrue);

      final s2 = SorobanWalkthroughEngine.explainMultiplication(
        BigInt.from(34),
        BigInt.from(25),
        isArabic: true,
      );
      expect(s2.last.resultBoard.value, BigInt.from(850));

      final s3 = SorobanWalkthroughEngine.explainMultiplication(
        BigInt.from(3),
        BigInt.from(2),
        isArabic: true,
      );
      expect(s3.last.resultBoard.value, BigInt.from(6));
      expect(s3.any((s) => s.description.contains('06')), isTrue);
    });

    test('Division: 22274 / 86 = 259 includes smart rounding & raise-guess revision!', () {
      final steps = SorobanWalkthroughEngine.explainDivision(
        BigInt.from(22274),
        BigInt.from(86),
        isArabic: true,
      );
      expect(steps.first.zones.length, 3);
      expect(steps.any((s) => s.description.contains('التقريب الذكي')), isTrue);
      // Must explicitly catch the 774 - 8*86 = 86 trick and raise guess 8 -> 9!
      expect(
        steps.any((s) =>
            s.description.contains('688') && s.description.contains('9')),
        isTrue,
      );
      expect(steps.last.equationBadge, contains('259'));
    });

    test('Division: 184 / 8 = 23 and decimal 153 / 4 = 38.25', () {
      final exact = SorobanWalkthroughEngine.explainDivision(
        BigInt.from(184),
        BigInt.from(8),
        isArabic: true,
      );
      expect(exact.last.equationBadge, contains('23'));

      final dec = SorobanWalkthroughEngine.explainDivision(
        BigInt.from(153),
        BigInt.from(4),
        decimalPlaces: 2,
        isArabic: true,
      );
      expect(dec.any((s) => s.description.contains('العلامة العشرية')), isTrue);
      expect(dec.last.equationBadge, contains('38.25'));
      expect(dec.last.decimalPlaces, 2);
    });
  });
}
