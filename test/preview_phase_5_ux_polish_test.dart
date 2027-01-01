import 'dart:io';

import 'package:abacus_mind/core/engine/soroban_board.dart';
import 'package:abacus_mind/core/engine/soroban_problem_generator.dart';
import 'package:abacus_mind/core/engine/soroban_rule_engine.dart';
import 'package:abacus_mind/core/engine/soroban_walkthrough_engine.dart';
import 'package:abacus_mind/core/persistence/app_storage.dart';
import 'package:abacus_mind/core/theme/bead_shape.dart';
import 'package:abacus_mind/core/theme/brand_palette.dart';
import 'package:abacus_mind/features/board/soroban_bead_cache.dart';
import 'package:abacus_mind/features/board/soroban_widget.dart';
import 'package:abacus_mind/features/challenge/challenge_play_screen.dart';
import 'package:abacus_mind/features/flash_anzan/flash_play_screen.dart';
import 'package:abacus_mind/l10n/app_localizations.dart';
import 'package:abacus_mind/shared/widgets/app_scope.dart';
import 'package:abacus_mind/shared/widgets/soroban_walkthrough_view.dart';
import 'package:abacus_mind/state/app_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _materialFontDir =
    r'C:\Users\berob\develop\flutter\bin\cache\artifacts\material_fonts';
const _winFontDir = r'C:\Windows\Fonts';
const _lucideFontPath =
    r'C:\Users\berob\AppData\Local\Pub\Cache\hosted\pub.dev\lucide_icons_flutter-4.0.5\assets\lucide.ttf';

Future<void> _loadRealFonts() async {
  Future<ByteData> readAbs(String path) async {
    final bytes = await File(path).readAsBytes();
    return ByteData.view(bytes.buffer);
  }

  final roboto = FontLoader('Roboto')
    ..addFont(readAbs('$_winFontDir\\segoeui.ttf'))
    ..addFont(readAbs('$_winFontDir\\segoeuib.ttf'));
  await roboto.load();

  final tajawal = FontLoader('Tajawal')
    ..addFont(readAbs('assets/fonts/Tajawal-Regular.ttf'))
    ..addFont(readAbs('assets/fonts/Tajawal-Bold.ttf'));
  await tajawal.load();

  final icons = FontLoader('MaterialIcons')
    ..addFont(readAbs('$_materialFontDir\\materialicons-regular.otf'));
  await icons.load();

  final lucide = FontLoader('packages/lucide_icons_flutter/Lucide')
    ..addFont(readAbs(_lucideFontPath));
  await lucide.load();
}

ThemeData _brandDarkTheme() {
  const cs = ColorScheme.dark(
    primary: kBrandGold,
    onPrimary: kBrandNavy,
    primaryContainer: kBrandNavyElevated,
    onPrimaryContainer: Color(0xFFFBE7BA),
    secondary: kBrandTeal,
    onSecondary: Color(0xFF07241F),
    secondaryContainer: Color(0xFF153833),
    onSecondaryContainer: Color(0xFFA8ECE0),
    tertiary: kBrandCream,
    onTertiary: kBrandNavy,
    surface: kBrandNavy,
    onSurface: kBrandCream,
    surfaceContainerHighest: kBrandNavyElevated,
    outlineVariant: kBrandNavyOutline,
    error: Color(0xFFF87171),
    onError: Color(0xFF2B0B0B),
    errorContainer: Color(0xFF5A2530),
    onErrorContainer: Color(0xFFFFD8DE),
  );
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: cs,
    scaffoldBackgroundColor: kBrandNavy,
    fontFamily: 'Tajawal',
    fontFamilyFallback: const ['Roboto'],
  );
}

Future<void> _precacheVisualAssets(WidgetTester tester) async {
  final ctx = tester.element(find.byType(MaterialApp));
  await tester.runAsync(() async {
    await SorobanBeadImageCache.warmUp();
    for (final path in kSorobanImageAssets) {
      try {
        await precacheImage(AssetImage(path), ctx);
      } catch (_) {}
    }
  });
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 120));
}

Future<AppController> _createAppController({
  QuestionSide questionSide = QuestionSide.left,
}) async {
  SharedPreferences.setMockInitialValues({});
  final storage = await AppStorage.create();
  final controller = AppController(storage);
  await controller.updateSettings(
    controller.settings.copyWith(
      appThemeMode: AppThemeMode.dark,
      themeId: 'ceramic_midnight_gold',
      beadShape: BeadShape.modernCeramic,
      localeCode: 'ar',
      rodCount: 7,
      questionSide: questionSide,
      rowHighlightEnabled: true,
      walkthroughSpeed: 1.0,
    ),
  );
  return controller;
}

SorobanProblem _build15RowProblem() {
  const raw = [29, 15, 22, 78, -99, 89, 21, -11, 12, 88, 22, -11, 99, 91, -89];
  final terms = <VerticalTerm>[];
  var acc = BigInt.zero;
  for (final n in raw) {
    final isSub = n < 0;
    final val = BigInt.from(n.abs());
    terms.add(VerticalTerm(value: val, isSubtract: isSub));
    acc = isSub ? acc - val : acc + val;
  }

  return SorobanProblem(
    id: 'p5_15row_preview',
    operation: SorobanOperation.verticalChain,
    left: acc,
    right: BigInt.zero,
    answer: acc,
    hintText: '',
    requiredRods: 7,
    verticalTerms: terms,
  );
}

void _configureViewport(WidgetTester tester, Size logicalSize) {
  const dpr = 2.0;
  tester.view.devicePixelRatio = dpr;
  tester.view.physicalSize =
      Size(logicalSize.width * dpr, logicalSize.height * dpr);
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

Widget _wrapApp(AppController controller, Widget child) {
  return AppScope(
    controller: controller,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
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
      theme: _brandDarkTheme(),
      home: child,
    ),
  );
}

void main() {
  setUpAll(() async {
    await _loadRealFonts();
    await Directory('preview_screenshots/phase_5_ux_polish')
        .create(recursive: true);
  });

  group('Phase 5 Multi-Device Visual Preview Goldens', () {
    testWidgets('01_practice_15rows_small_phone_landscape_640x360', (tester) async {
      _configureViewport(tester, const Size(640, 360));
      final controller = await _createAppController(questionSide: QuestionSide.left);
      final prob = _build15RowProblem();

      await tester.pumpWidget(
        _wrapApp(
          controller,
          ChallengePlayScreen(
            title: 'كل القواعد • 2D',
            operations: const [SorobanOperation.verticalChain],
            standardOperation: SorobanOperation.verticalChain,
            difficulty: Difficulty.medium,
            questionCount: 5,
            rowCount: 15,
            initialProblems: [prob],
          ),
        ),
      );
      await _precacheVisualAssets(tester);
      await tester.tap(find.byKey(const Key('submit_answer_button')));
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          '../preview_screenshots/phase_5_ux_polish/01_practice_15rows_small_phone_landscape_640x360.png',
        ),
      );
    });

    testWidgets('02_walkthrough_15rows_small_phone_landscape_640x360', (tester) async {
      _configureViewport(tester, const Size(640, 360));
      final controller = await _createAppController(questionSide: QuestionSide.left);
      final prob = _build15RowProblem();
      final steps = SorobanWalkthroughEngine.explainVerticalChain(
        prob.verticalTerms,
        rodCount: 7,
        isArabic: true,
      );
      final row3Idx = steps.indexWhere((s) => s.sourceRowIndex == 2);

      await tester.pumpWidget(
        _wrapApp(
          controller,
          SorobanWalkthroughScreen(
            title: prob.displayExpression,
            problem: prob,
            initialStepIndex: row3Idx > 0 ? row3Idx : 3,
            initialStepProgress: 0.48,
          ),
        ),
      );
      await _precacheVisualAssets(tester);
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          '../preview_screenshots/phase_5_ux_polish/02_walkthrough_15rows_small_phone_landscape_640x360.png',
        ),
      );
    });

    testWidgets('03_walkthrough_15rows_standard_phone_landscape_844x390', (tester) async {
      _configureViewport(tester, const Size(844, 390));
      final controller = await _createAppController(questionSide: QuestionSide.right);
      final prob = _build15RowProblem();
      final steps = SorobanWalkthroughEngine.explainVerticalChain(
        prob.verticalTerms,
        rodCount: 7,
        isArabic: true,
      );
      final row5Idx = steps.indexWhere((s) => s.sourceRowIndex == 4);

      await tester.pumpWidget(
        _wrapApp(
          controller,
          SorobanWalkthroughScreen(
            title: prob.displayExpression,
            problem: prob,
            initialStepIndex: row5Idx > 0 ? row5Idx : 5,
            initialStepProgress: 0.52,
          ),
        ),
      );
      await _precacheVisualAssets(tester);
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          '../preview_screenshots/phase_5_ux_polish/03_walkthrough_15rows_standard_phone_landscape_844x390.png',
        ),
      );
    });

    testWidgets('04_walkthrough_15rows_tablet_landscape_1280x800', (tester) async {
      _configureViewport(tester, const Size(1280, 800));
      final controller = await _createAppController(questionSide: QuestionSide.left);
      final prob = _build15RowProblem();
      final steps = SorobanWalkthroughEngine.explainVerticalChain(
        prob.verticalTerms,
        rodCount: 7,
        isArabic: true,
      );
      final row6Idx = steps.indexWhere((s) => s.sourceRowIndex == 5);

      await tester.pumpWidget(
        _wrapApp(
          controller,
          SorobanWalkthroughScreen(
            title: prob.displayExpression,
            problem: prob,
            initialStepIndex: row6Idx > 0 ? row6Idx : 6,
            initialStepProgress: 0.55,
          ),
        ),
      );
      await _precacheVisualAssets(tester);
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          '../preview_screenshots/phase_5_ux_polish/04_walkthrough_15rows_tablet_landscape_1280x800.png',
        ),
      );
    });

    testWidgets('05_walkthrough_15rows_phone_portrait_390x844', (tester) async {
      _configureViewport(tester, const Size(390, 844));
      final controller = await _createAppController(questionSide: QuestionSide.left);
      final prob = _build15RowProblem();
      final steps = SorobanWalkthroughEngine.explainVerticalChain(
        prob.verticalTerms,
        rodCount: 7,
        isArabic: true,
      );
      final row4Idx = steps.indexWhere((s) => s.sourceRowIndex == 3);

      await tester.pumpWidget(
        _wrapApp(
          controller,
          SorobanWalkthroughScreen(
            title: prob.displayExpression,
            problem: prob,
            initialStepIndex: row4Idx > 0 ? row4Idx : 4,
            initialStepProgress: 0.55,
          ),
        ),
      );
      await _precacheVisualAssets(tester);
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          '../preview_screenshots/phase_5_ux_polish/05_walkthrough_15rows_phone_portrait_390x844.png',
        ),
      );
    });

    testWidgets('06_flash_unified_top_controls_844x390', (tester) async {
      _configureViewport(tester, const Size(844, 390));
      final controller = await _createAppController();
      final prob = _build15RowProblem();
      const cfg = FlashSessionConfig(
        playMode: FlashPlayMode.challenge,
        inputMode: FlashInputMode.keypad,
      );

      await tester.pumpWidget(
        _wrapApp(
          controller,
          FlashPlayScreen(
            initialConfig: cfg,
            initialProblem: prob,
            previewResultMode: true,
          ),
        ),
      );
      await _precacheVisualAssets(tester);
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          '../preview_screenshots/phase_5_ux_polish/06_flash_unified_top_controls_844x390.png',
        ),
      );
    });

    testWidgets('07_flash_unified_top_controls_portrait_390x844', (tester) async {
      _configureViewport(tester, const Size(390, 844));
      final controller = await _createAppController();
      final prob = _build15RowProblem();
      const cfg = FlashSessionConfig(
        playMode: FlashPlayMode.challenge,
        inputMode: FlashInputMode.keypad,
      );

      await tester.pumpWidget(
        _wrapApp(
          controller,
          FlashPlayScreen(
            initialConfig: cfg,
            initialProblem: prob,
            previewResultMode: true,
          ),
        ),
      );
      await _precacheVisualAssets(tester);
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          '../preview_screenshots/phase_5_ux_polish/07_flash_unified_top_controls_portrait_390x844.png',
        ),
      );
    });
  });
}
