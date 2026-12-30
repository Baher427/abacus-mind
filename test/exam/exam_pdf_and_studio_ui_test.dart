import 'dart:io';
import 'dart:typed_data';

import 'package:abacus_mind/core/exam/exam_models.dart';
import 'package:abacus_mind/core/exam/exam_pdf_builder.dart';
import 'package:abacus_mind/core/exam/exam_question_engine.dart';
import 'package:abacus_mind/core/exam/exam_storage_repository.dart';
import 'package:abacus_mind/features/exam_studio/exam_studio_controller.dart';
import 'package:abacus_mind/features/exam_studio/exam_studio_hub_screen.dart';
import 'package:abacus_mind/features/exam_studio/exam_wizard_screen.dart';
import 'package:abacus_mind/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;

Future<ExamPdfFonts> _loadDiskFonts() async {
  final reg = await File('assets/fonts/Tajawal-Regular.ttf').readAsBytes();
  final bold = await File('assets/fonts/Tajawal-Bold.ttf').readAsBytes();
  final mono = await File('assets/fonts/Mono-Bold.ttf').readAsBytes();
  return ExamPdfFonts(
    regular: pw.Font.ttf(ByteData.sublistView(reg)),
    bold: pw.Font.ttf(ByteData.sublistView(bold)),
    monoBold: pw.Font.ttf(ByteData.sublistView(mono)),
  );
}

Widget _wrapApp({
  required Widget child,
  String locale = 'ar',
  double textScale = 1.0,
}) {
  return MaterialApp(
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
    builder: (context, inner) {
      final mq = MediaQuery.of(context);
      return MediaQuery(
        data: mq.copyWith(textScaler: TextScaler.linear(textScale)),
        child: inner ?? const SizedBox.shrink(),
      );
    },
    home: child,
  );
}

void main() {
  test('Offline vector PDF generation: all 5 templates, RTL/LTR, 4 export modes',
      () async {
    final fonts = await _loadDiskFonts();
    final engine = ExamQuestionEngine();

    for (final preset in ExamTemplatePreset.values) {
      for (final isArabic in [true, false]) {
        final cfg = ExamDocumentConfig.fromTemplate(preset, isArabic: isArabic);
        final snap = engine.generateExam(cfg, seed: 42);
        for (final mode in ExamExportMode.values) {
          final bytes = await ExamPdfBuilder.buildPdf(
            config: cfg,
            snapshot: snap,
            exportMode: mode,
            isArabic: isArabic,
            injectedFonts: fonts,
            injectedLogoBytes: null,
          );
          expect(bytes.length, greaterThan(500),
              reason: 'Empty PDF for ${preset.name} / ar=$isArabic / ${mode.name}');
          final header = String.fromCharCodes(bytes.take(5));
          expect(header, '%PDF-');
        }
      }
    }

    // Also test 50-question landscape multi-page PDF with decimal division & Arabic-Indic RTL numerals!
    final bigCfg = ExamDocumentConfig(
      id: 'big50',
      name: 'Big 50',
      metadata: const ExamMetadata(
        title: 'اختبار شامل 50 سؤالاً',
        sheetLanguage: ExamSheetLanguage.arabic,
        numeralStyle: ExamNumeralStyle.arabicIndic,
        durationMinutes: 30,
        instructions: 'أجب بدقة وراجع الحل.',
      ),
      sections: [
        ExamSectionConfig(
          id: 's1',
          title: 'الجمع العمودي',
          category: ExamCategory.addition,
          questionCount: 25,
          displayStyle: QuestionDisplayStyle.vertical,
          constraint: ExamQuestionConstraint.forPreset('add_abacus_rules'),
        ),
        ExamSectionConfig(
          id: 's2',
          title: 'القسمة العشرية',
          category: ExamCategory.division,
          questionCount: 25,
          displayStyle: QuestionDisplayStyle.horizontal,
          constraint: ExamQuestionConstraint.forPreset('div_decimal'),
        ),
      ],
      layout: const ExamLayoutConfig(
        paperSize: ExamPaperSize.a4,
        orientation: ExamPageOrientation.landscape,
        layoutStyle: ExamLayoutStyle.mixed,
      ),
      style: const ExamStyleConfig(
        logoPlacement: ExamLogoPlacement.topRight,
      ),
      createdAtIso: '2026-01-01',
      updatedAtIso: '2026-01-01',
    );
    final bigSnap = engine.generateExam(bigCfg, seed: 777);
    final bigBytes = await ExamPdfBuilder.buildPdf(
      config: bigCfg,
      snapshot: bigSnap,
      exportMode: ExamExportMode.examPlusAnswerKey,
      isArabic: true,
      injectedFonts: fonts,
      injectedLogoBytes: null,
    );
    expect(bigBytes.length, greaterThan(5000));
    expect(String.fromCharCodes(bigBytes.take(5)), '%PDF-');
  });

  group('Exam Studio UI & Extreme Responsive Stress Tests', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('exam_ui_test_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    testWidgets('Hub opens Wizard and walks Steps 1 -> 4 cleanly via Prev/Next', (tester) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = ExamStorageRepository(rootOverride: tempDir);
      final ctrl = ExamStudioController(repository: repo, initialArabic: true);

      await tester.pumpWidget(
        _wrapApp(child: ExamStudioHubScreen(controllerOverride: ctrl)),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('exam_new_blank_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('exam_new_blank_button')));
      await tester.pumpAndSettle();

      // Top step chips are removed.
      expect(find.byKey(const Key('exam_wizard_step_0')), findsNothing);
      expect(find.byKey(const Key('exam_wizard_step_1')), findsNothing);

      // Step 1: Info -> Next to Step 2
      expect(find.byKey(const Key('exam_title_field')), findsOneWidget);
      await tester.tap(find.byKey(const Key('exam_wizard_next_button')));
      await tester.pumpAndSettle();

      // Step 2: Starts empty -> cannot jump to Step 3 until a section is added.
      expect(find.byKey(const Key('exam_allocation_bar')), findsOneWidget);
      expect(find.byKey(const Key('exam_empty_sections_card')), findsOneWidget);
      await tester.tap(find.byKey(const Key('exam_wizard_next_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('exam_allocation_bar')), findsOneWidget);

      // Add a Mental Arithmetic section (Soroban vertical, no legacy preset dropdown).
      await tester.tap(find.byKey(const Key('exam_add_section_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('exam_add_cat_addition')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('exam_section_save_button')), findsOneWidget);
      await tester.tap(find.byKey(const Key('exam_section_save_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('exam_empty_sections_card')), findsNothing);

      // Next -> Step 3: Ordering
      await tester.tap(find.byKey(const Key('exam_wizard_next_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('exam_wizard_prev_button')), findsOneWidget);

      // Next -> Step 4: Layout & Design
      await tester.tap(find.byKey(const Key('exam_wizard_next_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('exam_wizard_next_button')), findsOneWidget);

      // Prev -> back to Step 3
      await tester.tap(find.byKey(const Key('exam_wizard_prev_button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('exam_wizard_prev_button')), findsOneWidget);
    });

    final cases = <(String, Size, String, double)>[
      ('tiny_ar_small', const Size(320, 568), 'ar', 0.75),
      ('tiny_ar_huge', const Size(320, 568), 'ar', 1.80),
      ('tiny_en_huge', const Size(320, 568), 'en', 1.80),
      ('tablet_ar_large', const Size(1024, 768), 'ar', 1.25),
    ];

    for (final (name, size, locale, scale) in cases) {
      testWidgets('Zero overflow on $name across Hub & Wizard Steps 1..4',
          (tester) async {
        tester.view.physicalSize = size;
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final repo = ExamStorageRepository(rootOverride: tempDir);
        final ctrl = ExamStudioController(
          repository: repo,
          initialArabic: locale == 'ar',
        );
        // Pre-add one section so Next walks cleanly through Steps 1 -> 4.
        ctrl.addSection(
          ExamSectionConfig(
            id: 'sec_stress',
            title: locale == 'ar' ? 'الحساب الذهني' : 'Mental',
            category: ExamCategory.addition,
            questionCount: 5,
            displayStyle: QuestionDisplayStyle.vertical,
            constraint: ExamQuestionConstraint.forPreset('add_abacus_rules'),
          ),
        );

        await tester.pumpWidget(
          _wrapApp(
            locale: locale,
            textScale: scale,
            child: ExamStudioHubScreen(controllerOverride: ctrl),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 50));
        expect(tester.takeException(), isNull, reason: 'Hub overflow: $name');

        await tester.pumpWidget(
          _wrapApp(
            locale: locale,
            textScale: scale,
            child: ExamWizardScreen(controller: ctrl),
          ),
        );
        await tester.pump();
        for (var i = 0; i < 4; i++) {
          expect(
            tester.takeException(),
            isNull,
            reason: 'Wizard step $i overflow: $name',
          );
          if (i < 3) {
            await tester.tap(find.byKey(const Key('exam_wizard_next_button')));
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 50));
          }
        }
      });
    }
  });
}
