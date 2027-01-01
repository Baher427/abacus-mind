import 'dart:io';

import 'package:abacus_mind/core/engine/soroban_problem_generator.dart';
import 'package:abacus_mind/core/engine/soroban_walkthrough_engine.dart';
import 'package:abacus_mind/core/persistence/app_storage.dart';
import 'package:abacus_mind/core/theme/bead_shape.dart';
import 'package:abacus_mind/core/theme/brand_palette.dart';
import 'package:abacus_mind/features/board/soroban_bead_cache.dart';
import 'package:abacus_mind/features/board/soroban_widget.dart';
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

Future<AppController> _createAppController() async {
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
    ),
  );
  return controller;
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
      supportedLocales: const [Locale('en'), Locale('ar'), Locale('fr'), Locale('de')],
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
    await Directory('preview_screenshots/phase_4').create(recursive: true);
  });

  group('Phase 4 Visual Preview Goldens', () {
    testWidgets('01_division_midstep_progressive_ltr', (tester) async {
      _configureViewport(tester, const Size(844, 390));
      final controller = await _createAppController();
      final steps = SorobanWalkthroughEngine.explainDivision(
        BigInt.from(22274),
        BigInt.from(86),
        isArabic: true,
      );
      final targetIdx =
          steps.indexWhere((s) => s.description.contains('2 × 86 = 172'));

      await tester.pumpWidget(
        _wrapApp(
          controller,
          SorobanWalkthroughScreen(
            title: '22,274 ÷ 86',
            customSteps: steps,
            initialStepIndex: targetIdx > 0 ? targetIdx : 1,
            initialStepProgress: 0.45,
          ),
        ),
      );
      await _precacheVisualAssets(tester);
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          '../preview_screenshots/phase_4/01_division_midstep_progressive_ltr.png',
        ),
      );
    });

    testWidgets('02_addsub_complement_midstep_sync', (tester) async {
      _configureViewport(tester, const Size(844, 390));
      final controller = await _createAppController();
      final steps = SorobanWalkthroughEngine.explainVerticalChain(
        [
          VerticalTerm(value: BigInt.from(47), isSubtract: false),
          VerticalTerm(value: BigInt.from(98), isSubtract: false),
        ],
        rodCount: 7,
        isArabic: true,
      );
      final compIdx =
          steps.indexWhere((s) => s.description.contains('أصدقاء العشرة'));

      await tester.pumpWidget(
        _wrapApp(
          controller,
          SorobanWalkthroughScreen(
            title: '47 + 98',
            customSteps: steps,
            initialStepIndex: compIdx > 0 ? compIdx : 2,
            initialStepProgress: 0.45,
          ),
        ),
      );
      await _precacheVisualAssets(tester);
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile(
          '../preview_screenshots/phase_4/02_addsub_complement_midstep_sync.png',
        ),
      );
    });
  });
}
