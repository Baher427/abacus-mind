import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:abacus_mind/app/app_shell_screen.dart';
import 'package:abacus_mind/core/engine/soroban_board.dart';
import 'package:abacus_mind/core/engine/soroban_problem_generator.dart';
import 'package:abacus_mind/core/persistence/app_storage.dart';
import 'package:abacus_mind/core/theme/soroban_theme.dart';
import 'package:abacus_mind/features/onboarding/first_launch_setup_screen.dart';
import 'package:abacus_mind/features/challenge/challenge_play_screen.dart';
import 'package:abacus_mind/features/challenge/challenge_setup_screen.dart';
import 'package:abacus_mind/features/flash_anzan/flash_setup_screen.dart';
import 'package:abacus_mind/features/free_mode/free_mode_screen.dart';
import 'package:abacus_mind/features/settings/settings_screen.dart';
import 'package:abacus_mind/features/themes/abacus_studio_screen.dart';
import 'package:abacus_mind/features/themes/themes_screen.dart';
import 'package:abacus_mind/features/tutorial/tutorial_list_screen.dart';
import 'package:abacus_mind/l10n/app_localizations.dart';
import 'package:abacus_mind/shared/widgets/app_scope.dart';
import 'package:abacus_mind/state/app_controller.dart';

Future<AppController> _controller({String locale = 'en', String theme = 'wood_unshu_tsuge'}) async {
  SharedPreferences.setMockInitialValues({});
  final storage = await AppStorage.create();
  final c = AppController(storage);
  await c.updateSettings(
    c.settings.copyWith(localeCode: locale, themeId: theme, rodCount: 13),
  );
  return c;
}

Widget _app(AppController controller, Widget home, {double textScale = 1.0}) {
  return AppScope(
    controller: controller,
    child: AnimatedBuilder(
      animation: controller,
      builder: (_, _) => MaterialApp(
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
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context).copyWith(
            textScaler: TextScaler.linear(textScale).clamp(
              minScaleFactor: 0.85,
              maxScaleFactor: 1.35,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        ),
        home: home,
      ),
    ),
  );
}

void main() {
  test('Theme catalog contains exactly 10 Wood, 10 Glass, and 10 Ceramic styles (30 total)', () {
    expect(kSorobanThemes.length, 30);
    expect(themesForCategory(MaterialCategory.wood).length, 10);
    expect(themesForCategory(MaterialCategory.glass).length, 10);
    expect(themesForCategory(MaterialCategory.ceramic).length, 10);
  });

  final profiles = [
    ('small_phone_en_1.35x', const Size(320, 568), 'en', 1.35),
    ('phone_ar_rtl_1.25x', const Size(412, 915), 'ar', 1.25),
    ('narrow_split_screen', const Size(360, 420), 'en', 1.0),
    ('small_landscape', const Size(568, 320), 'en', 1.0),
    ('tablet_portrait', const Size(768, 1024), 'ar', 1.15),
    ('tablet_landscape', const Size(1280, 800), 'en', 1.15),
  ];

  for (final (name, size, locale, scale) in profiles) {
    testWidgets('No layout overflow on $name', (tester) async {
      tester.view.physicalSize = size * 2.0;
      tester.view.devicePixelRatio = 2.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final controller = await _controller(locale: locale);

      for (final screen in [
        const AppShellScreen(),
        const FirstLaunchSetupScreen(),
        const FlashSetupScreen(isTab: true),
        const ChallengeSetupScreen(),
        const ThemesScreen(initialTabIndex: 0),
        const ThemesScreen(initialTabIndex: 3),
        const ThemesScreen(initialTabIndex: 4),
        const AbacusStudioScreen(),
        const TutorialListScreen(),
        const SettingsScreen(isTab: true),
        const FreeModeScreen(),
        const ChallengePlayScreen(
          title: 'Mitorizan',
          operations: [SorobanOperation.verticalChain],
          standardOperation: SorobanOperation.verticalChain,
          difficulty: Difficulty.medium,
          questionCount: 5,
          rowCount: 15,
        ),
      ]) {
        await tester.pumpWidget(_app(controller, screen, textScale: scale));
        await tester.pump(const Duration(milliseconds: 200));
        expect(tester.takeException(), isNull, reason: '$name failed on ${screen.runtimeType}');
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
