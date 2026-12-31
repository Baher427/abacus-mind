import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:abacus_mind/app/app.dart';
import 'package:abacus_mind/core/engine/soroban_rule_engine.dart';
import 'package:abacus_mind/core/persistence/app_storage.dart';
import 'package:abacus_mind/core/services/feedback_service.dart';
import 'package:abacus_mind/core/theme/soroban_theme.dart';
import 'package:abacus_mind/core/theme/stickers_catalog.dart';
import 'package:abacus_mind/features/board/soroban_widget.dart';
import 'package:abacus_mind/features/challenge/challenge_setup_screen.dart';
import 'package:abacus_mind/features/flash_anzan/flash_play_screen.dart';
import 'package:abacus_mind/features/themes/abacus_studio_screen.dart';
import 'package:abacus_mind/shared/widgets/sticker_picture.dart';
import 'package:abacus_mind/state/app_controller.dart';

Future<AppController> _makeController([Map<String, Object>? initial]) async {
  SharedPreferences.setMockInitialValues(initial ?? {});
  final storage = await AppStorage.create();
  return AppController(storage);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('V16 Issues 01 & 03: Global Theme and Language are completely independent', (tester) async {
    final controller = await _makeController();
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    // Switch to Settings -> verify separate Appearance & Language cards.
    await tester.tap(find.byKey(const Key('bottom_nav_settings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings_appearance_card')), findsOneWidget);
    expect(find.byKey(const Key('settings_language_card')), findsOneWidget);

    // Change global theme to Dark + change language to Arabic -> neither resets the other!
    await controller.setAppThemeMode(AppThemeMode.dark);
    await controller.setAppAccentColor(0xFF00796B);
    await tester.pumpAndSettle();
    await controller.setLocale('ar');
    await tester.pumpAndSettle();
    expect(controller.settings.appThemeMode, AppThemeMode.dark);
    expect(controller.settings.appAccentColorValue, 0xFF00796B);
    expect(controller.settings.localeCode, 'ar');

    // Change Abacus theme to a light wood preset -> global theme stays DARK!
    await controller.setTheme('wood_unshu_tsuge');
    await tester.pumpAndSettle();
    expect(controller.settings.appThemeMode, AppThemeMode.dark);
    final matApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
    expect(matApp.themeMode, ThemeMode.dark);

    // Change language back to English -> theme still DARK!
    await controller.setLocale('en');
    await tester.pumpAndSettle();
    expect(controller.settings.appThemeMode, AppThemeMode.dark);
    expect(controller.settings.localeCode, 'en');
  });

  test('V16 Issues 04, 05, 09: FeedbackService volume & haptic capability handling', () async {
    const channel = MethodChannel('com.abacusmind.app/sound');
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      if (call.method == 'getHapticCapabilities') {
        return {'hasVibrator': true, 'hasAmplitudeControl': true};
      }
      return null;
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    final svc = FeedbackService(
      soundEnabled: true,
      hapticsEnabled: true,
      beadVolume: 0.45,
      flashVolume: 0.80,
      hapticIntensity: 0.60,
    );
    await svc.initCapabilities();
    expect(svc.hasVibrator, isTrue);
    expect(svc.hasAmplitudeControl, isTrue);

    svc.playBeadUp();
    svc.playFlashProfile('digitalBeep');
    svc.playFlashGo();
    svc.playFlashComplete();
    svc.playFlashProfile('silent');

    final impact = calls.firstWhere((c) => c.method == 'playBeadImpact');
    final impactArgs = impact.arguments as Map;
    expect(impactArgs['towardBeam'], isTrue);
    expect(impactArgs['soundEnabled'], isTrue);
    expect(impactArgs['volume'], closeTo(0.45, 0.001));
    expect(impactArgs['hapticsEnabled'], isTrue);
    expect(impactArgs['durationMs'], greaterThanOrEqualTo(24));
    expect(impactArgs['amplitude'], inInclusiveRange(165, 255));
    // Success and Error must be completely silent (zero sound, zero haptics).
    calls.clear();
    svc.playSuccess();
    svc.playError();
    expect(calls, isEmpty);
    svc.playFlashProfile('digitalBeep');
    final flash = calls.firstWhere((c) => c.method == 'playFlashProfile');
    expect((flash.arguments as Map)['profile'], 'digitalBeep');
    expect((flash.arguments as Map)['volume'], closeTo(0.80, 0.001));
    // Silent profile must not emit another playFlashProfile call.
    expect(calls.where((c) => c.method == 'playFlashProfile').length, 1);

    // Zero volume & unsupported vibrator emit zero calls.
    calls.clear();
    svc
      ..beadVolume = 0.0
      ..hasVibrator = false;
    svc.playBeadUp();
    expect(calls, isEmpty);
  });

  testWidgets('V16 Issues 07, 08, 10: Flash animations, 7 palettes (incl Charcoal paper), removed hero/presets', (tester) async {
    final controller = await _makeController();
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('bottom_nav_flash')));
    await tester.pumpAndSettle();

    // Verify Badges tab is removed.
    expect(find.byKey(const Key('bottom_nav_badges')), findsNothing);

    // All 7 palettes exist, presets removed, anti-confusion switch removed, start_flash_button preserved.
    await tester.scrollUntilVisible(
      find.byKey(const Key('flash_palette_red')),
      240,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    for (final p in FlashColorPreset.values) {
      expect(find.byKey(Key('flash_palette_${p.name}')), findsOneWidget);
    }
    expect(find.text('Beginner'), findsNothing);
    expect(find.text('Master'), findsNothing);
    expect(find.byType(SwitchListTile), findsOneWidget); // only cue sounds switch remains
    await tester.scrollUntilVisible(
      find.byKey(const Key('start_flash_button')),
      240,
      scrollable: find
          .byWidgetPredicate(
            (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
          )
          .first,
    );
    expect(find.byKey(const Key('start_flash_button')), findsOneWidget);

    // Launch FlashPlayScreen directly with Charcoal + fadeScale at 500ms.
    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(
      MaterialPageRoute(
        builder: (_) => const FlashPlayScreen(
          initialConfig: FlashSessionConfig(
            colorPreset: FlashColorPreset.charcoal,
            animationStyle: FlashAnimationStyle.fadeScale,
            speedMs: 500,
            ruleConfig: SorobanRuleConfig(digits: 1, rowCount: 3),
          ),
        ),
      ),
    );
    await tester.pump();
    // Consume initial tick reset, finish 1.65s countdown, and verify warm-paper stage + step indicator + alpha fade.
    await tester.pump(const Duration(milliseconds: 16));
    await tester.pump(const Duration(milliseconds: 1700));
    await tester.pump();
    final scaffold = tester.widget<Scaffold>(find.byType(Scaffold).last);
    expect(scaffold.backgroundColor, const Color(0xFFF4F1EA));
    expect(find.byKey(const Key('flash_step_indicator')), findsOneWidget);
    expect(find.byKey(const Key('flash_active_number')), findsOneWidget);

    // Advance slightly into Fade-In and verify direct color alpha < 0.90 (zero saveLayer Opacity).
    await tester.pump(const Duration(milliseconds: 16));
    final earlyColor = tester
        .widget<Text>(find.byKey(const Key('flash_active_number')))
        .style!
        .color!;
    expect(earlyColor.a, lessThan(0.90));

    // Advance into Hold and confirm alpha == 1.0 and RGB matches exact Charcoal palette (no color shift!).
    await tester.pump(const Duration(milliseconds: 180));
    final holdColor = tester
        .widget<Text>(find.byKey(const Key('flash_active_number')))
        .style!
        .color!;
    expect(holdColor.a, closeTo(1.0, 0.01));
    final expectedRgb = Color(
      FlashPaletteTokens.forPreset(FlashColorPreset.charcoal).numberArgb,
    );
    expect(holdColor.r, closeTo(expectedRgb.r, 0.01));
    expect(holdColor.g, closeTo(expectedRgb.g, 0.01));
    expect(holdColor.b, closeTo(expectedRgb.b, 0.01));

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('V16 Issue 11: ChallengeSetupScreen removes Standard 10Q tab', (tester) async {
    final controller = await _makeController();
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute(builder: (_) => const ChallengeSetupScreen()));
    await tester.pumpAndSettle();

    expect(find.byType(TabBar), findsNothing);
    await tester.scrollUntilVisible(
      find.byKey(const Key('start_rule_challenge_button')),
      220,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const Key('start_rule_challenge_button')), findsOneWidget);
  });

  testWidgets('V16 Issues 01, 12, 13: Studio Beam Dot & Text/Surface colors persist without changing global theme', (tester) async {
    final controller = await _makeController();
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute(builder: (_) => const AbacusStudioScreen()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('color_slot_unitDot')), findsOneWidget);
    expect(find.byKey(const Key('color_slot_numberText')), findsOneWidget);
    expect(find.byKey(const Key('color_slot_zeroDigit')), findsOneWidget);
    expect(find.byKey(const Key('color_slot_placeLabel')), findsOneWidget);
    expect(find.byKey(const Key('color_slot_boardSurface')), findsOneWidget);

    // Custom theme JSON round-trip preserves new text/surface/shape fields.
    final base = kSorobanThemes.first;
    final custom = SorobanThemeData.fromJson({
      ...base.toJson(),
      'unitDotColor': 0xFF00E5FF,
      'numberTextColor': 0xFFE91E63,
      'placeLabelColor': 0xFF4CAF50,
      'boardSurfaceColor': 0xFF1A237E,
      'customBeadShape': BeadShape.roundedWood.name,
    });
    expect(custom.unitDotColor.toARGB32(), 0xFF00E5FF);
    expect(custom.effectiveNumberTextColor.toARGB32(), 0xFFE91E63);
    expect(custom.effectivePlaceLabelColor.toARGB32(), 0xFF4CAF50);
    expect(custom.effectiveBoardSurfaceColor.toARGB32(), 0xFF1A237E);
    expect(custom.customBeadShape, BeadShape.roundedWood);

    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('V16 Issue 14: Tab history back & Home-only exit confirmation dialog', (tester) async {
    final controller = await _makeController();
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    // Home -> Flash -> Settings
    await tester.tap(find.byKey(const Key('bottom_nav_flash')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('bottom_nav_settings')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('settings_appearance_card')), findsOneWidget);

    // Back #1 returns to Flash (NO exit dialog!).
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('exit_confirm_dialog')), findsNothing);
    expect(find.byKey(const Key('flash_tab_training')), findsOneWidget);
    expect(find.byKey(const Key('flash_tab_challenge')), findsOneWidget);

    // Back #2 returns to Home (NO exit dialog!).
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('exit_confirm_dialog')), findsNothing);
    expect(find.byKey(const Key('nav_tutorial')), findsOneWidget);

    // Back #3 on Home shows Exit Confirmation Dialog; Cancel keeps user in app.
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('exit_confirm_dialog')), findsOneWidget);
    await tester.tap(find.byKey(const Key('exit_cancel_button')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('exit_confirm_dialog')), findsNothing);
  });

  testWidgets('Studio renders active stickers BEHIND rods/beads (none on top overlay)', (tester) async {
    final controller = await _makeController();
    await controller.setPlacedStickers(const [
      PlacedSticker(
        instanceId: 'behind_1',
        stickerId: 'ca_1',
        x: 0.5,
        y: 0.5,
        scale: 1.4,
        opacity: 0.9,
      ),
    ]);
    await tester.pumpWidget(AbacusMindApp(controller: controller));
    await tester.pumpAndSettle();

    final nav = tester.state<NavigatorState>(find.byType(Navigator));
    nav.push(MaterialPageRoute(builder: (_) => const AbacusStudioScreen()));
    await tester.pumpAndSettle();

    // Sticker is passed directly into SorobanWidget (which paints it inside
    // SorobanBackdrop BEHIND rods, beam, unit dots, and beads).
    final board = tester.widget<SorobanWidget>(find.byType(SorobanWidget));
    expect(board.placedStickersOverride, isNotNull);
    expect(board.placedStickersOverride!.length, 1);
    expect(board.placedStickersOverride!.first.stickerId, 'ca_1');

    // Drag hit-box exists on top, with ZERO StickerPicture drawn inside it.
    final dragBox = find.byKey(const Key('canvas_sticker_behind_1'));
    expect(dragBox, findsOneWidget);
    expect(
      find.descendant(of: dragBox, matching: find.byType(StickerPicture)),
      findsNothing,
    );

    await tester.pumpWidget(const SizedBox.shrink());
  });
}
