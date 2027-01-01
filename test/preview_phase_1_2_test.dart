import 'dart:io';

import 'package:abacus_mind/core/control/app_control_gate.dart';
import 'package:abacus_mind/core/control/control_config.dart';
import 'package:abacus_mind/core/control/control_controller.dart';
import 'package:abacus_mind/core/control/control_storage.dart';
import 'package:abacus_mind/core/control/platform_security_bridge.dart';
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

  // Real Arabic + Latin system font so goldens render crisp Arabic ligatures.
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
    for (final path in [
      ...kSorobanImageAssets,
      'assets/images/abacus_mind_logo.png',
      'assets/images/abacus_mind_mark.png',
    ]) {
      try {
        await precacheImage(AssetImage(path), ctx);
      } catch (_) {}
    }
    final images = tester.widgetList<Image>(find.byType(Image)).toList();
    for (final img in images) {
      try {
        await precacheImage(img.image, ctx);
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

Widget _wrapApp({
  required Widget child,
  AppController? appController,
}) {
  final app = MaterialApp(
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
  );
  if (appController == null) return app;
  return AppScope(controller: appController, child: app);
}

void _configureViewport(WidgetTester tester, Size logicalSize) {
  const dpr = 2.0;
  tester.view.devicePixelRatio = dpr;
  tester.view.physicalSize = Size(logicalSize.width * dpr, logicalSize.height * dpr);
  addTearDown(() {
    tester.view.resetPhysicalSize();
    tester.view.resetDevicePixelRatio();
  });
}

void main() {
  setUpAll(() async {
    await _loadRealFonts();
    await Directory('preview_screenshots/phase_1_2').create(recursive: true);
  });

  group('Phase 1 & 2 Visual Preview Goldens', () {
    testWidgets('01_forced_update_downloading', (tester) async {
      _configureViewport(tester, const Size(390, 844));
      SharedPreferences.setMockInitialValues({});
      final storage = await ControlStorage.create();
      final sha = 'a' * 64;
      final cfg = AppControlConfig(
        appEnabled: true,
        maintenanceMessage: '',
        minVersionCode: 10,
        latestVersionCode: 10,
        updateUrl: kDefaultUpdateUrl,
        apkUrl:
            'https://github.com/Baher427/abacus-mind/releases/download/v1.0.5/Abacus-Mind-v1.0.5-arm.apk',
        apkSha256: sha,
        apkSizeBytes: 56530773,
        forceUpdateMessage:
            'يتوفر تحديث مهم وإجباري من Abacus Mind يتضمن محرك التحميل الآمن في الخلفية وإصلاح التحقق من بصمة SHA-256 وتحسين شاشة الشرح.',
        optionalUpdateMessage: '',
        offlineGraceDays: 3,
        configVersion: 10,
      );
      final now = DateTime.utc(2027, 1, 1, 12, 0);
      await storage.saveConfig(cfg);
      await storage.saveLastVerifiedAt(now);

      final bridge = FakePlatformSecurityBridge(
        versionCode: 5,
        isDebug: true,
        supportsNativeBackgroundUpdater: true,
        backgroundSnapshot: BackgroundUpdateSnapshot(
          phase: 'downloading',
          targetVersion: 10,
          apkUrl: cfg.apkUrl!,
          expectedSha256: sha,
          downloadedBytes: 34400000,
          totalBytes: 56530773,
          bytesPerSecond: 2516582,
        ),
      );
      addTearDown(bridge.dispose);

      final ctrl = AppControlController(
        storage: storage,
        bridge: bridge,
        fetcher: (_) async => cfg,
        clock: () => now,
        enableFcm: false,
      );
      await ctrl.initialize();

      await tester.pumpWidget(
        _wrapApp(
          child: AppControlGate(
            control: ctrl,
            child: const Scaffold(body: SizedBox.shrink()),
          ),
        ),
      );
      await _precacheVisualAssets(tester);
      await tester.pump(const Duration(milliseconds: 200));

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../preview_screenshots/phase_1_2/01_forced_update_downloading.png'),
      );
    });

    testWidgets('02_forced_update_error', (tester) async {
      _configureViewport(tester, const Size(390, 844));
      SharedPreferences.setMockInitialValues({});
      final storage = await ControlStorage.create();
      final sha = 'b' * 64;
      final cfg = AppControlConfig(
        appEnabled: true,
        maintenanceMessage: '',
        minVersionCode: 10,
        latestVersionCode: 10,
        updateUrl: kDefaultUpdateUrl,
        apkUrl:
            'https://github.com/Baher427/abacus-mind/releases/download/v1.0.5/Abacus-Mind-v1.0.5-arm.apk',
        apkSha256: sha,
        apkSizeBytes: 56530773,
        forceUpdateMessage:
            'يتوفر تحديث مهم وإجباري من Abacus Mind يتضمن محرك التحميل الآمن في الخلفية وإصلاح التحقق من بصمة SHA-256 وتحسين شاشة الشرح.',
        optionalUpdateMessage: '',
        offlineGraceDays: 3,
        configVersion: 10,
      );
      final now = DateTime.utc(2027, 1, 1, 12, 0);
      await storage.saveConfig(cfg);
      await storage.saveLastVerifiedAt(now);

      final bridge = FakePlatformSecurityBridge(
        versionCode: 5,
        isDebug: true,
        supportsNativeBackgroundUpdater: true,
        backgroundSnapshot: BackgroundUpdateSnapshot(
          phase: 'error',
          targetVersion: 10,
          apkUrl: cfg.apkUrl!,
          expectedSha256: sha,
          downloadedBytes: 0,
          totalBytes: 56530773,
          bytesPerSecond: 0,
          errorCode: 'sha256_mismatch',
        ),
      );
      addTearDown(bridge.dispose);

      final ctrl = AppControlController(
        storage: storage,
        bridge: bridge,
        fetcher: (_) async => cfg,
        clock: () => now,
        enableFcm: false,
      );
      await ctrl.initialize();

      await tester.pumpWidget(
        _wrapApp(
          child: AppControlGate(
            control: ctrl,
            child: const Scaffold(body: SizedBox.shrink()),
          ),
        ),
      );
      await _precacheVisualAssets(tester);
      await tester.pump(const Duration(milliseconds: 200));

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../preview_screenshots/phase_1_2/02_forced_update_error.png'),
      );
    });

    testWidgets('03_division_landscape_dark', (tester) async {
      _configureViewport(tester, const Size(844, 390));
      final controller = await _createAppController();
      final steps = SorobanWalkthroughEngine.explainDivision(
        BigInt.from(22274),
        BigInt.from(86),
        isArabic: true,
      );

      await tester.pumpWidget(
        _wrapApp(
          appController: controller,
          child: SorobanWalkthroughScreen(
            title: '22,274 ÷ 86',
            customSteps: steps,
          ),
        ),
      );
      await _precacheVisualAssets(tester);
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../preview_screenshots/phase_1_2/03_division_landscape_dark.png'),
      );
    });

    testWidgets('04_addsub_7col_landscape_dark', (tester) async {
      _configureViewport(tester, const Size(844, 390));
      final controller = await _createAppController();
      final steps = SorobanWalkthroughEngine.explainVerticalChain(
        [
          VerticalTerm(value: BigInt.from(47), isSubtract: false),
          VerticalTerm(value: BigInt.from(98), isSubtract: false),
          VerticalTerm(value: BigInt.from(36), isSubtract: true),
        ],
        rodCount: 7,
        isArabic: true,
      );

      await tester.pumpWidget(
        _wrapApp(
          appController: controller,
          child: SorobanWalkthroughScreen(
            title: 'شرح الجمع والطرح',
            customSteps: steps,
          ),
        ),
      );
      await _precacheVisualAssets(tester);
      await tester.tap(find.byKey(const Key('walkthrough_next_button')));
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../preview_screenshots/phase_1_2/04_addsub_7col_landscape_dark.png'),
      );
    });

    testWidgets('05_division_portrait_dark', (tester) async {
      _configureViewport(tester, const Size(390, 844));
      final controller = await _createAppController();
      final steps = SorobanWalkthroughEngine.explainDivision(
        BigInt.from(22274),
        BigInt.from(86),
        isArabic: true,
      );

      await tester.pumpWidget(
        _wrapApp(
          appController: controller,
          child: SorobanWalkthroughScreen(
            title: '22,274 ÷ 86',
            customSteps: steps,
          ),
        ),
      );
      await _precacheVisualAssets(tester);
      await tester.pumpAndSettle();

      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('../preview_screenshots/phase_1_2/05_division_portrait_dark.png'),
      );
    });
  });
}
