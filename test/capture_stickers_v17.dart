import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:abacus_mind/app/app.dart';
import 'package:abacus_mind/core/persistence/app_storage.dart';
import 'package:abacus_mind/core/theme/soroban_theme.dart';
import 'package:abacus_mind/core/theme/stickers_catalog.dart';
import 'package:abacus_mind/features/board/soroban_widget.dart';
import 'package:abacus_mind/features/themes/abacus_studio_screen.dart';
import 'package:abacus_mind/features/themes/themes_screen.dart';
import 'package:abacus_mind/state/app_controller.dart';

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
  await tester.pump(const Duration(milliseconds: 80));
}

Future<AppController> _createController({
  String themeId = 'wood_unshu_tsuge',
  BeadShape beadShape = BeadShape.biconical,
  List<PlacedSticker> placed = const [],
}) async {
  SharedPreferences.setMockInitialValues({});
  final storage = await AppStorage.create();
  final controller = AppController(storage);
  await controller.updateSettings(
    controller.settings.copyWith(
      localeCode: 'ar',
      themeId: themeId,
      beadShape: beadShape,
      questionSide: QuestionSide.left,
      rodCount: 9,
      placedStickers: placed,
    ),
  );
  return controller;
}

void main() {
  setUpAll(() async {
    await _loadRealFonts();
    await Directory(r'..\..\reports\screenshots\v17').create(recursive: true);
  });

  testWidgets('v17_01_cartoon_anime_tab_ar', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController(
      placed: const [
        PlacedSticker(
          instanceId: 'p_naruto',
          stickerId: 'c01_01_wise_owl',
          x: 0.5,
          y: 0.5,
          scale: 1.8,
          opacity: 0.85,
        ),
      ],
    );
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(
      MaterialPageRoute(
        builder: (_) => const ThemesScreen(initialTabIndex: 3),
      ),
    );
    await tester.pumpAndSettle();
    final chip = find.byKey(const Key('gallery_cat_originalCharacters'));
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    await _precacheVisibleImages(tester);
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../reports/screenshots/v17/v17_01_cartoon_anime_tab_ar.png',
      ),
    );
  });

  testWidgets('v17_02_study_math_tab_ar', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController(
      placed: const [
        PlacedSticker(
          instanceId: 'p_study',
          stickerId: 'c03_01_soroban_abacus',
          x: 0.5,
          y: 0.5,
          scale: 1.8,
          opacity: 0.85,
        ),
      ],
    );
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(
      MaterialPageRoute(
        builder: (_) => const ThemesScreen(initialTabIndex: 3),
      ),
    );
    await tester.pumpAndSettle();
    final chip = find.byKey(const Key('gallery_cat_mathAbacus'));
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.pumpAndSettle();
    await _precacheVisibleImages(tester);
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../reports/screenshots/v17/v17_02_study_math_tab_ar.png',
      ),
    );
  });

  testWidgets('v17_03_studio_behind_rods_ar', (tester) async {
    tester.view.physicalSize = const Size(1830, 824);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController(
      themeId: 'wood_unshu_tsuge',
      beadShape: BeadShape.biconical,
      placed: const [
        PlacedSticker(
          instanceId: 'st_demo',
          stickerId: 'c01_01_wise_owl',
          x: 0.5,
          y: 0.5,
          scale: 2.1,
          opacity: 0.92,
        ),
      ],
    );
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(
      MaterialPageRoute(
        builder: (_) => const AbacusStudioScreen(initialFocusStickers: true),
      ),
    );
    await tester.pumpAndSettle();
    await _precacheVisibleImages(tester);
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../reports/screenshots/v17/v17_03_studio_behind_rods_ar.png',
      ),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
