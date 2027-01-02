import 'package:abacus_mind/core/engine/soroban_board.dart';
import 'package:abacus_mind/core/engine/soroban_problem_generator.dart';
import 'package:abacus_mind/core/persistence/app_storage.dart';
import 'package:abacus_mind/core/rewards/sticker_rewards_state.dart';
import 'package:abacus_mind/core/theme/stickers_catalog.dart';
import 'package:abacus_mind/features/challenge/challenge_setup_screen.dart';
import 'package:abacus_mind/features/rewards/gift_box_dialog.dart';
import 'package:abacus_mind/features/solver/custom_problem_solver_screen.dart';
import 'package:abacus_mind/l10n/app_localizations.dart';
import 'package:abacus_mind/shared/widgets/app_scope.dart';
import 'package:abacus_mind/shared/widgets/soroban_walkthrough_view.dart';
import 'package:abacus_mind/state/app_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppController> _createController() async {
  SharedPreferences.setMockInitialValues({});
  final storage = await AppStorage.create();
  final controller = AppController(storage);
  await controller.updateSettings(
    controller.settings.copyWith(localeCode: 'ar'),
  );
  return controller;
}

Widget _wrap(AppController controller, Widget child) {
  return AppScope(
    controller: controller,
    child: MaterialApp(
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
      theme: ThemeData.dark(useMaterial3: true),
      home: child,
    ),
  );
}

void main() {
  testWidgets(
      'Solver shows unmistakable [ + | − ] dual toggle, helper cue, and launches walkthrough with resizeToAvoidBottomInset: false',
      (tester) async {
    final controller = await _createController();
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      _wrap(controller, const CustomProblemSolverScreen()),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('اختر + للجمع أو − للطرح'), findsOneWidget);
    expect(find.byKey(const Key('solver_sign_plus_1')), findsOneWidget);
    expect(find.byKey(const Key('solver_sign_minus_1')), findsOneWidget);

    final verticalScroll = find
        .byWidgetPredicate(
          (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
        )
        .first;

    await tester.scrollUntilVisible(
      find.byKey(const Key('solver_row_0')),
      180,
      scrollable: verticalScroll,
    );
    await tester.ensureVisible(find.byKey(const Key('solver_row_0')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('solver_row_0')), '48');
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const Key('solver_row_1')),
      180,
      scrollable: verticalScroll,
    );
    await tester.ensureVisible(find.byKey(const Key('solver_row_1')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('solver_row_1')), '19');
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byKey(const Key('solver_sign_minus_1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('solver_sign_minus_1')));
    await tester.pumpAndSettle();
    expect(find.text('48 − 19'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const Key('solver_start_button')),
      220,
      scrollable: verticalScroll,
    );
    await tester.ensureVisible(find.byKey(const Key('solver_start_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('solver_start_button')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 350));
    await tester.pump();

    expect(find.byType(SorobanWalkthroughScreen), findsOneWidget);
    final scaffold = tester.widget<Scaffold>(
      find.descendant(
        of: find.byType(SorobanWalkthroughScreen),
        matching: find.byType(Scaffold),
      ),
    );
    expect(scaffold.resizeToAvoidBottomInset, isFalse);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets(
      'Reward Gift Dialog keeps buttons strictly inside dialog frame on 844x390 and 640x360 landscape',
      (tester) async {
    final controller = await _createController();
    for (final (size, count) in [
      (const Size(844, 390), 1),
      (const Size(640, 360), 4),
    ]) {
      await tester.binding.setSurfaceSize(size);
      await tester.pumpWidget(
        _wrap(
          controller,
          Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  key: const Key('open_gift_btn'),
                  onPressed: () => showStickerGiftDialog(
                    ctx,
                    RewardUnlockResult(
                      newlyUnlocked: StickerCatalog.all.take(count).toList(),
                      source: count > 1
                          ? RewardTriggerSource.bigSession
                          : RewardTriggerSource.challenge,
                      includedStreakBonus: false,
                      streakDays: 1,
                      isBigReward: count > 1,
                    ),
                  ),
                  child: const Text('Open'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.byKey(const Key('open_gift_btn')));
      await tester.pumpAndSettle();

      final dialogRect =
          tester.getRect(find.byKey(const Key('sticker_gift_dialog')));
      final dismissRect =
          tester.getRect(find.byKey(const Key('gift_dialog_dismiss')));
      expect(dismissRect.bottom, lessThanOrEqualTo(dialogRect.bottom + 1.0));
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('gift_dialog_dismiss')));
      await tester.pumpAndSettle();
    }
    await tester.binding.setSurfaceSize(null);
  });

  testWidgets(
      'Challenge Setup uses unified 10–100 question stepper with Big Reward highlight at 50+',
      (tester) async {
    final controller = await _createController();
    await controller.updateChallengeRuleConfig(
      controller.challengeRuleConfig.copyWith(questionCount: 50),
    );
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(_wrap(controller, const ChallengeSetupScreen()));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('challenge_questions_slider')), findsOneWidget);
    expect(find.byKey(const Key('challenge_big_reward_badge')), findsOneWidget);
    expect(
      SorobanProblemGenerator()
          .generateVerticalChain(difficulty: Difficulty.easy, rowCount: 2)
          .operation,
      SorobanOperation.verticalChain,
    );
    expect(tester.takeException(), isNull);
  });
}
