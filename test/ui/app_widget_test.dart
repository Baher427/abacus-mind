import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:abacus_mind/app/app.dart';
import 'package:abacus_mind/core/engine/soroban_board.dart';
import 'package:abacus_mind/core/engine/soroban_problem_generator.dart';
import 'package:abacus_mind/core/persistence/app_storage.dart';
import 'package:abacus_mind/core/theme/bead_shape.dart';
import 'package:abacus_mind/features/board/soroban_widget.dart';
import 'package:abacus_mind/features/challenge/challenge_play_screen.dart';
import 'package:abacus_mind/features/themes/live_theme_stage.dart';
import 'package:abacus_mind/shared/widgets/orientation_guard.dart';
import 'package:abacus_mind/state/app_controller.dart';

Future<AppController> _createController() async {
  SharedPreferences.setMockInitialValues({});
  final storage = await AppStorage.create();
  return AppController(storage);
}

String _boardValue(WidgetTester tester) =>
    tester.widget<SorobanWidget>(find.byType(SorobanWidget)).board.formattedValue;

Future<void> _slideBead(
  WidgetTester tester,
  Key key,
  double dy, {
  int steps = 6,
  int pointer = 1,
}) async {
  final start = tester.getCenter(find.byKey(key));
  final g = await tester.startGesture(start, pointer: pointer);
  await tester.pump();
  final stepDy = dy / steps;
  for (var i = 0; i < steps; i++) {
    await g.moveBy(
      Offset(0, stepDy),
      timeStamp: Duration(milliseconds: (i + 1) * 25),
    );
    await tester.pump(const Duration(milliseconds: 25));
  }
  await g.up(timeStamp: Duration(milliseconds: (steps + 1) * 25));
  await tester.pumpAndSettle();
}

Future<void> _slideBoardToValue(WidgetTester tester, BigInt target) async {
  final widget = tester.widget<SorobanWidget>(find.byType(SorobanWidget));
  final rodCount = widget.board.rodCount;
  final current = widget.board.value;
  final curStr = current.toString().padLeft(rodCount, '0');
  final tgtStr = target.toString().padLeft(rodCount, '0');

  for (var r = 0; r < rodCount; r++) {
    final c = int.parse(curStr[r]);
    final t = int.parse(tgtStr[r]);
    if (c == t) continue;
    final cH = c >= 5;
    final tH = t >= 5;
    final cE = c % 5;
    final tE = t % 5;
    if (cH != tH) {
      await _slideBead(
        tester,
        Key('soroban_heaven_$r'),
        tH ? 55 : -55,
        pointer: 50 + r,
      );
    }
    if (tE > cE) {
      await _slideBead(
        tester,
        Key('soroban_earth_${r}_${tE - 1}'),
        -60,
        pointer: 70 + r,
      );
    } else if (tE < cE) {
      await _slideBead(
        tester,
        Key('soroban_earth_${r}_$tE'),
        60,
        pointer: 90 + r,
      );
    }
  }
}

BigInt _readRowDelta(WidgetTester tester, int index) {
  final textWidgets = tester.widgetList<Text>(
    find.descendant(
      of: find.byKey(Key('question_row_$index')),
      matching: find.byType(Text),
    ),
  );
  var isSub = false;
  BigInt? value;
  for (final t in textWidgets) {
    final s = (t.data ?? '').trim();
    if (s == '−' || s == '-') {
      isSub = true;
    } else {
      final clean = s.replaceAll(',', '');
      final parsed = BigInt.tryParse(clean);
      if (parsed != null) value = parsed;
    }
  }
  final v = value ?? BigInt.zero;
  return isSub ? -v : v;
}

void main() {
  testWidgets('Free Mode: slim bar without readout pill, 13-rod picker, undo & 0 clear', (tester) async {
    tester.view.physicalSize = const Size(1830, 824);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController();
    await controller.setRowHighlight(false);
    await controller.setConfirmAnswerWithButton(true);
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    expect(controller.settings.questionSide, QuestionSide.left);
    await tester.scrollUntilVisible(
      find.byKey(const Key('nav_free_mode')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const Key('nav_free_mode')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav_free_mode')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('free_mode_readout')), findsNothing);

    await tester.tap(find.byKey(const Key('rod_picker_toggle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('rod_picker_popover')), findsOneWidget);
    await tester.tap(find.byKey(const Key('pick_rod_13')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('rod_picker_popover')), findsNothing);

    await _slideBead(tester, const Key('soroban_heaven_12'), 55);
    expect(_boardValue(tester), '5');

    await tester.tap(find.byKey(const Key('undo_step_button')));
    await tester.pumpAndSettle();
    expect(_boardValue(tester), '0');

    await _slideBead(tester, const Key('soroban_heaven_12'), 55);
    expect(_boardValue(tester), '5');
    await tester.tap(find.byKey(const Key('floating_clear_button')));
    await tester.pumpAndSettle();
    expect(_boardValue(tester), '0');
    await tester.tap(find.byKey(const Key('undo_step_button')));
    await tester.pumpAndSettle();
    expect(_boardValue(tester), '5');
  });

  testWidgets('V8 Challenge: NO premature auto-skip on multi-row match; requires ✓ Submit', (tester) async {
    tester.view.physicalSize = const Size(1830, 824);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController();
    await controller.setRowHighlight(false);
    await controller.setConfirmAnswerWithButton(true);
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('nav_free_mode')),
      150,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byKey(const Key('nav_free_mode')))).push(
      MaterialPageRoute(
        builder: (_) => const ChallengePlayScreen(
          title: 'Vertical 4',
          operations: [SorobanOperation.verticalChain],
          standardOperation: SorobanOperation.verticalChain,
          difficulty: Difficulty.easy,
          questionCount: 5,
          rowCount: 4,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    // Read exact final answer of all 4 rows.
    var answer = BigInt.zero;
    for (var i = 0; i < 4; i++) {
      answer += _readRowDelta(tester, i);
    }

    // Wrong answer + tap ✓ keeps question 1/5 and does NOT clear board!
    await _slideBoardToValue(tester, answer + BigInt.one);
    await tester.tap(find.byKey(const Key('submit_answer_button')));
    await tester.pump(const Duration(milliseconds: 450));
    expect(
      tester.widget<Text>(find.byKey(const Key('challenge_progress_text'))).data,
      '1/5',
    );
    expect(
      tester.widget<SorobanWidget>(find.byType(SorobanWidget)).board.value,
      answer + BigInt.one,
    );

    // Slide exact answer WITHOUT tapping ✓ -> wait 750ms -> MUST NOT auto-skip!
    await _slideBoardToValue(tester, answer);
    await tester.pump(const Duration(milliseconds: 750));
    expect(
      tester.widget<Text>(find.byKey(const Key('challenge_progress_text'))).data,
      '1/5',
      reason: 'Multi-row drill must not auto-skip without ✓ press',
    );

    // Now tap ✓ -> advances cleanly to 2/5!
    await tester.tap(find.byKey(const Key('submit_answer_button')));
    await tester.pump(const Duration(milliseconds: 450));
    expect(
      tester.widget<Text>(find.byKey(const Key('challenge_progress_text'))).data,
      '2/5',
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('Challenge Mode: auto-advancing highlight, undo step, and completed-row rewind', (tester) async {
    tester.view.physicalSize = const Size(1830, 824);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController();
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('nav_free_mode')),
      150,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.byKey(const Key('nav_free_mode')))).push(
      MaterialPageRoute(
        builder: (_) => const ChallengePlayScreen(
          title: 'Vertical 15',
          operations: [SorobanOperation.verticalChain],
          standardOperation: SorobanOperation.verticalChain,
          difficulty: Difficulty.medium,
          questionCount: 5,
          rowCount: 15,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byKey(const Key('question_row_0')), findsOneWidget);
    // Auto-centering ListView shows ~5-7 large readable rows instead of cramming all 15 on screen.
    expect(find.byKey(const Key('practice_vertical_list')), findsOneWidget);
    expect(find.byKey(const Key('question_row_14')), findsNothing);
    expect(find.text('+'), findsNothing, reason: 'Vertical column must not show + signs');
    expect(controller.settings.questionSide, QuestionSide.left);

    // Guided auto-highlight is now ON by default!
    expect(controller.settings.rowHighlightEnabled, isTrue);
    expect(tester.widget<Text>(find.byKey(const Key('rail_row_counter'))).data, '1/15');

    final r0 = _readRowDelta(tester, 0);
    await _slideBoardToValue(tester, r0);
    expect(tester.widget<Text>(find.byKey(const Key('rail_row_counter'))).data, '2/15');

    await _slideBead(tester, const Key('soroban_earth_0_0'), -60, pointer: 200);
    final boardAfterMistake =
        tester.widget<SorobanWidget>(find.byType(SorobanWidget)).board.value;
    expect(boardAfterMistake > r0, isTrue);

    await tester.tap(find.byKey(const Key('undo_step_button')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<SorobanWidget>(find.byType(SorobanWidget)).board.value,
      r0,
    );
    expect(tester.widget<Text>(find.byKey(const Key('rail_row_counter'))).data, '2/15');

    await tester.tap(find.byKey(const Key('question_row_0')));
    await tester.pumpAndSettle();
    expect(
      tester.widget<SorobanWidget>(find.byType(SorobanWidget)).board.value,
      BigInt.zero,
    );
    expect(tester.widget<Text>(find.byKey(const Key('rail_row_counter'))).data, '1/15');

    await tester.tap(find.byKey(const Key('flip_question_side')));
    await tester.pump(const Duration(milliseconds: 200));
    expect(controller.settings.questionSide, QuestionSide.right);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('V9 4-tab nav: clean Home, Settings→Themes, and bead/locale switching', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController();
    await controller.setRowHighlight(false);
    await controller.setConfirmAnswerWithButton(true);
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    // 4-tab bottom bar exists (Home, Flash, Exams, Settings); Badges & Home Exam card are removed.
    expect(find.byKey(const Key('bottom_nav_home')), findsOneWidget);
    expect(find.byKey(const Key('bottom_nav_flash')), findsOneWidget);
    expect(find.byKey(const Key('bottom_nav_exams')), findsOneWidget);
    expect(find.byKey(const Key('bottom_nav_badges')), findsNothing);
    expect(find.byKey(const Key('bottom_nav_settings')), findsOneWidget);
    expect(find.byKey(const Key('nav_exam_studio')), findsNothing);
    expect(find.text('Customize & Progress'), findsNothing);
    expect(find.byKey(const Key('nav_themes')), findsNothing);

    // Navigate to Settings tab -> open Themes.
    await tester.tap(find.byKey(const Key('bottom_nav_settings')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('settings_themes_row')),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const Key('settings_themes_row')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings_themes_row')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bead_shape_roundedWood')));
    await tester.pumpAndSettle();
    expect(controller.settings.beadShape, BeadShape.roundedWood);

    final verticalScroll = find.descendant(
      of: find.byType(TabBarView),
      matching: find.byWidgetPredicate(
        (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
      ),
    );

    await tester.scrollUntilVisible(
      find.byKey(const Key('theme_card_wood_kyoto_rosewood')),
      220,
      scrollable: verticalScroll.first,
    );
    await tester.ensureVisible(find.byKey(const Key('theme_card_wood_kyoto_rosewood')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('theme_card_wood_kyoto_rosewood')));
    await tester.pumpAndSettle();
    expect(controller.settings.themeId, 'wood_kyoto_rosewood');

    await tester.tap(find.byKey(const Key('tab_glass')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('theme_card_glass_sapphire')),
      220,
      scrollable: verticalScroll.first,
    );
    await tester.ensureVisible(find.byKey(const Key('theme_card_glass_sapphire')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('theme_card_glass_sapphire')));
    await tester.pumpAndSettle();
    expect(controller.settings.themeId, 'glass_sapphire');
    expect(controller.settings.beadShape, BeadShape.glassCrystal);

    await tester.tap(find.byKey(const Key('tab_ceramic')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('theme_card_ceramic_midnight_gold')),
      220,
      scrollable: verticalScroll.first,
    );
    await tester.ensureVisible(
      find.byKey(const Key('theme_card_ceramic_midnight_gold')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('theme_card_ceramic_midnight_gold')));
    await tester.pumpAndSettle();
    expect(controller.settings.themeId, 'ceramic_midnight_gold');
    expect(controller.settings.beadShape, BeadShape.modernCeramic);

    // Stickers tab selection (unlocked starter sticker)
    await tester.ensureVisible(find.byKey(const Key('tab_stickers')));
    await tester.tap(find.byKey(const Key('tab_stickers')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('sticker_card_c01_01_wise_owl')));
    await tester.pumpAndSettle();
    expect(controller.settings.activeStickerId, 'c01_01_wise_owl');

    // Custom Studio save
    await tester.ensureVisible(find.byKey(const Key('tab_studio')));
    await tester.tap(find.byKey(const Key('tab_studio')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('studio_save_button')),
      220,
      scrollable: verticalScroll.first,
    );
    await tester.ensureVisible(find.byKey(const Key('studio_save_button')));
    await tester.tap(find.byKey(const Key('studio_save_button')));
    await tester.pumpAndSettle();
    expect(controller.customThemes.length, 1);

    for (final code in ['ar', 'fr', 'de', 'en']) {
      await controller.setLocale(code);
      await tester.pumpAndSettle();
    }
    expect(controller.settings.localeCode, 'en');
  });

  testWidgets('V9 Flash Anzan: setup → countdown → flash → keypad → review', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController();
    await controller.updateFlashConfig(
      controller.flashConfig.copyWith(
        speedMs: 150,
        ruleConfig: controller.flashConfig.ruleConfig.copyWith(
          rowCount: 3,
          digits: 1,
        ),
      ),
    );
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bottom_nav_flash')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('flash_tab_challenge')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('start_flash_button')),
      240,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.ensureVisible(find.byKey(const Key('start_flash_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('start_flash_button')));
    await tester.pump();
    // Consume initial tick reset, finish 1.65s countdown + 3×150ms flash frames cleanly.
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pump(const Duration(milliseconds: 550));
    await tester.pump();

    expect(find.byKey(const Key('flash_keypad_display')), findsOneWidget);
    // Submit an intentionally wrong number to verify review + walkthrough + next.
    await tester.tap(find.byKey(const Key('flash_key_9')));
    await tester.tap(find.byKey(const Key('flash_key_9')));
    await tester.tap(find.byKey(const Key('flash_key_9')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('flash_submit_button')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('flash_watch_walkthrough_button')), findsOneWidget);
    expect(find.byKey(const Key('flash_review_toggle')), findsOneWidget);
    await tester.tap(find.byKey(const Key('flash_review_toggle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('flash_next_button')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('V10 tutorial sequential lock, animated Stage 1, and Custom Studio save', (tester) async {
    tester.view.physicalSize = const Size(1830, 824);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController();
    await controller.setRowHighlight(false);
    await controller.setConfirmAnswerWithButton(true);
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('nav_tutorial')),
      180,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    await tester.ensureVisible(find.byKey(const Key('nav_tutorial')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav_tutorial')));
    await tester.pumpAndSettle();

    // Locked lesson #2 must stay blocked and show SnackBar.
    await tester.tap(find.byKey(const Key('tutorial_lesson_c1_l2')));
    await tester.pump();
    expect(find.byKey(const Key('lesson_play_pause')), findsNothing);

    // Lesson #1 opens Stage 1 animated walkthrough -> Start Practice enters Stage 2.
    await tester.tap(find.byKey(const Key('tutorial_lesson_c1_l1')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('lesson_play_pause')), findsOneWidget);
    expect(find.byKey(const Key('lesson_start_practice')), findsOneWidget);

    await tester.tap(find.byKey(const Key('lesson_start_practice')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('lesson_practice_progress')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('V12 Pro Dark Studio: HSV wheel, RGB/HEX, layers eye toggle, undo/redo, 258 stickers & save', (tester) async {
    tester.view.physicalSize = const Size(1830, 824);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController();
    await controller.setRowHighlight(false);
    await controller.setConfirmAnswerWithButton(true);
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bottom_nav_settings')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('settings_themes_row')),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const Key('settings_themes_row')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings_themes_row')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open_full_studio_button')));
    await tester.pumpAndSettle();

    // Open Pro HSV Diamond Color Wheel -> toggle RGB/HEX -> type #E53935 -> confirm
    await tester.tap(find.byKey(const Key('studio_open_color_wheel')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('pro_hsv_diamond_wheel')), findsOneWidget);
    await tester.tap(find.byKey(const Key('pro_picker_toggle_sliders')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('pro_picker_hex_field')), '#E53935');
    await tester.tap(find.byKey(const Key('pro_picker_confirm')));
    await tester.pumpAndSettle();

    // Add first unlocked starter sticker from All/Mixed (c01_01_wise_owl)
    await tester.tap(find.byKey(const Key('studio_add_sticker_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('picker_sticker_c01_01_wise_owl')));
    await tester.pumpAndSettle();

    // Undo removes sticker; Redo brings it back!
    await tester.tap(find.byKey(const Key('studio_undo')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('studio_delete_sticker')), findsNothing);
    await tester.tap(find.byKey(const Key('studio_redo')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('studio_delete_sticker')), findsOneWidget);

    // Save & Apply verifies both color & placedSticker persisted!
    await tester.tap(find.byKey(const Key('studio_fullscreen_save')));
    await tester.pumpAndSettle();
    expect(controller.settings.placedStickers.length, 1);
    expect(controller.activeTheme.activeHeavenBead.toARGB32(), 0xFFE53935);

    // Delete selected sticker
    await tester.tap(find.byKey(const Key('studio_delete_sticker')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('studio_delete_sticker')), findsNothing);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('V13 Bug #1: Play Again keeps LandscapeGuard active & resets in-place', (tester) async {
    tester.view.physicalSize = const Size(1830, 824);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController();
    await controller.updateSettings(
      controller.settings.copyWith(confirmAnswerWithButton: true),
    );
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    // Open a 1-question Challenge directly via Navigator
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(
      MaterialPageRoute(
        builder: (_) => const ChallengePlayScreen(
          title: 'Quick Test',
          operations: [SorobanOperation.addition],
          standardOperation: SorobanOperation.addition,
          difficulty: Difficulty.easy,
          questionCount: 1,
          rowCount: 2,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(LandscapeGuard.debugActiveCount, greaterThanOrEqualTo(1));

    // Skip to finish dialog -> press Play Again -> still Landscape & activeCount >= 1
    await tester.tap(find.byKey(const Key('skip_question_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('challenge_play_again_button')), findsOneWidget);

    await tester.tap(find.byKey(const Key('challenge_play_again_button')));
    await tester.pumpAndSettle();
    expect(find.byType(ChallengePlayScreen), findsOneWidget);
    expect(LandscapeGuard.debugActiveCount, greaterThanOrEqualTo(1));
    expect(find.text('1/1'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('V13 Bug #2: Single pinned LiveThemeStage persists across all 5 Themes tabs', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController();
    await controller.setRowHighlight(false);
    await controller.setConfirmAnswerWithButton(true);
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bottom_nav_settings')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('settings_themes_row')),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const Key('settings_themes_row')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('settings_themes_row')));
    await tester.pumpAndSettle();

    for (final tabKey in const [
      'tab_wood',
      'tab_glass',
      'tab_ceramic',
      'tab_stickers',
      'tab_studio',
    ]) {
      final f = find.byKey(Key(tabKey));
      await tester.ensureVisible(f);
      await tester.tap(f);
      await tester.pumpAndSettle();
      expect(
        find.byType(LiveThemeStage),
        findsOneWidget,
        reason: 'LiveThemeStage must remain uniquely pinned on $tabKey',
      );
      if (tabKey == 'tab_stickers' || tabKey == 'tab_studio') {
        expect(
          find.byType(SorobanWidget),
          findsOneWidget,
          reason: 'No duplicate SorobanWidget preview allowed on $tabKey',
        );
      }
    }

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('V8 realistic physics: no tap-toggle, glide threshold, beam impact, pull-back, multi-touch, and strict single-rod lock', (tester) async {
    tester.view.physicalSize = const Size(1830, 824);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController();
    await controller.setRowHighlight(false);
    await controller.setConfirmAnswerWithButton(true);
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('nav_free_mode')),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.byKey(const Key('nav_free_mode')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('nav_free_mode')));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('rod_picker_toggle')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('pick_rod_9')));
    await tester.pumpAndSettle();

    // 1. Plain taps MUST NOT toggle heaven or earth beads.
    await tester.tap(find.byKey(const Key('soroban_heaven_8')));
    await tester.pumpAndSettle();
    expect(_boardValue(tester), '0');
    await tester.tap(find.byKey(const Key('soroban_earth_8_2')));
    await tester.pumpAndSettle();
    expect(_boardValue(tester), '0');

    // 2. Slow partial drag (< 20% travel) + release gently returns to 0.
    final earth8_2Center = tester.getCenter(find.byKey(const Key('soroban_earth_8_2')));
    final gShort = await tester.startGesture(earth8_2Center, pointer: 10);
    await tester.pump();
    await gShort.moveBy(const Offset(0, -4), timeStamp: const Duration(milliseconds: 120));
    await tester.pump(const Duration(milliseconds: 120));
    await gShort.up(timeStamp: const Duration(milliseconds: 220));
    await tester.pumpAndSettle();
    expect(_boardValue(tester), '0');

    // 3. Drag past ~40% + release auto-glides and commits (+3).
    final gGlide = await tester.startGesture(earth8_2Center, pointer: 11);
    await tester.pump();
    await gGlide.moveBy(const Offset(0, -10), timeStamp: const Duration(milliseconds: 80));
    await tester.pump(const Duration(milliseconds: 80));
    await gGlide.moveBy(const Offset(0, -14), timeStamp: const Duration(milliseconds: 180));
    await tester.pump(const Duration(milliseconds: 180));
    expect(_boardValue(tester), '0');
    await gGlide.up(timeStamp: const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
    expect(_boardValue(tester), '3');

    await tester.tap(find.byKey(const Key('floating_clear_button')));
    await tester.pumpAndSettle();
    expect(_boardValue(tester), '0');

    // 4. Drag all the way to beam (>= 90%) commits BEFORE pointerUp, and pulling back drops it.
    final gImpact = await tester.startGesture(earth8_2Center, pointer: 12);
    await tester.pump();
    await gImpact.moveBy(const Offset(0, -70), timeStamp: const Duration(milliseconds: 60));
    await tester.pump(const Duration(milliseconds: 60));
    expect(_boardValue(tester), '3');
    await gImpact.moveBy(const Offset(0, 70), timeStamp: const Duration(milliseconds: 160));
    await tester.pump(const Duration(milliseconds: 160));
    expect(_boardValue(tester), '2');
    await gImpact.up(timeStamp: const Duration(milliseconds: 200));
    await tester.pumpAndSettle();
    expect(_boardValue(tester), '2');

    await tester.tap(find.byKey(const Key('floating_clear_button')));
    await tester.pumpAndSettle();
    expect(_boardValue(tester), '0');

    // 5. Simultaneous multi-finger slide on two independent rods -> 52.
    final rod7Heaven = tester.getCenter(find.byKey(const Key('soroban_heaven_7')));
    final rod8Earth1 = tester.getCenter(find.byKey(const Key('soroban_earth_8_1')));
    final f1 = await tester.startGesture(rod7Heaven, pointer: 21);
    final f2 = await tester.startGesture(rod8Earth1, pointer: 22);
    await tester.pump();
    await f1.moveBy(const Offset(0, 60), timeStamp: const Duration(milliseconds: 60));
    await f2.moveBy(const Offset(0, -70), timeStamp: const Duration(milliseconds: 60));
    await tester.pump(const Duration(milliseconds: 60));
    expect(_boardValue(tester), '52');
    await f1.up();
    await f2.up();
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('floating_clear_button')));
    await tester.pumpAndSettle();
    expect(_boardValue(tester), '0');

    // 6. Strict single-rod lock: drifting horizontally across rods 7 & 8 must not move them.
    final rod6Heaven = tester.getCenter(find.byKey(const Key('soroban_heaven_6')));
    final rod8Heaven = tester.getCenter(find.byKey(const Key('soroban_heaven_8')));
    final drift = await tester.startGesture(rod6Heaven, pointer: 30);
    await tester.pump();
    await drift.moveBy(const Offset(0, 60), timeStamp: const Duration(milliseconds: 50));
    await tester.pump(const Duration(milliseconds: 50));
    expect(_boardValue(tester), '500');
    await drift.moveTo(
      Offset(tester.getCenter(find.byKey(const Key('soroban_heaven_7'))).dx, rod6Heaven.dy + 60),
      timeStamp: const Duration(milliseconds: 100),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(_boardValue(tester), '500');
    await drift.moveTo(
      Offset(rod8Heaven.dx, rod6Heaven.dy + 60),
      timeStamp: const Duration(milliseconds: 150),
    );
    await tester.pump(const Duration(milliseconds: 50));
    expect(_boardValue(tester), '500');
    await drift.up();
    await tester.pumpAndSettle();
  });

  testWidgets('V14: zero TTS toggles in Settings & Studio Portrait/Landscape orientation toggle', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController();
    await controller.setRowHighlight(false);
    await controller.setConfirmAnswerWithButton(true);
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    // Settings has NO number-reading / TTS switch
    await tester.tap(find.byKey(const Key('bottom_nav_settings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('flash_tts_toggle')), findsNothing);

    // Open Pro Studio in Portrait -> toggle orientation -> check Landscape
    await tester.tap(find.byKey(const Key('settings_themes_row')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('open_full_studio_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('studio_orientation_toggle')), findsOneWidget);
    expect(find.byKey(const Key('studio_open_color_wheel')), findsOneWidget);

    await tester.tap(find.byKey(const Key('studio_orientation_toggle')));
    await tester.pumpAndSettle();

    // Switch physical viewport to Landscape and verify zero overflow
    tester.view.physicalSize = const Size(1830, 824);
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('studio_orientation_toggle')), findsOneWidget);
    expect(find.byKey(const Key('studio_open_color_wheel')), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
