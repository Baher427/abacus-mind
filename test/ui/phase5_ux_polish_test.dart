import 'package:abacus_mind/core/engine/soroban_board.dart';
import 'package:abacus_mind/core/engine/soroban_problem_generator.dart';
import 'package:abacus_mind/core/engine/soroban_rule_engine.dart';
import 'package:abacus_mind/core/engine/soroban_walkthrough_engine.dart';
import 'package:abacus_mind/core/engine/walkthrough_playback_controller.dart';
import 'package:abacus_mind/core/persistence/app_storage.dart';
import 'package:abacus_mind/core/theme/bead_shape.dart';
import 'package:abacus_mind/features/board/soroban_widget.dart';
import 'package:abacus_mind/features/challenge/challenge_play_screen.dart';
import 'package:abacus_mind/features/flash_anzan/flash_play_screen.dart';
import 'package:abacus_mind/features/solver/custom_problem_solver_screen.dart';
import 'package:abacus_mind/l10n/app_localizations.dart';
import 'package:abacus_mind/shared/widgets/app_scope.dart';
import 'package:abacus_mind/shared/widgets/progressive_explanation_text.dart';
import 'package:abacus_mind/shared/widgets/soroban_walkthrough_view.dart';
import 'package:abacus_mind/state/app_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

SorobanProblem _build15RowProblem() {
  const raw = [29, 15, 22, 78, -99, 89, 21, -11, 12, 88, 22, -11, 99, 91, -89];
  final terms = <VerticalTerm>[];
  var acc = BigInt.zero;
  for (final n in raw) {
    final isSub = n < 0;
    final val = BigInt.from(n.abs());
    terms.add(VerticalTerm(value: val, isSubtract: isSub));
    acc = isSub ? acc - val : acc + val;
  }

  return SorobanProblem(
    id: 'p5_15row_test',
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
  QuestionSide questionSide = QuestionSide.left,
  double walkthroughSpeed = 1.0,
}) async {
  SharedPreferences.setMockInitialValues({});
  final storage = await AppStorage.create();
  final controller = AppController(storage);
  await controller.updateSettings(
    controller.settings.copyWith(
      localeCode: 'ar',
      questionSide: questionSide,
      walkthroughSpeed: walkthroughSpeed,
      rowHighlightEnabled: true,
    ),
  );
  return controller;
}

Widget _wrap({
  required AppController controller,
  required Widget child,
  double textScale = 1.0,
  Brightness brightness = Brightness.dark,
}) {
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
      theme: ThemeData(
        brightness: brightness,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE8AD36),
          brightness: brightness,
        ),
        useMaterial3: true,
      ),
      builder: (context, inner) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(textScaler: TextScaler.linear(textScale)),
          child: inner ?? const SizedBox.shrink(),
        );
      },
      home: child,
    ),
  );
}

void main() {
  group('Phase 5 — UX Polish, Vertical Column, Top Controls & Speed Stepper', () {
    testWidgets('Req 1: 15-row practice column preserves >=17.5sp font, auto-centers, LTR minus signs, and zero clipping under error banner on 640x360', (tester) async {
      final controller = await _createController();
      final prob = _build15RowProblem();
      await tester.binding.setSurfaceSize(const Size(640, 360));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _wrap(
          controller: controller,
          child: ChallengePlayScreen(
            title: 'كل القواعد • 2D',
            operations: const [SorobanOperation.verticalChain],
            standardOperation: SorobanOperation.verticalChain,
            difficulty: Difficulty.medium,
            questionCount: 5,
            rowCount: 15,
            initialProblems: [prob],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Trigger real red error banner (board = 0 != 356).
      await tester.tap(find.byKey(const Key('submit_answer_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('challenge_wrong_banner')), findsOneWidget);
      expect(find.byKey(const Key('submit_answer_button')), findsOneWidget);
      expect(find.byKey(const Key('rail_row_counter')), findsOneWidget);

      // Submit button & row counter remain cleanly inside viewport bounds.
      final submitRect = tester.getRect(find.byKey(const Key('submit_answer_button')));
      final counterRect = tester.getRect(find.byKey(const Key('rail_row_counter')));
      expect(submitRect.bottom, lessThanOrEqualTo(360.0));
      expect(counterRect.bottom, lessThanOrEqualTo(360.0));

      // Legibility floors enforced even with 15 rows on small 640x360 landscape.
      final activeRowText = tester.widget<Text>(find.byKey(const Key('question_row_text_0')));
      final normalRowText = tester.widget<Text>(find.byKey(const Key('question_row_text_1')));
      expect(activeRowText.style!.fontSize, greaterThanOrEqualTo(21.0));
      expect(normalRowText.style!.fontSize, greaterThanOrEqualTo(17.5));
      expect(normalRowText.textDirection, TextDirection.ltr);

      // Advance rows down to row 8 and verify ListView scrolled smoothly.
      for (var i = 0; i < 8; i++) {
        await tester.tap(find.byKey(const Key('rail_next_row')));
        await tester.pump(const Duration(milliseconds: 260));
      }
      await tester.pumpAndSettle();
      expect(tester.widget<Text>(find.byKey(const Key('rail_row_counter'))).data, '9/15');
      expect(find.byKey(const Key('question_row_8')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Req 2: Walkthrough embeds synced vertical column for 15-row Add/Sub, keeps top bar concise, swaps sides, jumps on tap, and hides column for Division/Multiplication', (tester) async {
      final controller = await _createController(questionSide: QuestionSide.left);
      final prob = _build15RowProblem();
      await tester.binding.setSurfaceSize(const Size(844, 390));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _wrap(
          controller: controller,
          child: SorobanWalkthroughScreen(
            title: prob.displayExpression,
            problem: prob,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Concise top bar title (NOT flattened 15-row equation).
      final titleText = tester.widget<Text>(find.byKey(const Key('walkthrough_equation_title'))).data!;
      expect(titleText, contains('15'));
      expect(titleText.contains('+ 22 + 78'), isFalse);

      // Vertical column rendered on the left (matching persisted preference).
      final railFinder = find.byKey(const Key('walkthrough_vertical_column'));
      expect(railFinder, findsOneWidget);
      expect(tester.getCenter(railFinder).dx, lessThan(422.0));

      // Swap to right side via top bar flip button and verify persistence.
      await tester.tap(find.byKey(const Key('walkthrough_flip_question_side')));
      await tester.pumpAndSettle();
      expect(controller.settings.questionSide, QuestionSide.right);
      expect(tester.getCenter(railFinder).dx, greaterThan(422.0));

      // Tap row 5 (`questionIndex == 4`) to jump cleanly to row 5's first step.
      await tester.tap(find.byKey(const Key('walkthrough_row_4')));
      await tester.pump(const Duration(milliseconds: 250));
      final cardText = tester.widget<ProgressiveExplanationText>(
        find.byType(ProgressiveExplanationText),
      ).text;
      expect(cardText, contains('السطر 5'));

      // Division walkthrough MUST omit vertical column so 13-rod board keeps full width.
      await tester.pumpWidget(
        _wrap(
          controller: controller,
          child: SorobanWalkthroughScreen(
            title: '22,274 ÷ 86',
            customSteps: SorobanWalkthroughEngine.explainDivision(
              BigInt.from(22274),
              BigInt.from(86),
              isArabic: true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('walkthrough_vertical_column')), findsNothing);
      expect(find.byKey(const Key('walkthrough_flip_question_side')), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Req 3: Unified top controls in Flash (Result + embedded Walkthrough) and Custom Solver across Landscape & Portrait', (tester) async {
      final controller = await _createController();
      final prob = _build15RowProblem();
      const cfg = FlashSessionConfig(
        playMode: FlashPlayMode.challenge,
        inputMode: FlashInputMode.keypad,
      );

      // Flash Result Landscape: all action controls live inside top bar.
      await tester.binding.setSurfaceSize(const Size(844, 390));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _wrap(
          controller: controller,
          child: FlashPlayScreen(
            key: const ValueKey('flash_landscape_result'),
            initialConfig: cfg,
            initialProblem: prob,
            previewResultMode: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      final flashTopBar = find.byKey(const Key('flash_top_bar'));
      expect(find.descendant(of: flashTopBar, matching: find.byKey(const Key('flash_watch_walkthrough_button'))), findsOneWidget);
      expect(find.descendant(of: flashTopBar, matching: find.byKey(const Key('flash_next_button'))), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Open embedded walkthrough inside Flash -> uses unified walkthrough top bar!
      await tester.tap(find.byKey(const Key('flash_watch_walkthrough_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('walkthrough_top_bar')), findsOneWidget);
      expect(find.byKey(const Key('walkthrough_bottom_controls')), findsNothing);
      expect(find.byKey(const Key('walkthrough_vertical_column')), findsOneWidget);

      // Flash Portrait 390x844: two-row top header stays at TOP with >=44dp target.
      await tester.binding.setSurfaceSize(const Size(390, 844));
      await tester.pumpWidget(
        _wrap(
          controller: controller,
          child: FlashPlayScreen(
            key: const ValueKey('flash_portrait_result'),
            initialConfig: cfg,
            initialProblem: prob,
            previewResultMode: true,
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('flash_top_controls_row2')), findsOneWidget);
      expect(tester.getTopLeft(find.byKey(const Key('flash_top_bar'))).dy, lessThan(40.0));
      expect(tester.getSize(find.byKey(const Key('flash_watch_walkthrough_button'))).height, greaterThanOrEqualTo(44.0));
      expect(tester.takeException(), isNull);

      // Custom Solver places primary explain action in top bar.
      await tester.pumpWidget(
        _wrap(
          controller: controller,
          child: const CustomProblemSolverScreen(),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const Key('solver_top_bar')),
          matching: find.byKey(const Key('solver_start_button')),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('Req 4: 1.0x default is 30% slower than Phase 4 baseline, − / + stepper clamps 0.5x..1.5x, rescales mid-step, and persists', (tester) async {
      final controller = await _createController();
      final steps = SorobanWalkthroughEngine.explainVerticalChain(
        [
          VerticalTerm(value: BigInt.from(47), isSubtract: false),
          VerticalTerm(value: BigInt.from(98), isSubtract: false),
        ],
        rodCount: 7,
        isArabic: true,
      );

      final playback = WalkthroughPlaybackController(
        vsync: tester,
        steps: steps,
        initialStepIndex: 1,
      );
      addTearDown(playback.dispose);

      // Default 1.0x is 30% slower speed than Phase 4 baseline (3200ms -> 4570ms).
      expect(playback.speedMultiplier, 1.0);
      expect(playback.currentStepDuration.inMilliseconds, greaterThanOrEqualTo(4500));

      final d1x = playback.currentStepDuration.inMilliseconds;
      playback.stepSlower(); // 0.75x
      expect(playback.speedMultiplier, 0.75);
      expect(playback.currentStepDuration.inMilliseconds, greaterThan(d1x));

      playback.stepSlower(); // 0.5x (minimum)
      expect(playback.speedMultiplier, 0.5);
      expect(playback.canSlowDown, isFalse);
      playback.stepSlower();
      expect(playback.speedMultiplier, 0.5);

      playback.setSpeedMultiplier(1.5); // maximum
      expect(playback.canSpeedUp, isFalse);
      expect(playback.currentStepDuration.inMilliseconds, lessThan(d1x));

      // Widget stepper UI & persistence.
      await tester.binding.setSurfaceSize(const Size(844, 390));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        _wrap(
          controller: controller,
          child: SorobanWalkthroughScreen(
            title: '2 صف',
            customSteps: steps,
            verticalTerms: [
              VerticalTerm(value: BigInt.from(47), isSubtract: false),
              VerticalTerm(value: BigInt.from(98), isSubtract: false),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.widget<Text>(find.byKey(const Key('walkthrough_speed_value'))).data, '1.0x');
      await tester.tap(find.byKey(const Key('walkthrough_speed_plus')));
      await tester.pump();
      expect(controller.settings.walkthroughSpeed, 1.25);

      // Verify reload persistence from SharedPreferences.
      final reloadedStorage = await AppStorage.create();
      expect(reloadedStorage.loadSettings().walkthroughSpeed, 1.25);
      expect(tester.takeException(), isNull);
    });

    testWidgets('Req 5: Full multi-device responsive & TextScaler(0.85..1.5) zero-overflow matrix', (tester) async {
      final controller = await _createController();
      final prob = _build15RowProblem();
      final sizes = <Size>[
        const Size(320, 568),
        const Size(640, 360),
        const Size(390, 844),
        const Size(844, 390),
        const Size(430, 932),
        const Size(932, 430),
        const Size(768, 1024),
        const Size(1280, 800),
      ];
      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (final size in sizes) {
        for (final scale in [0.85, 1.0, 1.5]) {
          await tester.binding.setSurfaceSize(size);
          await tester.pumpWidget(
            _wrap(
              controller: controller,
              textScale: scale,
              child: SorobanWalkthroughScreen(
                title: prob.displayExpression,
                problem: prob,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            tester.takeException(),
            isNull,
            reason: 'Walkthrough overflow at $size with textScale=$scale',
          );
          expect(
            find.byType(SorobanWidget),
            findsOneWidget,
          );
        }
      }
    });
  });
}
