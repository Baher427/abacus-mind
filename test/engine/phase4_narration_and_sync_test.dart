import 'package:abacus_mind/core/engine/explanation_tokens.dart';
import 'package:abacus_mind/core/engine/soroban_board.dart';
import 'package:abacus_mind/core/engine/soroban_problem_generator.dart';
import 'package:abacus_mind/core/engine/soroban_walkthrough_engine.dart';
import 'package:abacus_mind/core/engine/walkthrough_playback_controller.dart';
import 'package:abacus_mind/core/persistence/app_storage.dart';
import 'package:abacus_mind/l10n/app_localizations.dart';
import 'package:abacus_mind/shared/widgets/app_scope.dart';
import 'package:abacus_mind/shared/widgets/progressive_explanation_text.dart';
import 'package:abacus_mind/shared/widgets/soroban_walkthrough_view.dart';
import 'package:abacus_mind/state/app_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('4.1 Dynamic Arabic Explanation Engine & Math Accuracy', () {
    test('uses natural Arabic singular/dual/plural bead wording', () {
      final s1 = SorobanCalculator.explainAddition(
        BigInt.zero,
        BigInt.from(1),
        rodCount: 5,
        isArabic: true,
      );
      expect(s1.last.resultBoard.value, BigInt.one);
      expect(s1.last.description, contains('خرزة أرضية واحدة'));

      final s2 = SorobanCalculator.explainAddition(
        BigInt.zero,
        BigInt.from(2),
        rodCount: 5,
        isArabic: true,
      );
      expect(s2.last.resultBoard.value, BigInt.from(2));
      expect(s2.last.description, contains('خرزتين أرضيتين'));

      final s3 = SorobanCalculator.explainAddition(
        BigInt.zero,
        BigInt.from(3),
        rodCount: 5,
        isArabic: true,
      );
      expect(s3.last.resultBoard.value, BigInt.from(3));
      expect(s3.last.description, contains('3 خرزات أرضية'));
    });

    test('covers Small Friend 5, Big Friend 10, Mixed, Carry & Borrow accurately', () {
      final f5Add = SorobanCalculator.explainAddition(
        BigInt.one,
        BigInt.from(4),
        rodCount: 5,
        isArabic: true,
      );
      expect(f5Add.last.resultBoard.value, BigInt.from(5));
      expect(f5Add.last.technique, ComplementTechnique.fiveComplement);
      expect(f5Add.last.description, contains('أصدقاء الخمسة'));

      final f5Sub = SorobanCalculator.explainSubtraction(
        BigInt.from(5),
        BigInt.from(4),
        rodCount: 5,
        isArabic: true,
      );
      expect(f5Sub.last.resultBoard.value, BigInt.one);
      expect(f5Sub.last.technique, ComplementTechnique.fiveComplement);

      final carry99 = SorobanCalculator.explainAddition(
        BigInt.from(99),
        BigInt.one,
        rodCount: 5,
        isArabic: true,
      );
      expect(carry99.last.resultBoard.value, BigInt.from(100));
      expect(carry99.last.description, contains('ممتلئ بـ 9'));

      final borrow103 = SorobanCalculator.explainSubtraction(
        BigInt.from(103),
        BigInt.from(8),
        rodCount: 5,
        isArabic: true,
      );
      expect(borrow103.last.resultBoard.value, BigInt.from(95));
      expect(borrow103.last.description, contains('فارغ 0'));

      final mixed = SorobanCalculator.explainAddition(
        BigInt.from(5),
        BigInt.from(7),
        rodCount: 5,
        isArabic: true,
      );
      expect(mixed.last.resultBoard.value, BigInt.from(12));
      expect(mixed.last.technique, ComplementTechnique.mixedComplement);
    });

    test('Multiplication & Division remain accurate and contain clean inline equations', () {
      final mul = SorobanWalkthroughEngine.explainMultiplication(
        BigInt.from(85),
        BigInt.from(2),
        isArabic: true,
      );
      expect(mul.last.resultBoard.value, BigInt.from(170));

      final div = SorobanWalkthroughEngine.explainDivision(
        BigInt.from(22274),
        BigInt.from(86),
        isArabic: true,
      );
      expect(div.any((s) => s.description.contains('2 × 86 = 172')), isTrue);
      expect(div.last.equationBadge, contains('259'));

      final dec = SorobanWalkthroughEngine.explainDivision(
        BigInt.from(153),
        BigInt.from(4),
        decimalPlaces: 2,
        isArabic: true,
      );
      expect(dec.last.equationBadge, contains('38.25'));
    });

    test('tokenizeExplanation preserves whole Arabic words and isolates equations without punctuation', () {
      final tokens = tokenizeExplanation(
        'نثبّت الرقم 2 في منطقة الإجابة (يسار). نضرب 2 × 86 = 172، ونطرحه من 222 (−2، −70 = −100 + 50 − 20، −100).',
      );
      final eqs = tokens
          .where((t) => t.kind == ExplanationTokenKind.mathEquation)
          .map((t) => t.text)
          .toList();
      expect(eqs, [
        '2 × 86 = 172',
        '−2',
        '−70 = −100 + 50 − 20',
        '−100',
      ]);
      // Words stay whole (never single Arabic characters from letter-splitting).
      final arabicWords = tokens
          .where((t) =>
              t.kind == ExplanationTokenKind.word &&
              RegExp(r'[\u0600-\u06FF]').hasMatch(t.text))
          .map((t) => t.text)
          .toList();
      expect(arabicWords, contains('نثبّت'));
      expect(arabicWords, contains('ونطرحه'));
    });
  });

  group('4.2 & 4.3 Progressive Word-by-Word Reveal, Zero Layout Shift & Tight Sync', () {
    testWidgets('card height stays identical across reveal progress and inline 2 × 86 = 172 renders LTR', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final storage = await AppStorage.create();
      final appCtrl = AppController(storage);
      await appCtrl.setLocale('ar');

      final steps = SorobanWalkthroughEngine.explainDivision(
        BigInt.from(22274),
        BigInt.from(86),
        isArabic: true,
      );
      final targetIdx = steps.indexWhere((s) => s.description.contains('2 × 86 = 172'));
      expect(targetIdx, greaterThan(0));

      final heights = <double>[];
      await tester.binding.setSurfaceSize(const Size(844, 390));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      for (final p in [0.15, 0.45, 0.90]) {
        await tester.pumpWidget(
          AppScope(
            controller: appCtrl,
            child: MaterialApp(
              key: ValueKey('p_$p'),
              locale: const Locale('ar'),
              supportedLocales: const [Locale('en'), Locale('ar')],
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              home: SorobanWalkthroughScreen(
                title: '22,274 ÷ 86',
                customSteps: steps,
                initialStepIndex: targetIdx,
                initialStepProgress: p,
              ),
            ),
          ),
        );
        await tester.pump();
        heights.add(
          tester.getSize(find.byKey(const Key('walkthrough_explanation_card'))).height,
        );
      }

      // Strictly zero layout shift across reveal progress!
      expect(heights[0], closeTo(heights[1], 0.01));
      expect(heights[1], closeTo(heights[2], 0.01));

      // Verify inline `2 × 86 = 172` WidgetSpan is strictly LTR.
      final eqFinder = find.byKey(const Key('inline_math_equation_2 × 86 = 172'));
      expect(eqFinder, findsOneWidget);
      expect(tester.widget<Directionality>(eqFinder).textDirection, TextDirection.ltr);
      expect(tester.takeException(), isNull);
    });

    testWidgets('tap-to-complete reveals full narration immediately without stopping playback', (tester) async {
      final steps = SorobanWalkthroughEngine.explainVerticalChain(
        [
          VerticalTerm(value: BigInt.from(47), isSubtract: false),
          VerticalTerm(value: BigInt.from(98), isSubtract: false),
        ],
        rodCount: 7,
        isArabic: true,
      );
      final ctrl = WalkthroughPlaybackController(vsync: tester, steps: steps);
      addTearDown(ctrl.dispose);

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: Scaffold(
              body: GestureDetector(
                key: const Key('tap_card'),
                onTap: ctrl.revealStepTextImmediately,
                child: ProgressiveExplanationText(
                  text: steps[1].description,
                  progressListenable: ctrl.stepProgress,
                  revealedAllListenable: ctrl.stepTextRevealedEarly,
                  style: const TextStyle(fontSize: 13),
                  accentColor: const Color(0xFFE8AD36),
                  isDark: true,
                ),
              ),
            ),
          ),
        ),
      );

      ctrl.startOrTogglePlay();
      await tester.pump(const Duration(milliseconds: 300));
      expect(ctrl.isPlaying, isTrue);
      expect(ctrl.stepTextRevealedEarly.value, isFalse);

      // Tap reveals full text immediately while playback remains running!
      await tester.tap(find.byKey(const Key('tap_card')));
      await tester.pump();
      expect(ctrl.stepTextRevealedEarly.value, isTrue);
      expect(ctrl.isPlaying, isTrue);

      // Changing step resets early reveal cleanly.
      ctrl.nextStep();
      await tester.pump();
      expect(ctrl.stepTextRevealedEarly.value, isFalse);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('zero overflow with progressive RichText & math pills across viewports and 1.5x text scale', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final storage = await AppStorage.create();
      final appCtrl = AppController(storage);
      await appCtrl.setLocale('ar');

      final steps = SorobanWalkthroughEngine.explainDivision(
        BigInt.from(22274),
        BigInt.from(86),
        isArabic: true,
      );
      final targetIdx = steps.indexWhere((s) => s.description.contains('2 × 86 = 172'));

      addTearDown(() => tester.binding.setSurfaceSize(null));
      for (final (size, scale) in [
        (const Size(320, 568), 1.5),
        (const Size(640, 360), 1.5),
        (const Size(844, 390), 1.0),
        (const Size(768, 1024), 1.35),
        (const Size(1280, 800), 1.5),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          AppScope(
            controller: appCtrl,
            child: MaterialApp(
              locale: const Locale('ar'),
              supportedLocales: const [Locale('en'), Locale('ar')],
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              builder: (ctx, inner) => MediaQuery(
                data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.linear(scale)),
                child: inner ?? const SizedBox.shrink(),
              ),
              home: SorobanWalkthroughScreen(
                title: '22,274 ÷ 86',
                customSteps: steps,
                initialStepIndex: targetIdx,
                initialStepProgress: 0.45,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(
          tester.takeException(),
          isNull,
          reason: 'Failed at $size scale=$scale',
        );
      }
    });
  });
}
