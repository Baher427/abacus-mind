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
    await Directory(r'..\..\reports\screenshots\v15').create(recursive: true);
  });

  testWidgets('v15_01_stickers_3d_all_mixed', (tester) async {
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
    await _precacheVisibleImages(tester);
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../reports/screenshots/v15/v15_01_stickers_3d_all_mixed.png',
      ),
    );
  });

  testWidgets('v15_02_stickers_3d_heroes_cartoon', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createSeededController(localeCode: 'en');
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
        '../../reports/screenshots/v15/v15_02_stickers_3d_heroes_cartoon.png',
      ),
    );
  });

  testWidgets('v15_03_stickers_3d_math_abacus', (tester) async {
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
    final mathChip = find.byKey(const Key('gallery_cat_mathBrain'));
    await tester.ensureVisible(mathChip);
    await tester.pumpAndSettle();
    await tester.tap(mathChip);
    await tester.pumpAndSettle();
    await _precacheVisibleImages(tester);
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../reports/screenshots/v15/v15_03_stickers_3d_math_abacus.png',
      ),
    );
  });

  testWidgets('v15_04_stickers_3d_animals_sweets', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createSeededController(localeCode: 'en');
    await tester.pumpWidget(
      _wrapScreen(controller, const ThemesScreen(initialTabIndex: 3)),
    );
    await tester.pumpAndSettle();
    final animalChip = find.byKey(const Key('gallery_cat_animals'));
    await tester.ensureVisible(animalChip);
    await tester.pumpAndSettle();
    await tester.tap(animalChip);
    await tester.pumpAndSettle();
    await _precacheVisibleImages(tester);
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../reports/screenshots/v15/v15_04_stickers_3d_animals_sweets.png',
      ),
    );
  });

  testWidgets('v15_05_studio_portrait_3d_layers', (tester) async {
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
          instanceId: 's1',
          stickerId: 'hc_1',
          x: 0.19,
          y: 0.36,
          scale: 1.08,
        ),
        PlacedSticker(
          instanceId: 's2',
          stickerId: 'math_1',
          x: 0.44,
          y: 0.64,
          scale: 1.05,
        ),
        PlacedSticker(
          instanceId: 's3',
          stickerId: 'animal_1',
          x: 0.66,
          y: 0.36,
          scale: 1.04,
        ),
        PlacedSticker(
          instanceId: 's4',
          stickerId: 'mot_2',
          x: 0.84,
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
        '../../reports/screenshots/v15/v15_05_studio_portrait_3d_layers.png',
      ),
    );
  });

  testWidgets('v15_06_studio_landscape_3d_layers', (tester) async {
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
          instanceId: 's1',
          stickerId: 'hc_1',
          x: 0.19,
          y: 0.36,
          scale: 1.08,
        ),
        PlacedSticker(
          instanceId: 's2',
          stickerId: 'math_1',
          x: 0.44,
          y: 0.64,
          scale: 1.05,
        ),
        PlacedSticker(
          instanceId: 's3',
          stickerId: 'animal_1',
          x: 0.66,
          y: 0.36,
          scale: 1.04,
        ),
        PlacedSticker(
          instanceId: 's4',
          stickerId: 'mot_2',
          x: 0.84,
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
        '../../reports/screenshots/v15/v15_06_studio_landscape_3d_layers.png',
      ),
    );
  });
}
