/// One interactive guided step inside a tutorial module.
class TutorialStep {
  const TutorialStep({
    required this.id,
    required this.title,
    required this.instruction,
    required this.hint,
    required this.explanation,
    required this.rodCount,
    required this.initialValue,
    required this.targetValue,
    required this.highlightRodOffsetsFromRight,
  });

  final String id;
  final String title;
  final String instruction;
  final String hint;
  final String explanation;
  final int rodCount;
  final int initialValue;
  final int targetValue;

  /// Highlighted rods indexed from the right (`0` = units, `1` = tens, `2` = hundreds).
  final List<int> highlightRodOffsetsFromRight;

  /// Converts right-based offsets to left-based rod indices for [SorobanBoard].
  Set<int> get highlightRodIndices =>
      highlightRodOffsetsFromRight.map((off) => rodCount - 1 - off).toSet();
}

/// A themed group of interactive soroban tutorial steps.
class TutorialModule {
  const TutorialModule({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.steps,
  });

  final String id;
  final String title;
  final String subtitle;
  final List<TutorialStep> steps;
}

/// Complete 7-module, 21-step Japanese Soroban curriculum.
const List<TutorialModule> kTutorialModules = [
  TutorialModule(
    id: 'basics',
    title: '1. Basics & Bead Values',
    subtitle: 'Read earth beads (1), heaven bead (5), and multi-digit rods',
    steps: [
      TutorialStep(
        id: 'basics_1',
        title: 'Earth Beads (Value 1)',
        instruction: 'Set the number 1 on the units (rightmost) rod.',
        hint: 'Tap the top lower bead to push it up against the beam.',
        explanation: 'Each lower (earth) bead equals 1 when touching the central reckoning beam.',
        rodCount: 5,
        initialValue: 0,
        targetValue: 1,
        highlightRodOffsetsFromRight: [0],
      ),
      TutorialStep(
        id: 'basics_2',
        title: 'Heaven Bead (Value 5)',
        instruction: 'Set the number 5 on the units rod.',
        hint: 'Tap the single upper (heaven) bead to slide it down to the beam.',
        explanation: 'The upper bead equals 5. Pulling it toward the beam activates 5 immediately.',
        rodCount: 5,
        initialValue: 0,
        targetValue: 5,
        highlightRodOffsetsFromRight: [0],
      ),
      TutorialStep(
        id: 'basics_3',
        title: 'Combine Heaven & Earth',
        instruction: 'Set the number 7 on the units rod.',
        hint: 'Push the heaven bead (5) down and 2 earth beads up.',
        explanation: '5 + 2 = 7. Every digit 0–9 has a unique representation on one rod.',
        rodCount: 5,
        initialValue: 0,
        targetValue: 7,
        highlightRodOffsetsFromRight: [0],
      ),
      TutorialStep(
        id: 'basics_4',
        title: 'Two-Digit Numbers',
        instruction: 'Set the number 24.',
        hint: 'Set 2 on the tens rod and 4 on the units rod.',
        explanation: 'Moving left multiplies place value by 10: tens rod (20) + units rod (4) = 24.',
        rodCount: 5,
        initialValue: 0,
        targetValue: 24,
        highlightRodOffsetsFromRight: [1, 0],
      ),
      TutorialStep(
        id: 'basics_5',
        title: 'Place Value with Zero',
        instruction: 'Set the number 308.',
        hint: 'Set 3 on hundreds, leave tens empty (0), and set 8 on units.',
        explanation: 'Empty rods represent 0 placeholders cleanly without extra symbols.',
        rodCount: 5,
        initialValue: 0,
        targetValue: 308,
        highlightRodOffsetsFromRight: [2, 1, 0],
      ),
    ],
  ),
  TutorialModule(
    id: 'direct_add',
    title: '2. Direct Addition',
    subtitle: 'Add beads directly when room exists on the same rod',
    steps: [
      TutorialStep(
        id: 'dadd_1',
        title: 'Direct Earth Add: 2 + 2',
        instruction: 'The board starts at 2. Add 2 to reach 4.',
        hint: 'Push 2 more earth beads up on the units rod.',
        explanation: 'When enough inactive earth beads remain below, add them directly.',
        rodCount: 5,
        initialValue: 2,
        targetValue: 4,
        highlightRodOffsetsFromRight: [0],
      ),
      TutorialStep(
        id: 'dadd_2',
        title: 'Direct Heaven Add: 1 + 5',
        instruction: 'The board starts at 1. Add 5 to reach 6.',
        hint: 'Push the heaven bead down on the units rod.',
        explanation: 'Because the 5-bead is inactive, adding 5 takes just one flick.',
        rodCount: 5,
        initialValue: 1,
        targetValue: 6,
        highlightRodOffsetsFromRight: [0],
      ),
      TutorialStep(
        id: 'dadd_3',
        title: 'Multi-Rod Direct: 13 + 25',
        instruction: 'The board starts at 13. Add 25 to reach 38.',
        hint: 'Add 2 on tens (1→3), then add 5 on units (3→8).',
        explanation: 'Soroban addition works left-to-right: tens first, then ones.',
        rodCount: 5,
        initialValue: 13,
        targetValue: 38,
        highlightRodOffsetsFromRight: [1, 0],
      ),
    ],
  ),
  TutorialModule(
    id: 'five_comp',
    title: '3. Small Friends (5-Complements)',
    subtitle: 'Use +5 − friend when lower beads are full',
    steps: [
      TutorialStep(
        id: 'five_1',
        title: 'Add 4 to 3 (+5 − 1)',
        instruction: 'Board starts at 3. Add 4 to reach 7.',
        hint: 'Only 1 earth bead is free. Use 5-complement: bring 5 down and pull 1 earth bead down.',
        explanation: 'Small Friend of 4 is 1 (4 + 1 = 5). So +4 = +5 − 1.',
        rodCount: 5,
        initialValue: 3,
        targetValue: 7,
        highlightRodOffsetsFromRight: [0],
      ),
      TutorialStep(
        id: 'five_2',
        title: 'Add 2 to 4 (+5 − 3)',
        instruction: 'Board starts at 4. Add 2 to reach 6.',
        hint: 'Bring heaven bead (5) down and pull 3 earth beads down.',
        explanation: 'Small Friend of 2 is 3 (2 + 3 = 5). So +2 = +5 − 3.',
        rodCount: 5,
        initialValue: 4,
        targetValue: 6,
        highlightRodOffsetsFromRight: [0],
      ),
      TutorialStep(
        id: 'five_3',
        title: 'Two-Rod Small Friends: 24 + 13',
        instruction: 'Board starts at 24. Add 13 to reach 37.',
        hint: 'Add 1 on tens (2→3). On units, 4+3 uses +5−2 → 7.',
        explanation: 'Combine direct moves and 5-complements smoothly across rods.',
        rodCount: 5,
        initialValue: 24,
        targetValue: 37,
        highlightRodOffsetsFromRight: [1, 0],
      ),
    ],
  ),
  TutorialModule(
    id: 'ten_comp',
    title: '4. Big Friends (10-Complements)',
    subtitle: 'Carry +10 to the left rod and subtract the complement',
    steps: [
      TutorialStep(
        id: 'ten_1',
        title: 'Add 5 to 7 (+10 − 5)',
        instruction: 'Board starts at 7. Add 5 to reach 12.',
        hint: 'Add 1 to the tens rod and clear the heaven bead (5) on units.',
        explanation: 'Big Friend of 5 is 5 (5 + 5 = 10). So +5 = +10 − 5.',
        rodCount: 5,
        initialValue: 7,
        targetValue: 12,
        highlightRodOffsetsFromRight: [1, 0],
      ),
      TutorialStep(
        id: 'ten_2',
        title: 'Add 8 to 9 (+10 − 2)',
        instruction: 'Board starts at 9. Add 8 to reach 17.',
        hint: 'Add 1 on tens, then pull 2 earth beads down on units.',
        explanation: 'Big Friend of 8 is 2 (8 + 2 = 10). So +8 = +10 − 2.',
        rodCount: 5,
        initialValue: 9,
        targetValue: 17,
        highlightRodOffsetsFromRight: [1, 0],
      ),
      TutorialStep(
        id: 'ten_3',
        title: 'Carry Practice: 47 + 38',
        instruction: 'Board starts at 47. Add 38 to reach 85.',
        hint: 'Tens: 4+3 = 7 (+5−2). Units: 7+8 = +10−2 → tens becomes 8, units 5.',
        explanation: '47 + 30 = 77, then 77 + 8 = 85.',
        rodCount: 5,
        initialValue: 47,
        targetValue: 85,
        highlightRodOffsetsFromRight: [1, 0],
      ),
    ],
  ),
  TutorialModule(
    id: 'subtraction',
    title: '5. Subtraction & Borrowing',
    subtitle: 'Direct removal, 5-complement, and 10-complement borrow',
    steps: [
      TutorialStep(
        id: 'sub_1',
        title: 'Direct Subtract: 9 − 4',
        instruction: 'Board starts at 9. Subtract 4 to reach 5.',
        hint: 'Pull all 4 earth beads down away from the beam.',
        explanation: 'Remove earth beads directly whenever enough are active.',
        rodCount: 5,
        initialValue: 9,
        targetValue: 5,
        highlightRodOffsetsFromRight: [0],
      ),
      TutorialStep(
        id: 'sub_2',
        title: '5-Complement Borrow: 6 − 2',
        instruction: 'Board starts at 6. Subtract 2 to reach 4.',
        hint: 'Push heaven bead up (−5) and push 3 earth beads up (+3).',
        explanation: 'Because only 1 earth bead is active, use −2 = −5 + 3.',
        rodCount: 5,
        initialValue: 6,
        targetValue: 4,
        highlightRodOffsetsFromRight: [0],
      ),
      TutorialStep(
        id: 'sub_3',
        title: '10-Complement Borrow: 52 − 17',
        instruction: 'Board starts at 52. Subtract 17 to reach 35.',
        hint: 'Tens: 5−1 = 4. Units: 2−7 borrows 1 from tens (4→3) and adds 3 (2→5).',
        explanation: '52 − 10 = 42, then 42 − 7 = 42 − 10 + 3 = 35.',
        rodCount: 5,
        initialValue: 52,
        targetValue: 35,
        highlightRodOffsetsFromRight: [1, 0],
      ),
    ],
  ),
  TutorialModule(
    id: 'mult',
    title: '6. Multiplication on Soroban',
    subtitle: 'Build partial products left-to-right and accumulate',
    steps: [
      TutorialStep(
        id: 'mult_1',
        title: 'Basic Product: 6 × 4',
        instruction: 'Calculate 6 × 4 and set the product on the board.',
        hint: '6 × 4 = 24.',
        explanation: 'Single-digit multiplication relies on quick recall and clean bead placement.',
        rodCount: 5,
        initialValue: 0,
        targetValue: 24,
        highlightRodOffsetsFromRight: [1, 0],
      ),
      TutorialStep(
        id: 'mult_2',
        title: 'Two by One Digit: 23 × 3',
        instruction: 'Calculate 23 × 3 on the board.',
        hint: '20 × 3 = 60, plus 3 × 3 = 9 → 69.',
        explanation: 'Multiply left-to-right: add 60 on tens, then add 9 on units.',
        rodCount: 5,
        initialValue: 0,
        targetValue: 69,
        highlightRodOffsetsFromRight: [1, 0],
      ),
      TutorialStep(
        id: 'mult_3',
        title: 'Two by Two Digit: 14 × 12',
        instruction: 'Calculate 14 × 12 on the board.',
        hint: '14 × 10 = 140, plus 14 × 2 = 28 → 168.',
        explanation: 'Accumulate each partial product directly onto the soroban.',
        rodCount: 5,
        initialValue: 0,
        targetValue: 168,
        highlightRodOffsetsFromRight: [2, 1, 0],
      ),
    ],
  ),
  TutorialModule(
    id: 'div',
    title: '7. Division on Soroban',
    subtitle: 'Estimate quotients and subtract multiples cleanly',
    steps: [
      TutorialStep(
        id: 'div_1',
        title: 'Exact Division: 24 ÷ 4',
        instruction: 'Calculate 24 ÷ 4 and set the quotient on the board.',
        hint: 'How many 4s fit into 24? Set 6.',
        explanation: '4 × 6 = 24, so the quotient is 6 with no remainder.',
        rodCount: 5,
        initialValue: 0,
        targetValue: 6,
        highlightRodOffsetsFromRight: [0],
      ),
      TutorialStep(
        id: 'div_2',
        title: 'Two-Digit Quotient: 84 ÷ 7',
        instruction: 'Calculate 84 ÷ 7 and set the quotient.',
        hint: '7 × 10 = 70 (leaves 14); 7 × 2 = 14 → 12.',
        explanation: 'Determine tens digit first (1), then units digit (2).',
        rodCount: 5,
        initialValue: 0,
        targetValue: 12,
        highlightRodOffsetsFromRight: [1, 0],
      ),
      TutorialStep(
        id: 'div_3',
        title: 'Three-Digit Dividend: 144 ÷ 12',
        instruction: 'Calculate 144 ÷ 12 and set the quotient.',
        hint: '12 × 10 = 120 (leaves 24); 12 × 2 = 24 → 12.',
        explanation: 'Subtract 120 from 144 to leave 24, then divide 24 by 12 to finish.',
        rodCount: 5,
        initialValue: 0,
        targetValue: 12,
        highlightRodOffsetsFromRight: [1, 0],
      ),
    ],
  ),
];

/// Total sequential lessons across the V10 12-chapter interactive curriculum (110).
const int kTotalTutorialSteps = 110;
