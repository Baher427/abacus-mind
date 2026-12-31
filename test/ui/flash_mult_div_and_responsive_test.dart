import 'package:abacus_mind/core/engine/soroban_board.dart';
import 'package:abacus_mind/core/engine/soroban_problem_generator.dart';
import 'package:abacus_mind/core/engine/soroban_rule_engine.dart';
import 'package:abacus_mind/core/persistence/app_storage.dart';
import 'package:abacus_mind/features/board/soroban_widget.dart';
import 'package:abacus_mind/features/challenge/challenge_setup_screen.dart';
import 'package:abacus_mind/features/flash_anzan/flash_play_screen.dart';
import 'package:abacus_mind/features/flash_anzan/flash_setup_screen.dart';
import 'package:abacus_mind/features/home/main_menu_screen.dart';
import 'package:abacus_mind/features/onboarding/first_launch_setup_screen.dart';
import 'package:abacus_mind/features/relax/relax_setup_screen.dart';
import 'package:abacus_mind/features/settings/settings_screen.dart';
import 'package:abacus_mind/l10n/app_localizations.dart';
import 'package:abacus_mind/shared/widgets/app_scope.dart';
import 'package:abacus_mind/shared/widgets/numeric_bottom_keyboard.dart';
import 'package:abacus_mind/state/app_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppController> _createController({String locale = 'ar'}) async {
  SharedPreferences.setMockInitialValues({});
  final storage = await AppStorage.create();
  final controller = AppController(storage);
  await controller.setLocale(locale);
  return controller;
}

Widget _wrapScreen({
  required AppController controller,
  required Widget child,
  String locale = 'ar',
  double textScale = 1.0,
}) {
  return AppScope(
    controller: controller,
    child: MaterialApp(
      locale: Locale(locale),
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
      builder: (context, inner) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(textScale)),
          child: inner ?? const SizedBox.shrink(),
        );
      },
      home: child,
    ),
  );
}

void main() {
  group('FlashSessionConfig Multiply/Divide serialization', () {
    test('round-trips operation and multDivConfig', () {
      const cfg = FlashSessionConfig(
        operation: SorobanOperation.division,
        multDivConfig: MultDivConfig(
          multFirstDigits: 3,
          multSecondDigits: 2,
          divDividendDigits: 4,
          divDivisorDigits: 2,
          divAllowDecimals: true,
        ),
        speedMs: 650,
        playMode: FlashPlayMode.training,
      );
      final json = cfg.toJson();
      final decoded = FlashSessionConfig.fromJson(json);
      expect(decoded.operation, SorobanOperation.division);
      expect(decoded.multDivConfig.multFirstDigits, 3);
      expect(decoded.multDivConfig.multSecondDigits, 2);
      expect(decoded.multDivConfig.divDividendDigits, 4);
      expect(decoded.multDivConfig.divDivisorDigits, 2);
      expect(decoded.multDivConfig.divAllowDecimals, isTrue);
      expect(decoded.speedMs, 650);
      expect(decoded.playMode, FlashPlayMode.training);
    });

    test('legacy JSON without operation defaults safely to verticalChain', () {
      final decoded = FlashSessionConfig.fromJson({'speedMs': 800});
      expect(decoded.operation, SorobanOperation.verticalChain);
      expect(decoded.multDivConfig.divAllowDecimals, isFalse);
      expect(decoded.speedMs, 800);
    });

    test('canonicalDecimalString normalizes integer and decimal inputs', () {
      expect(canonicalDecimalString('12.50'), '12.5');
      expect(canonicalDecimalString('012.500'), '12.5');
      expect(canonicalDecimalString('12.'), '12');
      expect(canonicalDecimalString('0.250'), '0.25');
      expect(canonicalDecimalString('000'), '0');
      expect(canonicalDecimalString('12٫50'), '12.5');
    });
  });

  testWidgets(
      'FlashSetupScreen switches Rules / Multiply / Divide and hides row count',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController(locale: 'ar');
    await tester.pumpWidget(
      _wrapScreen(
        controller: controller,
        child: const FlashSetupScreen(isTab: true),
      ),
    );
    await tester.pumpAndSettle();

    // Default tab is Challenge; row count stepper+slider visible for Rules.
    expect(
      find.byKey(const ValueKey('flash_count_slider_challenge')),
      findsOneWidget,
    );

    // Switch to Multiply -> row count stepper hides, mult digit chips show.
    await tester.tap(find.byKey(const Key('flash_op_mult_challenge')));
    await tester.pumpAndSettle();
    expect(controller.flashConfig.operation,
        SorobanOperation.multiplication1Digit);
    expect(
      find.byKey(const ValueKey('flash_count_slider_challenge')),
      findsNothing,
    );
    expect(
      find.byKey(const Key('flash_mult_challenge_d1_3')),
      findsOneWidget,
    );
    await tester.tap(find.byKey(const Key('flash_mult_challenge_d1_3')));
    await tester.pumpAndSettle();
    expect(controller.flashConfig.multDivConfig.multFirstDigits, 3);

    // Switch to Divide -> decimal toggle shows and persists.
    await tester.tap(find.byKey(const Key('flash_op_div_challenge')));
    await tester.pumpAndSettle();
    expect(controller.flashConfig.operation, SorobanOperation.division);
    expect(
      find.byKey(const Key('flash_div_decimals_switch_challenge')),
      findsOneWidget,
    );
    await tester.tap(
      find.byKey(const Key('flash_div_decimals_switch_challenge')),
    );
    await tester.pumpAndSettle();
    expect(controller.flashConfig.multDivConfig.divAllowDecimals, isTrue);

    // Switch to Training tab -> stays synced on Divide and hides row count.
    await tester.tap(find.byKey(const Key('flash_tab_training')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('flash_count_slider_training')),
      findsNothing,
    );
    expect(
      find.byKey(const Key('flash_div_decimals_switch_training')),
      findsOneWidget,
    );

    // Switch back to Rules -> row count stepper+slider returns.
    await tester.tap(find.byKey(const Key('flash_op_rules_training')));
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('flash_count_slider_training')),
      findsOneWidget,
    );
    expect(
      find.byKey(const ValueKey('flash_count_plus_training')),
      findsOneWidget,
    );
  });

  testWidgets(
      'FlashPlayScreen Multiply sequential 2-flash in Training & Challenge',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController(locale: 'ar');
    const multCfg = FlashSessionConfig(
      operation: SorobanOperation.multiplication1Digit,
      multDivConfig: MultDivConfig(multFirstDigits: 2, multSecondDigits: 1),
      speedMs: 250,
      playMode: FlashPlayMode.training,
      inputMode: FlashInputMode.keypad,
      cueSoundsEnabled: false,
      soundProfile: FlashSoundProfile.silent,
    );

    await tester.pumpWidget(
      _wrapScreen(
        controller: controller,
        child: const FlashPlayScreen(initialConfig: multCfg),
      ),
    );
    // Start ticker and advance past 3-step countdown (3 * 550ms = 1650ms).
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 560));
    await tester.pump(const Duration(milliseconds: 560));
    await tester.pump(const Duration(milliseconds: 560));
    await tester.pump(const Duration(milliseconds: 40));
    expect(find.byKey(const Key('flash_active_number')), findsOneWidget);
    final firstText =
        tester.widget<Text>(find.byKey(const Key('flash_active_number'))).data!;
    expect(firstText.contains('×'), isFalse);

    // Advance into second sequential flash (speedMs = 250ms; should show `× `).
    await tester.pump(const Duration(milliseconds: 260));
    expect(find.byKey(const Key('flash_active_number')), findsOneWidget);
    final secondText =
        tester.widget<Text>(find.byKey(const Key('flash_active_number'))).data!;
    expect(secondText.startsWith('× '), isTrue);

    // Finish flashing -> Training `?` prompt -> tap reveals answer.
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('flash_training_question_mark')), findsOneWidget);
    await tester.tap(find.byKey(const Key('flash_training_tap_reveal')));
    await tester.pump();
    expect(
      find.byKey(const Key('flash_training_revealed_answer')),
      findsOneWidget,
    );

    // Now test Challenge wrong answer review + walkthrough button.
    final chalCfg = multCfg.copyWith(playMode: FlashPlayMode.challenge);
    await tester.pumpWidget(
      _wrapScreen(
        controller: controller,
        child: FlashPlayScreen(
          key: const ValueKey('flash_chal_mult'),
          initialConfig: chalCfg,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.byKey(const Key('flash_key_1')), findsOneWidget);
    await tester.tap(find.byKey(const Key('flash_key_0')));
    await tester.pump();
    await tester.tap(find.byKey(const Key('flash_submit_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('flash_review_toggle')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('flash_review_expression')), findsOneWidget);
    final expr = tester
        .widget<Text>(find.byKey(const Key('flash_review_expression')))
        .data!;
    expect(expr.contains('×'), isTrue);
    expect(find.byKey(const Key('flash_watch_walkthrough_button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('flash_watch_walkthrough_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('soroban_walkthrough_view')), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'FlashPlayScreen Division with Decimals shows decimal key & Soroban decimal dot',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.5;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController(locale: 'ar');
    // Force a problem loop until we get a decimal one, or check Soroban decimalPlaces
    // by trying up to 40 configs via generator directly.
    final gen = SorobanProblemGenerator();
    var sawDecimal = false;
    for (var i = 0; i < 40; i++) {
      final p = gen.generateCustomDivision(
        dividendDigits: 3,
        divisorDigits: 1,
        allowDecimals: true,
        rodCount: kMaxSorobanRods,
      );
      if (p.decimalPlaces > 0) {
        sawDecimal = true;
        break;
      }
    }
    expect(sawDecimal, isTrue);

    // Verify NumericBottomKeyboard renders `.` key and passes key press cleanly.
    String buf = '';
    await tester.pumpWidget(
      _wrapScreen(
        controller: controller,
        child: Scaffold(
          body: StatefulBuilder(
            builder: (ctx, setState) => NumericBottomKeyboard(
              value: buf,
              promptLabel: 'Enter answer',
              submitLabel: 'Check',
              accentColor: Colors.teal,
              surfaceColor: Colors.black,
              foregroundColor: Colors.white,
              buttonForegroundColor: Colors.black,
              utilityBackgroundColor: Colors.grey.shade800,
              allowDecimal: true,
              onKeyPressed: (k) {
                setState(() {
                  if (k == 'clear') {
                    buf = '';
                  } else if (k == '.') {
                    buf = buf.isEmpty ? '0.' : '$buf.';
                  } else if (k != 'submit' && k != 'del') {
                    buf += k;
                  }
                });
              },
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('flash_key_.')), findsOneWidget);
    await tester.tap(find.byKey(const Key('flash_key_.')));
    await tester.tap(find.byKey(const Key('flash_key_5')));
    await tester.pumpAndSettle();
    expect(buf, '0.5');

    // Verify FlashPlayScreen in Soroban mode constructs cleanly for Division.
    const divSorobanCfg = FlashSessionConfig(
      operation: SorobanOperation.division,
      multDivConfig: MultDivConfig(
        divDividendDigits: 3,
        divDivisorDigits: 1,
        divAllowDecimals: true,
      ),
      speedMs: 200,
      playMode: FlashPlayMode.challenge,
      inputMode: FlashInputMode.soroban,
      cueSoundsEnabled: false,
      soundProfile: FlashSoundProfile.silent,
    );
    tester.view.physicalSize = const Size(1830, 824);
    tester.view.devicePixelRatio = 2.0;
    await tester.pumpWidget(
      _wrapScreen(
        controller: controller,
        child: const FlashPlayScreen(initialConfig: divSorobanCfg),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 250));
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.byType(SorobanWidget), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  group('Extreme device & font scale responsive stress matrix', () {
    final cases = <(String, Size, String, double)>[
      ('tiny_ar_small_font', const Size(320, 568), 'ar', 0.75),
      ('tiny_ar_huge_font', const Size(320, 568), 'ar', 1.80),
      ('tiny_en_huge_font', const Size(320, 568), 'en', 1.80),
      ('phone_ar_large_font', const Size(390, 844), 'ar', 1.35),
      ('tablet_ar_large_font', const Size(1024, 768), 'ar', 1.25),
    ];

    for (final (name, logicalSize, locale, scale) in cases) {
      testWidgets('No overflow on $name', (tester) async {
        tester.view.physicalSize = logicalSize;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final controller = await _createController(locale: locale);
        final screens = <Widget>[
          const MainMenuScreen(isTab: true),
          const FlashSetupScreen(isTab: true),
          const ChallengeSetupScreen(),
          const RelaxSetupScreen(),
          const SettingsScreen(isTab: true),
          const FirstLaunchSetupScreen(),
          NumericBottomKeyboard(
            value: '123.45',
            promptLabel: 'Enter your answer',
            submitLabel: 'Check Answer',
            accentColor: Colors.green,
            surfaceColor: const Color(0xFF181C24),
            foregroundColor: Colors.white,
            buttonForegroundColor: Colors.black,
            utilityBackgroundColor: const Color(0xFF283040),
            allowDecimal: true,
            onKeyPressed: (_) {},
          ),
        ];

        for (final screen in screens) {
          await tester.pumpWidget(
            _wrapScreen(
              controller: controller,
              locale: locale,
              textScale: scale,
              child: screen is NumericBottomKeyboard
                  ? Scaffold(body: screen)
                  : screen,
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 50));
          expect(
            tester.takeException(),
            isNull,
            reason: 'Overflow or exception on $name -> ${screen.runtimeType}',
          );
        }
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  });
}
