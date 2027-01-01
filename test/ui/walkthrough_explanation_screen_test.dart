import 'dart:math' as math;

import 'package:abacus_mind/core/engine/soroban_board.dart';
import 'package:abacus_mind/core/engine/soroban_problem_generator.dart';
import 'package:abacus_mind/core/engine/soroban_walkthrough_engine.dart';
import 'package:abacus_mind/core/persistence/app_storage.dart';
import 'package:abacus_mind/features/board/soroban_widget.dart';
import 'package:abacus_mind/l10n/app_localizations.dart';
import 'package:abacus_mind/shared/widgets/app_scope.dart';
import 'package:abacus_mind/shared/widgets/soroban_walkthrough_view.dart';
import 'package:abacus_mind/state/app_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = math.max(la, lb);
  final darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

Future<AppController> _createController() async {
  SharedPreferences.setMockInitialValues({});
  final storage = await AppStorage.create();
  final controller = AppController(storage);
  await controller.setLocale('ar');
  return controller;
}

Widget _wrap({
  required AppController controller,
  required Widget child,
  required Brightness brightness,
  double textScale = 1.0,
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
  group('Phase 2 — Abacus Explanation Screen UI Fixes & Responsive Redesign', () {
    test('math direction helpers detect equations and isolate inline LTR runs', () {
      expect(isMathExpressionText('22,274 ÷ 86'), isTrue);
      expect(isMathExpressionText('85 × 2 = 170'), isTrue);
      expect(isMathExpressionText('شرح الجمع والطرح'), isFalse);

      final isolated = isolateLtrMathRuns('نضرب 2 × 86 = 172 ثم نطرح 222 - 172 = 50.');
      expect(isolated, contains('\u20662 × 86 = 172\u2069'));
      expect(isolated, contains('\u2066222 - 172 = 50\u2069'));
    });

    testWidgets('division equation stays LTR (22,274 ÷ 86) inside Arabic RTL UI', (tester) async {
      final controller = await _createController();
      final steps = SorobanWalkthroughEngine.explainDivision(
        BigInt.from(22274),
        BigInt.from(86),
        isArabic: true,
      );

      await tester.binding.setSurfaceSize(const Size(844, 390));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _wrap(
          controller: controller,
          brightness: Brightness.dark,
          child: SorobanWalkthroughScreen(
            title: '22,274 ÷ 86',
            customSteps: steps,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final titleFinder = find.byKey(const Key('walkthrough_equation_title'));
      final badgeFinder = find.byKey(const Key('walkthrough_equation_badge'));
      expect(titleFinder, findsOneWidget);
      expect(badgeFinder, findsOneWidget);

      expect(tester.widget<Text>(titleFinder).data, '22,274 ÷ 86');
      expect(tester.widget<Text>(badgeFinder).data, '22,274 ÷ 86');

      final titleDir = tester.widget<Directionality>(
        find.ancestor(of: titleFinder, matching: find.byType(Directionality)).first,
      );
      final badgeDir = tester.widget<Directionality>(
        find.ancestor(of: badgeFinder, matching: find.byType(Directionality)).first,
      );
      expect(titleDir.textDirection, TextDirection.ltr);
      expect(badgeDir.textDirection, TextDirection.ltr);
      expect(tester.widget<Text>(titleFinder).textAlign, TextAlign.right);
      expect(tester.takeException(), isNull);
    });

    for (final brightness in [Brightness.dark, Brightness.light]) {
      testWidgets('all 3 division zone headers meet WCAG AA+ contrast in $brightness', (tester) async {
        final controller = await _createController();
        final steps = SorobanWalkthroughEngine.explainDivision(
          BigInt.from(22274),
          BigInt.from(86),
          isArabic: true,
        );

        await tester.binding.setSurfaceSize(const Size(844, 390));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          _wrap(
            controller: controller,
            brightness: brightness,
            child: SorobanWalkthroughScreen(
              title: '22,274 ÷ 86',
              customSteps: steps,
            ),
          ),
        );
        await tester.pumpAndSettle();

        for (final z in steps.first.zones) {
          final containerFinder = find.byKey(Key('soroban_zone_badge_${z.startRod}'));
          expect(containerFinder, findsOneWidget);
          final container = tester.widget<Container>(containerFinder);
          final deco = container.decoration! as BoxDecoration;
          final bg = deco.color!;
          final textWidget = tester.widget<Text>(
            find.descendant(of: containerFinder, matching: find.byType(Text)),
          );
          final fg = textWidget.style!.color!;
          final ratio = _contrastRatio(fg, bg);
          expect(
            ratio,
            greaterThanOrEqualTo(4.5),
            reason: 'Zone "${z.labelAr}" contrast $ratio must be >= 4.5 in $brightness',
          );
        }
        expect(tester.takeException(), isNull);
      });
    }

    testWidgets('landscape integrates controls in top bar, keeps explanation card compact, and fills width on 7-col board', (tester) async {
      final controller = await _createController();
      final steps = SorobanWalkthroughEngine.explainVerticalChain(
        [
          VerticalTerm(value: BigInt.from(47), isSubtract: false),
          VerticalTerm(value: BigInt.from(98), isSubtract: false),
        ],
        rodCount: 7,
        isArabic: true,
      );

      await tester.binding.setSurfaceSize(const Size(844, 390));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        _wrap(
          controller: controller,
          brightness: Brightness.dark,
          child: SorobanWalkthroughScreen(
            title: 'شرح الجمع والطرح',
            customSteps: steps,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Controls integrated cleanly inside the top bar (no 5-row vertical stack).
      final topBar = find.byKey(const Key('walkthrough_top_bar'));
      expect(find.descendant(of: topBar, matching: find.byKey(const Key('walkthrough_start_button'))), findsOneWidget);
      expect(find.descendant(of: topBar, matching: find.byKey(const Key('walkthrough_speed_stepper'))), findsOneWidget);
      expect(find.descendant(of: topBar, matching: find.byKey(const Key('walkthrough_skip_button'))), findsOneWidget);
      expect(find.byKey(const Key('walkthrough_bottom_controls')), findsNothing);

      // Explanation card hugs 1-2 lines compactly.
      final cardHeight = tester.getSize(find.byKey(const Key('walkthrough_explanation_card'))).height;
      expect(cardHeight, lessThanOrEqualTo(96.0));

      // 7-column abacus balances landscape width cleanly while keeping natural bead ratios.
      final abacusInner = find.descendant(
        of: find.byType(SorobanWidget),
        matching: find.byType(Column),
      ).first;
      final abacusWidth = tester.getSize(abacusInner).width;
      expect(abacusWidth, greaterThanOrEqualTo(844 * 0.70));
      final beadSize = tester.getSize(find.byKey(const Key('soroban_heaven_0')));
      final ratio = beadSize.width / beadSize.height;
      expect(ratio, inInclusiveRange(1.50, 2.15));

      // Verify Next, Prev, Replay, Speed, and Start/Pause controls respond cleanly.
      await tester.tap(find.byKey(const Key('walkthrough_next_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('walkthrough_play_pause')), findsOneWidget);
      await tester.tap(find.byKey(const Key('walkthrough_replay_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('walkthrough_prev_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('walkthrough_speed_minus')));
      await tester.pump();
      expect(tester.widget<Text>(find.byKey(const Key('walkthrough_speed_value'))).data, '0.75x');
      await tester.tap(find.byKey(const Key('walkthrough_speed_plus')));
      await tester.pump();
      expect(tester.widget<Text>(find.byKey(const Key('walkthrough_speed_value'))).data, '1.0x');
      expect(tester.takeException(), isNull);
    });

    testWidgets('responsive & TextScaler.linear(1.5) stress matrix has zero overflow and long text scrolls internally', (tester) async {
      final controller = await _createController();
      final longSteps = [
        SorobanStep(
          rodIndex: 6,
          highlightRods: const {6},
          equationBadge: '22,274 ÷ 86 = 259',
          description: List.filled(
            10,
            'نحسب 2 × 86 = 172 ثم نطرح 222 - 172 = 50 ونواصل الخطوات بهدوء ووضوح.',
          ).join(' '),
          technique: ComplementTechnique.direct,
          resultBoard: SorobanBoard.empty(rodCount: 7),
        ),
      ];
      final divSteps = SorobanWalkthroughEngine.explainDivision(
        BigInt.from(22274),
        BigInt.from(86),
        isArabic: true,
      );

      final matrix = <(Size, double, List<SorobanStep>, String)>[
        (const Size(320, 568), 1.5, divSteps, '22,274 ÷ 86'),
        (const Size(640, 360), 1.5, divSteps, '22,274 ÷ 86'),
        (const Size(844, 390), 1.0, longSteps, 'شرح الجمع والطرح'),
        (const Size(844, 390), 1.5, divSteps, '22,274 ÷ 86'),
        (const Size(768, 1024), 1.35, divSteps, '22,274 ÷ 86'),
        (const Size(1280, 800), 1.5, divSteps, '22,274 ÷ 86'),
      ];

      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (final (size, scale, steps, title) in matrix) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          _wrap(
            controller: controller,
            brightness: Brightness.dark,
            textScale: scale,
            child: SorobanWalkthroughScreen(
              title: title,
              customSteps: steps,
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'Overflow/exception at $size with textScale=$scale ($title)',
        );
        if (size.height > size.width) {
          final startSize = tester.getSize(find.byKey(const Key('walkthrough_start_button')));
          expect(startSize.height, greaterThanOrEqualTo(44.0));
          final prevSize = tester.getSize(find.byKey(const Key('walkthrough_prev_button')));
          expect(prevSize.height, greaterThanOrEqualTo(44.0));
        }
      }
    });
  });
}
