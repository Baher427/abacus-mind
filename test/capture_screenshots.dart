import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:abacus_mind/app/app.dart';
import 'package:abacus_mind/core/engine/soroban_rule_engine.dart';
import 'package:abacus_mind/core/persistence/app_storage.dart';
import 'package:abacus_mind/core/theme/soroban_theme.dart';
import 'package:abacus_mind/features/board/soroban_widget.dart';
import 'package:abacus_mind/features/challenge/challenge_setup_screen.dart';
import 'package:abacus_mind/features/flash_anzan/flash_play_screen.dart';
import 'package:abacus_mind/features/themes/abacus_studio_screen.dart';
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

  // Use Segoe UI / Segoe UI Bold so Arabic & Latin render crisply in goldens.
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
  await tester.pump(const Duration(milliseconds: 60));
}

Future<AppController> _createController({
  AppThemeMode themeMode = AppThemeMode.light,
  int accentColorValue = 0xFF3F51B5,
  String themeId = 'wood_unshu_tsuge',
  BeadShape beadShape = BeadShape.biconical,
  String localeCode = 'ar',
  double beadVolume = 0.90,
  double flashVolume = 0.85,
  double hapticIntensity = 0.70,
}) async {
  SharedPreferences.setMockInitialValues({});
  final storage = await AppStorage.create();
  final controller = AppController(storage);
  await controller.updateSettings(
    controller.settings.copyWith(
      appThemeMode: themeMode,
      appAccentColorValue: accentColorValue,
      themeId: themeId,
      beadShape: beadShape,
      localeCode: localeCode,
      beadVolume: beadVolume,
      flashVolume: flashVolume,
      hapticIntensity: hapticIntensity,
      questionSide: QuestionSide.left,
      rodCount: 9,
    ),
  );
  return controller;
}

void main() {
  setUpAll(() async {
    await _loadRealFonts();
    await Directory(r'..\..\reports\screenshots\v16').create(recursive: true);
  });

  testWidgets('v16_01_settings_theme_language_ar', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController(
      themeMode: AppThemeMode.dark,
      accentColorValue: 0xFF00796B,
      themeId: 'wood_unshu_tsuge',
      localeCode: 'ar',
    );
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bottom_nav_settings')));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../reports/screenshots/v16/v16_01_settings_theme_language_ar.png',
      ),
    );
  });

  testWidgets('v16_02_settings_audio_haptics_ar', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController(
      themeMode: AppThemeMode.light,
      accentColorValue: 0xFF3F51B5,
      localeCode: 'ar',
      beadVolume: 0.75,
      flashVolume: 0.85,
      hapticIntensity: 0.70,
    );
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bottom_nav_settings')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('settings_haptic_intensity_slider')),
      260,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(
      find.byKey(const Key('settings_haptic_intensity_slider')),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../reports/screenshots/v16/v16_02_settings_audio_haptics_ar.png',
      ),
    );
  });

  testWidgets('v16_03_flash_setup_7colors_audio_ar', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController(localeCode: 'ar');
    await controller.updateFlashConfig(
      controller.flashConfig.copyWith(
        colorPreset: FlashColorPreset.turquoise,
        animationStyle: FlashAnimationStyle.fadeScale,
        soundProfile: FlashSoundProfile.zenMarimba,
      ),
    );
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bottom_nav_flash')));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.byKey(const Key('flash_cue_sounds_toggle')),
      280,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(
      find.byKey(const Key('flash_color_preview_box')),
    );
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../reports/screenshots/v16/v16_03_flash_setup_7colors_audio_ar.png',
      ),
    );
  });

  testWidgets('v16_04_flash_play_charcoal_anim_ar', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController(localeCode: 'ar');
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(
      MaterialPageRoute(
        builder: (_) => const FlashPlayScreen(
          initialConfig: FlashSessionConfig(
            colorPreset: FlashColorPreset.charcoal,
            animationStyle: FlashAnimationStyle.fadeScale,
            speedMs: 600,
            ruleConfig: SorobanRuleConfig(digits: 2, rowCount: 5),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pump(const Duration(milliseconds: 220));

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../reports/screenshots/v16/v16_04_flash_play_charcoal_anim_ar.png',
      ),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('v16_05_challenge_setup_clean_ar', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController(localeCode: 'ar');
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute(builder: (_) => const ChallengeSetupScreen()));
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../reports/screenshots/v16/v16_05_challenge_setup_clean_ar.png',
      ),
    );
  });

  testWidgets('v16_06_studio_beamdot_text_glass_ar', (tester) async {
    tester.view.physicalSize = const Size(1830, 824);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController(
      themeId: 'glass_sapphire',
      beadShape: BeadShape.glassCrystal,
      localeCode: 'ar',
    );
    final customGlass = controller.activeTheme.toJson();
    customGlass['unitDotColor'] = 0xFF00E5FF;
    customGlass['numberTextColor'] = 0xFF2DD4BF;
    customGlass['placeLabelColor'] = 0xFF93C5FD;
    customGlass['boardSurfaceColor'] = 0xFF0F172A;
    final seededTheme = SorobanThemeData.fromJson(customGlass);

    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(
      MaterialPageRoute(
        builder: (_) => AbacusStudioScreen(editingTheme: seededTheme),
      ),
    );
    await tester.pumpAndSettle();
    await _precacheVisibleImages(tester);
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../reports/screenshots/v16/v16_06_studio_beamdot_text_glass_ar.png',
      ),
    );
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('v16_07_home_exit_dialog_ar', (tester) async {
    tester.view.physicalSize = const Size(824, 1830);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final controller = await _createController(
      themeMode: AppThemeMode.light,
      accentColorValue: 0xFF00796B,
      localeCode: 'ar',
    );
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile(
        '../../reports/screenshots/v16/v16_07_home_exit_dialog_ar.png',
      ),
    );
  });
}
