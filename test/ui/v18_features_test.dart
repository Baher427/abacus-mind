import 'dart:math';

import 'package:abacus_mind/app/app.dart';
import 'package:abacus_mind/core/engine/soroban_problem_generator.dart';
import 'package:abacus_mind/core/engine/soroban_rule_engine.dart';
import 'package:abacus_mind/core/persistence/app_storage.dart';
import 'package:abacus_mind/features/challenge/challenge_setup_screen.dart';
import 'package:abacus_mind/features/flash_anzan/flash_play_screen.dart';
import 'package:abacus_mind/shared/widgets/numeric_bottom_keyboard.dart';
import 'package:abacus_mind/state/app_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppController> _makeController() async {
  SharedPreferences.setMockInitialValues({});
  final storage = await AppStorage.create();
  return AppController(storage);
}

void main() {
  test('Custom Multiplication 1..5 x 1..5 & Division (exact + clean decimals)', () {
    final gen = SorobanProblemGenerator(Random(42));

    for (var d1 = 1; d1 <= 5; d1++) {
      for (var d2 = 1; d2 <= 5; d2++) {
        final p = gen.generateCustomMultiplication(
          firstDigits: d1,
          secondDigits: d2,
        );
        expect(p.left * p.right, p.answer);
        expect(p.requiredRods, inInclusiveRange(7, 13));
      }
    }

    // Exact integer division (allowDecimals: false)
    for (var i = 0; i < 40; i++) {
      final p = gen.generateCustomDivision(
        dividendDigits: 4,
        divisorDigits: 2,
        allowDecimals: false,
      );
      expect(p.decimalPlaces, 0);
      expect(p.left % p.right, BigInt.zero);
      expect(p.left ~/ p.right, p.answer);
    }

    // Clean terminating decimal division (allowDecimals: true)
    for (var i = 0; i < 40; i++) {
      final p = gen.generateCustomDivision(
        dividendDigits: 3,
        divisorDigits: 1,
        allowDecimals: true,
      );
      expect(p.decimalPlaces, inInclusiveRange(1, 2));
      final scale = BigInt.from(10).pow(p.decimalPlaces);
      expect(p.left * scale, p.answer * p.right);
      expect(p.formattedAnswer, contains('.'));
    }
  });

  test('Strict multi-digit rule enforcement hits selected rule 100% of the time', () {
    final engine = SorobanRuleEngine(Random(7));
    for (final digits in [1, 2, 3]) {
      final smallCfg = SorobanRuleConfig(
        digits: digits,
        rowCount: 5,
        ruleMode: SorobanRuleMode.smallFriends5,
        smallFriendsAdd: const {3},
        smallFriendsSub: const {3},
        requiredSmallAdd: const {3},
      );
      for (var i = 0; i < 20; i++) {
        final p = engine.generateRuleProblem(
          smallCfg,
          requireTargetRuleHit: true,
        );
        expect(
          SorobanProblemValidator.validate(
            p,
            smallCfg,
            requireTargetRuleHit: true,
          ),
          isNull,
        );
      }
    }
  });

  testWidgets('Flash Anzan 2 tabs: Training ? -> tap reveal -> hold 2s next', (tester) async {
    final controller = await _makeController();
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bottom_nav_flash')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('flash_tab_training')), findsOneWidget);
    expect(find.byKey(const Key('flash_tab_challenge')), findsOneWidget);

    await tester.tap(find.byKey(const Key('flash_tab_training')));
    await tester.pumpAndSettle();
    expect(controller.flashConfig.playMode, FlashPlayMode.training);

    // Launch Training play directly at 150ms for fast deterministic test.
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(
      MaterialPageRoute(
        builder: (_) => const FlashPlayScreen(
          initialConfig: FlashSessionConfig(
            playMode: FlashPlayMode.training,
            speedMs: 150,
            ruleConfig: SorobanRuleConfig(digits: 1, rowCount: 3),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pump(const Duration(milliseconds: 550));
    await tester.pump();

    // Expect `?` question mark prompt.
    expect(find.byKey(const Key('flash_training_question_mark')), findsOneWidget);

    // Tap to reveal the answer.
    await tester.tap(find.byKey(const Key('flash_training_tap_reveal')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('flash_training_revealed_answer')), findsOneWidget);
    expect(find.byKey(const Key('flash_hold_ring')), findsOneWidget);

    // Hold for 2.1 seconds -> auto-advances back to countdown of next problem!
    final gesture = await tester.startGesture(
      tester.getCenter(find.byKey(const Key('flash_training_hold_area'))),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 2100));
    await gesture.up();
    await tester.pump();

    expect(find.byKey(const Key('flash_training_revealed_answer')), findsNothing);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Root PageView supports deliberate horizontal swipe between tabs', (tester) async {
    final controller = await _makeController();
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('root_tab_pageview')), findsOneWidget);
    expect(find.byKey(const Key('nav_tutorial')), findsOneWidget);

    // Deliberate left fling moves Home -> Flash tab.
    await tester.fling(
      find.byKey(const Key('root_tab_pageview')),
      const Offset(-300, 0),
      1200,
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('flash_tab_training')), findsOneWidget);

    // Challenge setup shows Add/Sub Rules, Multiply, Divide & decimal switch.
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute(builder: (_) => const ChallengeSetupScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('challenge_mode_div')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('challenge_div_decimals_switch')), findsOneWidget);
  });

  testWidgets('Flash Challenge uses full bottom-docked NumericBottomKeyboard', (tester) async {
    final controller = await _makeController();
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(
      MaterialPageRoute(
        builder: (_) => const FlashPlayScreen(
          initialConfig: FlashSessionConfig(
            playMode: FlashPlayMode.challenge,
            inputMode: FlashInputMode.keypad,
            speedMs: 150,
            ruleConfig: SorobanRuleConfig(digits: 1, rowCount: 3),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pump(const Duration(milliseconds: 550));
    await tester.pump();

    expect(find.byType(NumericBottomKeyboard), findsOneWidget);
    expect(find.byKey(const Key('flash_keypad_display')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
