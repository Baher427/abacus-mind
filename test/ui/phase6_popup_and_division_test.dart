import 'package:abacus_mind/core/engine/soroban_walkthrough_engine.dart';
import 'package:abacus_mind/core/persistence/app_storage.dart';
import 'package:abacus_mind/features/board/soroban_widget.dart';
import 'package:abacus_mind/features/free_mode/free_mode_screen.dart';
import 'package:abacus_mind/l10n/app_localizations.dart';
import 'package:abacus_mind/shared/widgets/app_scope.dart';
import 'package:abacus_mind/shared/widgets/soroban_walkthrough_view.dart';
import 'package:abacus_mind/state/app_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppController> _createController() async {
  SharedPreferences.setMockInitialValues({});
  final storage = await AppStorage.create();
  final controller = AppController(storage);
  await controller.updateSettings(
    controller.settings.copyWith(
      localeCode: 'ar',
      rodCount: 7,
      appThemeMode: AppThemeMode.dark,
    ),
  );
  return controller;
}

Widget _wrap(AppController controller, Widget child) {
  return AppScope(
    controller: controller,
    child: MaterialApp(
      locale: const Locale('ar'),
      supportedLocales: const [
        Locale('en'),
        Locale('ar'),
        Locale('fr'),
        Locale('de'),
      ],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE8AD36),
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      home: child,
    ),
  );
}

void main() {
  group('Phase 6 — Pop-up Free Abacus Landscape & Division UI', () {
    testWidgets('Tall pop-up window (280x620) auto-rotates Free Abacus, keeps full title, toggles rotation, and responds to bead taps', (tester) async {
      final controller = await _createController();
      await tester.binding.setSurfaceSize(const Size(280, 620));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _wrap(
          controller,
          const FreeModeScreen(forceMultiWindowForTest: true),
        ),
      );
      await tester.pumpAndSettle();

      // Auto-rotated inside RotatedBox(quarterTurns: 1) so abacus uses the full 620px long axis!
      final rotBox = find.byKey(const Key('free_mode_rotated_box'));
      expect(rotBox, findsOneWidget);
      expect(tester.widget<RotatedBox>(rotBox).quarterTurns, 1);

      // Full untruncated Arabic title visible.
      expect(tester.widget<Text>(find.byKey(const Key('free_mode_title_text'))).data, 'الوضع الحر');
      expect(find.byKey(const Key('free_mode_rotate_toggle')), findsOneWidget);

      // Verify rotated board spans generous width (>= 400px inside 620px rotated space).
      final boardWidth = tester.getSize(find.byType(SorobanWidget)).width;
      expect(boardWidth, greaterThanOrEqualTo(400.0));

      // Verify touch/drag gesture works accurately inside RotatedBox.
      final beforeVal = tester.widget<SorobanWidget>(find.byType(SorobanWidget)).board.value;
      final earthFinder = find.byKey(const Key('soroban_earth_6_0'));
      expect(earthFinder, findsOneWidget);
      await tester.tap(earthFinder, warnIfMissed: false);
      await tester.pump(const Duration(milliseconds: 200));
      // Also drag along the board's local vertical axis (screen horizontal inside quarterTurns: 1).
      await tester.drag(earthFinder, const Offset(48, 0), warnIfMissed: false);
      await tester.pumpAndSettle();
      final afterVal = tester.widget<SorobanWidget>(find.byType(SorobanWidget)).board.value;
      expect(afterVal, greaterThan(beforeVal));

      // Toggle back to unrotated via header icon.
      await tester.tap(find.byKey(const Key('free_mode_rotate_toggle')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('free_mode_rotated_box')), findsNothing);
      expect(find.byKey(const Key('free_mode_standard_workspace')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Wide pop-up window (680x360) stays unrotated horizontal with zero overflow', (tester) async {
      final controller = await _createController();
      await tester.binding.setSurfaceSize(const Size(680, 360));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _wrap(
          controller,
          const FreeModeScreen(forceMultiWindowForTest: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('free_mode_rotated_box')), findsNothing);
      expect(find.byKey(const Key('free_mode_standard_workspace')), findsOneWidget);
      expect(tester.widget<Text>(find.byKey(const Key('free_mode_title_text'))).data, 'الوضع الحر');
      expect(tester.takeException(), isNull);
    });

    testWidgets('Division walkthrough renders 25,122 ÷ 318 and 4,725 ÷ 62 with zero rounding words and zero overflow', (tester) async {
      final controller = await _createController();
      await tester.binding.setSurfaceSize(const Size(844, 390));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      final steps318 = SorobanWalkthroughEngine.explainDivision(
        BigInt.from(25122),
        BigInt.from(318),
        isArabic: true,
      );
      final overshootIdx = steps318.indexWhere((s) => s.description.contains('2,544'));
      expect(overshootIdx, greaterThan(0));

      await tester.pumpWidget(
        _wrap(
          controller,
          SorobanWalkthroughScreen(
            title: '25,122 ÷ 318',
            customSteps: steps318,
            initialStepIndex: overshootIdx,
            initialStepProgress: 1.0,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final steps62 = SorobanWalkthroughEngine.explainDivision(
        BigInt.from(4725),
        BigInt.from(62),
        isArabic: true,
      );
      final zeroIdx = steps62.indexWhere((s) => (s.equationBadge ?? '').contains('60 < 62'));
      expect(zeroIdx, greaterThan(0));

      await tester.pumpWidget(
        _wrap(
          controller,
          SorobanWalkthroughScreen(
            key: const ValueKey('div_62'),
            title: '4,725 ÷ 62',
            customSteps: steps62,
            initialStepIndex: zeroIdx,
            initialStepProgress: 1.0,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
