import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:simple_soroban/core/persistence/app_storage.dart';
import 'package:simple_soroban/core/theme/bead_shape.dart';
import 'package:simple_soroban/core/theme/stickers_catalog.dart';
import 'package:simple_soroban/features/board/soroban_widget.dart';
import 'package:simple_soroban/features/flash_anzan/flash_setup_screen.dart';
import 'package:simple_soroban/features/settings/settings_screen.dart';
import 'package:simple_soroban/features/themes/abacus_studio_screen.dart';
import 'package:simple_soroban/features/themes/themes_screen.dart';
import 'package:simple_soroban/l10n/app_localizations.dart';
import 'package:simple_soroban/shared/widgets/app_scope.dart';
import 'package:simple_soroban/state/app_controller.dart';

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

  final icons = FontLoader('MaterialIcons')
    ..addFont(readAbs('$_materialFontDir\\materialicons-regular.otf'));
  await icons.load();

  final lucide = FontLoader('packages/lucide_icons_flutter/Lucide')
    ..addFont(readAbs(_lucideFontPath));
  await lucide.load();
}

Future<void> _precacheVisibleImages(WidgetTester tester) async {
  final ctx = tester.element(find.byType(MaterialApp));
  await tester.runAsync(() async {
    for (final path in kSorobanImageAssets) {
      await precacheImage(AssetImage(path), ctx);
    }
    final images = tester.widgetList<Image>(find.byType(Image)).toList();
    for (final img in images) {
      await precacheImage(img.image, ctx);
    }
  });
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

Future<AppController> _createSeededController({
  String themeId = 'wood_unshu_tsuge',
  BeadShape beadShape = BeadShape.biconical,
  String localeCode = 'en',
  List<PlacedSticker> placed = const [],
}) async {
  SharedPreferences.setMockInitialValues({});
  final storage = await AppStorage.create();
  final controller = AppController(storage);
  await controller.updateSettings(
    controller.settings.copyWith(
      themeId: themeId,
      beadShape: beadShape,
      localeCode: localeCode,
      questionSide: QuestionSide.left,
      rodCount: 9,
      placedStickers: placed,
    ),
  );
  return controller;
}

Widget _wrapScreen(AppController controller, Widget home) {
  return AppScope(
    controller: controller,
    child: AnimatedBuilder(
      animation: controller,
      builder: (context, _) => MaterialApp(
        title: 'Simple Soroban',
        debugShowCheckedModeBanner: false,
        locale: Locale(controller.settings.localeCode),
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
        theme: controller.activeTheme.toMaterialTheme(),
        home: home,
      ),
    ),
  );
}

void main() {
  setUpAll(() async {
    await _loadRealFonts();
    await Directory(r'..\..\reports\screenshots\v14').create(recursive: true);
  });

  testWidgets('v14_01_themes_wood_upgraded_tabs', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createSeededController();
    await tester.pumpWidget(
      _wrapScreen(controller, const ThemesScreen(initialTabIndex: 0)),
    );
    await tester.pumpAndSettle();
    await _precacheVisibleImages(tester);
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../reports/screenshots/v14/v14_01_themes_wood_upgraded_tabs.png',
      ),
    );
  });

  testWidgets('v14_02_themes_stickers_upgraded_ar', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createSeededController(localeCode: 'ar');
    await tester.pumpWidget(
      _wrapScreen(controller, const ThemesScreen(initialTabIndex: 3)),
    );
    await tester.pumpAndSettle();
    final hcChip = find.byKey(const Key('gallery_cat_heroesCartoon'));
    await tester.ensureVisible(hcChip);
    await tester.pumpAndSettle();
    await tester.tap(hcChip);
    await tester.pumpAndSettle();
    await _precacheVisibleImages(tester);
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../reports/screenshots/v14/v14_02_themes_stickers_upgraded_ar.png',
      ),
    );
  });

  testWidgets('v14_03_studio_portrait_mode', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createSeededController(
      themeId: 'ceramic_cobalt',
      beadShape: BeadShape.modernCeramic,
      placed: const [
        PlacedSticker(
          instanceId: 'st1',
          stickerId: 'hc_16',
          x: 0.22,
          y: 0.38,
          scale: 1.08,
        ),
        PlacedSticker(
          instanceId: 'st2',
          stickerId: 'mot_26',
          x: 0.56,
          y: 0.36,
          scale: 1.15,
        ),
        PlacedSticker(
          instanceId: 'st3',
          stickerId: 'study_6',
          x: 0.80,
          y: 0.62,
          scale: 1.05,
        ),
      ],
    );
    await tester.pumpWidget(_wrapScreen(controller, const AbacusStudioScreen()));
    await tester.pumpAndSettle();
    await _precacheVisibleImages(tester);
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../reports/screenshots/v14/v14_03_studio_portrait_mode.png',
      ),
    );
  });

  testWidgets('v14_04_studio_landscape_mode', (tester) async {
    tester.view.physicalSize = const Size(1830, 824);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createSeededController(
      themeId: 'ceramic_cobalt',
      beadShape: BeadShape.modernCeramic,
      placed: const [
        PlacedSticker(
          instanceId: 'st1',
          stickerId: 'hc_16',
          x: 0.20,
          y: 0.38,
          scale: 1.08,
        ),
        PlacedSticker(
          instanceId: 'st2',
          stickerId: 'mot_26',
          x: 0.52,
          y: 0.36,
          scale: 1.15,
        ),
        PlacedSticker(
          instanceId: 'st3',
          stickerId: 'study_6',
          x: 0.82,
          y: 0.60,
          scale: 1.05,
        ),
      ],
    );
    await tester.pumpWidget(_wrapScreen(controller, const AbacusStudioScreen()));
    await tester.pumpAndSettle();
    await _precacheVisibleImages(tester);
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../reports/screenshots/v14/v14_04_studio_landscape_mode.png',
      ),
    );
  });

  testWidgets('v14_05_settings_clean_no_tts', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createSeededController(localeCode: 'ar');
    await tester.pumpWidget(_wrapScreen(controller, const SettingsScreen()));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -520));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../reports/screenshots/v14/v14_05_settings_clean_no_tts.png',
      ),
    );
  });

  testWidgets('v14_06_flash_setup_clean_no_tts', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createSeededController(localeCode: 'ar');
    await tester.pumpWidget(_wrapScreen(controller, const FlashSetupScreen()));
    await tester.pumpAndSettle();
    await tester.drag(find.byType(ListView).first, const Offset(0, -680));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../reports/screenshots/v14/v14_06_flash_setup_clean_no_tts.png',
      ),
    );
  });
}
