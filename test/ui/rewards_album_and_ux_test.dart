import 'package:abacus_mind/app/app.dart';
import 'package:abacus_mind/core/engine/soroban_board.dart';
import 'package:abacus_mind/core/engine/soroban_problem_generator.dart';
import 'package:abacus_mind/core/persistence/app_storage.dart';
import 'package:abacus_mind/core/rewards/sticker_rewards_state.dart';
import 'package:abacus_mind/core/theme/soroban_theme.dart';
import 'package:abacus_mind/core/theme/stickers_catalog.dart';
import 'package:abacus_mind/features/board/soroban_widget.dart';
import 'package:abacus_mind/features/challenge/challenge_play_screen.dart';
import 'package:abacus_mind/features/home/animated_hero_soroban.dart';
import 'package:abacus_mind/features/relax/relax_mode_screen.dart';
import 'package:abacus_mind/features/rewards/rewards_album_screen.dart';
import 'package:abacus_mind/features/themes/custom_abacus_studio_screen.dart';
import 'package:abacus_mind/l10n/app_localizations.dart';
import 'package:abacus_mind/shared/widgets/app_scope.dart';
import 'package:abacus_mind/state/app_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

SorobanProblem _makeVerticalProblem(List<int> raw) {
  final terms = <VerticalTerm>[];
  var acc = BigInt.zero;
  for (final n in raw) {
    final isSub = n < 0;
    final val = BigInt.from(n.abs());
    terms.add(VerticalTerm(value: val, isSubtract: isSub));
    acc = isSub ? acc - val : acc + val;
  }
  return SorobanProblem(
    id: 'test_${raw.length}',
    operation: SorobanOperation.verticalChain,
    left: acc,
    right: BigInt.zero,
    answer: acc,
    hintText: '',
    requiredRods: 7,
    verticalTerms: terms,
  );
}

Future<AppController> _createController({
  bool rowHighlight = false,
  String locale = 'ar',
}) async {
  SharedPreferences.setMockInitialValues({});
  final storage = await AppStorage.create();
  final controller = AppController(storage);
  await controller.updateSettings(
    controller.settings.copyWith(
      localeCode: locale,
      rowHighlightEnabled: rowHighlight,
      questionSide: QuestionSide.left,
    ),
  );
  return controller;
}

Widget _wrap({
  required AppController controller,
  required Widget child,
  String locale = 'ar',
}) {
  return AppScope(
    controller: controller,
    child: MaterialApp(
      locale: Locale(locale),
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
  group('Task 2 — Lifecycle-aware AnimatedHeroSoroban', () {
    testWidgets('animates board every 2.7s when active and pauses when inactive', (tester) async {
      final theme = findSorobanTheme('wood_unshu_tsuge');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AnimatedHeroSoroban(
              theme: theme,
              beadShape: BeadShape.biconical,
              maxHeight: 110,
              isActive: true,
            ),
          ),
        ),
      );
      final before = tester
          .widget<SorobanWidget>(find.byKey(const Key('animated_hero_soroban')))
          .board
          .value;
      expect(before, BigInt.from(2027));

      await tester.pump(const Duration(milliseconds: 2800));
      final after = tester
          .widget<SorobanWidget>(find.byKey(const Key('animated_hero_soroban')))
          .board
          .value;
      expect(after, isNot(equals(before)));
      expect(after >= BigInt.from(2027) && after <= BigInt.from(3030), isTrue);

      // Pause via isActive = false
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AnimatedHeroSoroban(
              theme: theme,
              beadShape: BeadShape.biconical,
              maxHeight: 110,
              isActive: false,
            ),
          ),
        ),
      );
      final pausedVal = tester
          .widget<SorobanWidget>(find.byKey(const Key('animated_hero_soroban')))
          .board
          .value;
      await tester.pump(const Duration(milliseconds: 6000));
      final stillPaused = tester
          .widget<SorobanWidget>(find.byKey(const Key('animated_hero_soroban')))
          .board
          .value;
      expect(stillPaused, equals(pausedVal));
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('Task 3 — Silent Auto-Center Single-Column Scrolling (Highlight OFF)', () {
    testWidgets('Challenge 15-row with highlight OFF stays large single-column, zero highlight/border/dimming, and silently auto-centers above Check button', (tester) async {
      final controller = await _createController(rowHighlight: false);
      final prob = _makeVerticalProblem(
        [29, 15, 22, 78, -99, 89, 21, -11, 12, 88, 22, -11, 99, 91, -89],
      );

      for (final sz in [const Size(844, 390), const Size(640, 360)]) {
        await tester.binding.setSurfaceSize(sz);
        await tester.pumpWidget(
          _wrap(
            controller: controller,
            child: ChallengePlayScreen(
              key: ValueKey('ch15_silent_${sz.width}'),
              title: 'كل القواعد • 2D',
              operations: const [SorobanOperation.verticalChain],
              standardOperation: SorobanOperation.verticalChain,
              difficulty: Difficulty.hard,
              questionCount: 5,
              rowCount: 15,
              initialProblems: [prob],
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Single-column scrollable ListView (NO 2-column split, NO stepper footer)
        expect(find.byKey(const Key('practice_vertical_list')), findsOneWidget);
        expect(find.byKey(const Key('practice_static_two_column')), findsNothing);
        expect(find.byKey(const Key('rail_row_counter')), findsNothing);

        final submitTop = tester.getRect(find.byKey(const Key('submit_answer_button'))).top;
        expect(submitTop, lessThanOrEqualTo(sz.height));

        // Zero dimming, zero strikethrough, crisp >=17.5sp single-column text
        final row0Text = tester.widget<Text>(find.byKey(const Key('question_row_text_0')));
        final row1Text = tester.widget<Text>(find.byKey(const Key('question_row_text_1')));
        expect(row0Text.style!.fontSize, greaterThanOrEqualTo(17.5));
        expect(row0Text.style!.decoration, isNull);
        expect(row1Text.style!.fontSize, equals(row0Text.style!.fontSize));
        expect(row0Text.textDirection, TextDirection.ltr);

        // No visible accent border highlight when highlight is OFF
        final firstDecorated = tester.widget<AnimatedContainer>(
          find.descendant(
            of: find.byKey(const Key('question_row_0')),
            matching: find.byType(AnimatedContainer),
          ),
        );
        final dec = firstDecorated.decoration! as BoxDecoration;
        expect((dec.border! as Border).top.color, Colors.transparent);
        expect(tester.takeException(), isNull);
      }
      await tester.binding.setSurfaceSize(null);
    });

    testWidgets('Zen Mode displays gift progress pill and renders without overflow on 640x360', (tester) async {
      final controller = await _createController(rowHighlight: false);
      await tester.binding.setSurfaceSize(const Size(640, 360));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _wrap(
          controller: controller,
          child: const RelaxModeScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('zen_gift_progress_pill')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Settings offline About, How-to-Use, Terms & Privacy screens open cleanly', (tester) async {
      final controller = await _createController();
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(AbacusMindApp(controller: controller));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('bottom_nav_settings')));
      await tester.pumpAndSettle();

      for (final (rowKey, screenKey) in const [
        ('settings_about_mission_row', 'about_mission_screen'),
        ('settings_how_to_use_row', 'how_to_use_screen'),
        ('settings_terms_row', 'terms_of_use_screen'),
        ('settings_privacy_row', 'privacy_safety_screen'),
      ]) {
        await tester.scrollUntilVisible(
          find.byKey(Key(rowKey)),
          220,
          scrollable: find
              .byWidgetPredicate(
                (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
              )
              .first,
        );
        await tester.ensureVisible(find.byKey(Key(rowKey)));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(Key(rowKey)));
        await tester.pumpAndSettle();
        expect(find.byKey(Key(screenKey)), findsOneWidget);
        expect(tester.takeException(), isNull);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
      }
      await tester.pumpWidget(const SizedBox.shrink());
    });
  });

  group('Task 4 — Rewards & Stickers Album Economy & UI', () {
    test(
        'starter pack, lesson, variable 15–20 threshold, 50+ Big Reward (2–4), 4-day warning & 7-day reset',
        () async {
      final controller = await _createController();
      // Starter pack = 10 stickers (1 per category)
      expect(controller.rewards.unlockedCount, 10);
      for (final c in StickerCategory.values) {
        expect(controller.rewards.unlockedCountForCategory(c), 1);
      }

      final day1 = DateTime(2027, 1, 1, 10, 0);
      final day2 = DateTime(2027, 1, 2, 10, 0);
      final day3 = DateTime(2027, 1, 3, 10, 0);

      // Lesson completion unlocks +1
      final rLesson = await controller.completeTutorialStep('c1_l1', now: day1);
      expect(rLesson?.newlyUnlocked.length, 1);
      expect(controller.rewards.unlockedCount, 11);

      // Re-completing same lesson grants nothing
      final rDup = await controller.completeTutorialStep('c1_l1', now: day1);
      expect(rDup, isNull);

      // Inject deterministic threshold = 16 to verify variable [15, 20] progress
      await controller.setRewardsForTesting(
        controller.rewards.copyWith(correctProgress: 0, nextUnlockThreshold: 16),
      );

      // 10 correct adds progress only (10/16) -> no sticker yet
      final rCh10 = await controller.evaluateChallengeRoundReward(
        correctCount: 10,
        totalQuestions: 10,
        now: day1,
      );
      expect(rCh10, isNull);
      expect(controller.rewards.correctProgress, 10);

      // +6 more correct crosses threshold 16 -> unlocks +1 and rolls new threshold in [15, 20]
      final rFl6 = await controller.evaluateFlashRoundReward(
        correctCount: 6,
        totalQuestions: 6,
        now: day2,
      );
      expect(rFl6?.newlyUnlocked.length, 1);
      expect(controller.rewards.correctProgress, 0);
      expect(
        controller.rewards.nextUnlockThreshold,
        inInclusiveRange(15, 20),
      );
      expect(controller.rewards.unlockedCount, 12);

      // 50+ question Big Reward (>=75% accuracy) grants 2–4 bonus stickers + progress unlocks!
      final beforeBig = controller.rewards.unlockedCount;
      final rBig = await controller.evaluateChallengeRoundReward(
        correctCount: 40,
        totalQuestions: 50,
        now: day2,
      );
      expect(rBig?.isBigReward, isTrue);
      expect(rBig!.newlyUnlocked.length, greaterThanOrEqualTo(4));
      expect(controller.rewards.unlockedCount, greaterThan(beforeBig + 2));

      // Day 3 Zen triggers 3-day streak bonus (+2)
      final rZ1 = await controller.recordZenProblemReward(now: day3);
      expect(rZ1?.includedStreakBonus, isTrue);
      expect(rZ1?.newlyUnlocked.length, 2);

      // 4 days inactive -> warningAfter4Days (once per day)
      final day7 = DateTime(2027, 1, 7, 10, 0);
      final warn = await controller.evaluateInactivityStatus(now: day7);
      expect(warn, InactivityCheckStatus.warningAfter4Days);
      final warnRepeat = await controller.evaluateInactivityStatus(now: day7);
      expect(warnRepeat, InactivityCheckStatus.active);

      // 7+ days inactive -> resetAfter7Days preserving 10 starter stickers!
      final day11 = DateTime(2027, 1, 11, 10, 0);
      final reset = await controller.evaluateInactivityStatus(now: day11);
      expect(reset, InactivityCheckStatus.resetAfter7Days);
      expect(controller.rewards.unlockedCount, 10);
      expect(controller.rewards.consecutiveDaysStreak, 0);
      expect(controller.rewards.correctProgress, 0);
    });

    testWidgets('Home Screen keeps 4 bottom nav items and opens Rewards Album + unlocked preview', (tester) async {
      final controller = await _createController();
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(AbacusMindApp(controller: controller));
      await tester.pumpAndSettle();

      // BottomNavigationBar stays strictly 4 tabs
      expect(find.byType(NavigationDestination), findsNWidgets(4));
      expect(find.byKey(const Key('home_rewards_pill')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('nav_rewards_album')),
        220,
        scrollable: find
            .byWidgetPredicate(
              (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
            )
            .first,
      );
      expect(find.byKey(const Key('nav_rewards_album')), findsOneWidget);

      await tester.ensureVisible(find.byKey(const Key('nav_rewards_album')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('nav_rewards_album')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('rewards_album_summary')), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(const Key('rewards_album_total_count'))).data,
        '10 / 200',
      );

      // Tap unlocked starter sticker opens preview dialog
      await tester.tap(find.byKey(const Key('album_sticker_c01_01_wise_owl')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('sticker_preview_dialog')), findsOneWidget);
      await tester.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('Category trophy glows when 20/20 unlocked & locked sticker shows hint in picker', (tester) async {
      final controller = await _createController();
      final cat1 = StickerCatalog.byCategory(StickerCategory.originalCharacters);
      final iso = DateTime(2027, 1, 2).toIso8601String();
      await controller.setRewardsForTesting(
        StickerRewardsState(
          unlockedStickers: {for (final s in cat1) s.id: iso},
          starterGranted: true,
        ),
      );

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _wrap(controller: controller, child: const RewardsAlbumScreen()),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('صديق الأبطال'), findsOneWidget);

      // Locked sticker in Abacus sticker gallery refuses placement & shows Arabic hint
      await tester.pumpWidget(
        _wrap(
          controller: controller,
          child: const Scaffold(body: StickersGalleryView()),
        ),
      );
      await tester.pumpAndSettle();
      final lockedCard = find.byKey(const Key('sticker_card_c02_02_spiral_notebook'));
      await tester.scrollUntilVisible(
        lockedCard,
        240,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(lockedCard);
      await tester.pumpAndSettle();
      expect(controller.settings.placedStickers, isEmpty);
      expect(find.text('اجمعها من التدريبات'), findsWidgets);
    });
  });
}
