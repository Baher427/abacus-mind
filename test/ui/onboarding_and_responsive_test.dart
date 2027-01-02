import 'package:abacus_mind/app/app.dart';
import 'package:abacus_mind/core/engine/soroban_board.dart';
import 'package:abacus_mind/core/persistence/app_storage.dart';
import 'package:abacus_mind/core/theme/soroban_theme.dart';
import 'package:abacus_mind/features/board/soroban_backdrop.dart';
import 'package:abacus_mind/features/board/soroban_widget.dart';
import 'package:abacus_mind/features/themes/abacus_studio_screen.dart';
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
  testWidgets(
      '3-step First-launch wizard: Welcome -> Terms checkbox gates Next -> Customize & Finish',
      (tester) async {
    final controller = await _makeController();
    expect(controller.settings.hasCompletedOnboarding, isFalse);

    await tester.pumpWidget(
      AbacusMindApp(controller: controller, enableOnboarding: true),
    );
    await tester.pumpAndSettle();

    // Step 1: Welcome from Developer Baher Boutros | Country: Egypt
    expect(find.byKey(const Key('onboarding_step_welcome')), findsOneWidget);
    expect(find.textContaining('Baher Boutros'), findsWidgets);
    await tester.tap(find.byKey(const Key('onboarding_welcome_next_button')));
    await tester.pumpAndSettle();

    // Step 2: Legal acceptance gates Continue button
    expect(find.byKey(const Key('onboarding_step_legal')), findsOneWidget);
    expect(controller.settings.onboardingStep, 1);
    final nextBtn = tester.widget<FilledButton>(
      find.byKey(const Key('onboarding_legal_next_button')),
    );
    expect(nextBtn.onPressed, isNull);

    await tester.scrollUntilVisible(
      find.byKey(const Key('onboarding_accept_terms_checkbox')),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('onboarding_accept_terms_checkbox')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('onboarding_legal_next_button')));
    await tester.pumpAndSettle();

    // Step 3: Customize bead shape & finish
    expect(find.byKey(const Key('onboarding_step_abacus')), findsOneWidget);
    expect(controller.settings.onboardingStep, 2);
    await tester.scrollUntilVisible(
      find.byKey(const Key('onboarding_bead_roundedWood')),
      180,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const Key('onboarding_bead_roundedWood')));
    await tester.pumpAndSettle();
    expect(controller.settings.beadShape, BeadShape.roundedWood);

    await tester.tap(find.byKey(const Key('onboarding_finish_button')));
    await tester.pumpAndSettle();

    expect(controller.settings.hasCompletedOnboarding, isTrue);
    expect(controller.settings.onboardingStep, 0);
    expect(find.byKey(const Key('bottom_nav_home')), findsOneWidget);
    expect(find.byKey(const Key('bottom_nav_exams')), findsOneWidget);
    expect(find.byKey(const Key('bottom_nav_badges')), findsNothing);
    expect(find.byKey(const Key('nav_exam_studio')), findsNothing);
  });

  testWidgets(
      'First-launch wizard: Add Stickers returns to Step 3 and never auto-completes',
      (tester) async {
    final controller = await _makeController();
    await controller.setOnboardingStep(2);
    await tester.pumpWidget(
      AbacusMindApp(controller: controller, enableOnboarding: true),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('onboarding_step_abacus')), findsOneWidget);
    await tester.tap(find.byKey(const Key('onboarding_add_stickers_button')));
    await tester.pumpAndSettle();

    expect(find.byType(AbacusStudioScreen), findsOneWidget);
    expect(controller.settings.hasCompletedOnboarding, isFalse);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('onboarding_step_abacus')), findsOneWidget);
    expect(controller.settings.hasCompletedOnboarding, isFalse);

    await tester.tap(find.byKey(const Key('onboarding_finish_button')));
    await tester.pumpAndSettle();
    expect(controller.settings.hasCompletedOnboarding, isTrue);
    expect(find.byKey(const Key('bottom_nav_home')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'SorobanWidget scales cleanly on tablets & narrow Arabic phones without label clipping',
      (tester) async {
    final sizes = [
      ('small_ar_1.35x', const Size(320, 568), 1.35, 7),
      ('tablet_portrait', const Size(768, 1024), 1.1, 7),
      ('tablet_landscape', const Size(1024, 768), 1.1, 13),
    ];

    for (final (name, size, scale, rods) in sizes) {
      tester.view.physicalSize = size * 2.0;
      tester.view.devicePixelRatio = 2.0;

      final board = SorobanBoard.fromInt(2027, rodCount: rods);
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(
                size: size,
                textScaler: TextScaler.linear(scale),
              ),
              child: SorobanWidget(
                board: board,
                theme: kSorobanThemes.first,
                showPlaceValues: true,
                showRodDigits: true,
                maxHeight: (size.height * 0.78).clamp(280.0, 580.0),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: 'Failed on $name');

      final backdrop =
          tester.widget<SorobanBackdrop>(find.byType(SorobanBackdrop));
      expect(backdrop.rodCount, rods);
    }

    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}
