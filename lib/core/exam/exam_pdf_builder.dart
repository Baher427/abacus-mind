import 'dart:io';

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../engine/soroban_board.dart';
import 'exam_models.dart';

/// Pre-loaded offline font bundle cached across PDF builds.
class ExamPdfFonts {
  const ExamPdfFonts({
    required this.regular,
    required this.bold,
    required this.monoBold,
  });

  final pw.Font regular;
  final pw.Font bold;
  final pw.Font monoBold;
}

/// Localized labels passed into [ExamPdfBuilder.buildPdf].
class ExamPdfLabels {
  const ExamPdfLabels({
    this.studentName = 'Student Name',
    this.trainerName = 'Trainer',
    this.date = 'Date',
    this.classGroup = 'Group',
    this.grade = 'Level',
    this.duration = 'Time',
    this.minutesShort = 'min',
    this.score = 'Score',
    this.instructions = 'Instructions',
    this.answerKeyTitle = 'Answer Key',
    this.pageWord = 'Page',
    this.ofWord = '/',
    this.remainderPrefix = 'R',
    this.defaultExamTitle = 'Exam Sheet',
    this.questionsLabel = 'Questions',
  });

  final String studentName;
  final String trainerName;
  final String date;
  final String classGroup;
  final String grade;
  final String duration;
  final String minutesShort;
  final String score;
  final String instructions;
  final String answerKeyTitle;
  final String pageWord;
  final String ofWord;
  final String remainderPrefix;
  final String defaultExamTitle;
  final String questionsLabel;

  factory ExamPdfLabels.forSheetLanguage(ExamSheetLanguage lang) =>
      lang == ExamSheetLanguage.arabic
          ? const ExamPdfLabels(
              studentName: 'اسم الطالب',
              trainerName: 'المدرب',
              date: 'التاريخ',
              classGroup: 'المجموعة',
              grade: 'المستوى',
              duration: 'الزمن',
              minutesShort: 'دقيقة',
              score: 'الدرجة',
              instructions: 'التعليمات',
              answerKeyTitle: 'نموذج الإجابات (السؤال + الحل)',
              pageWord: '',
              ofWord: '/',
              remainderPrefix: '',
              defaultExamTitle: 'ورقة اختبار',
              questionsLabel: 'عدد الأسئلة',
            )
          : const ExamPdfLabels(
              studentName: 'Student Name',
              trainerName: 'Trainer',
              date: 'Date',
              classGroup: 'Group',
              grade: 'Level',
              duration: 'Time',
              minutesShort: 'min',
              score: 'Score',
              instructions: 'Instructions',
              answerKeyTitle: 'Answer Key (Question + Solution)',
              pageWord: '',
              ofWord: '/',
              remainderPrefix: '',
              defaultExamTitle: 'Exam Sheet',
              questionsLabel: 'Questions',
            );

  factory ExamPdfLabels.defaults({required bool isArabic}) =>
      ExamPdfLabels.forSheetLanguage(
        isArabic ? ExamSheetLanguage.arabic : ExamSheetLanguage.english,
      );
}

/// Offline-first vector PDF document builder producing classic Soroban/Abacus
/// exam sheets matching authentic competition layout:
/// - Vertical mental arithmetic rendered as **continuous solid-bordered strips**
///   (`1..10` adaptive balanced columns, zero floating gaps, zero ghost cells).
/// - Horizontal arithmetic / multiplication / division rendered as **classic
///   side-by-side zebra-striped numbered tables**.
/// - Clean transparent cutout `Abacus Mind` logo, optional blank-default header
///   fields, bare centered page numbers (`1`, `2` / `١`, `٢`), RTL Arabic-Indic
///   vs LTR Western flow, and full Question+Answer solution pages.
class ExamPdfBuilder {
  ExamPdfBuilder._();

  static const _zebraTint = PdfColor.fromInt(0xFFF3F1EB);
  static const _answerCellTint = PdfColor.fromInt(0xFFEAF0F7);

  static ExamPdfFonts? _cachedFonts;
  static Uint8List? _cachedAppMark;

  static Future<ExamPdfFonts> loadFonts() async {
    if (_cachedFonts != null) return _cachedFonts!;
    final regularData =
        await rootBundle.load('assets/fonts/Tajawal-Regular.ttf');
    final boldData = await rootBundle.load('assets/fonts/Tajawal-Bold.ttf');
    final monoData = await rootBundle.load('assets/fonts/Mono-Bold.ttf');
    _cachedFonts = ExamPdfFonts(
      regular: pw.Font.ttf(regularData),
      bold: pw.Font.ttf(boldData),
      monoBold: pw.Font.ttf(monoData),
    );
    return _cachedFonts!;
  }

  static Future<Uint8List?> loadLogoBytes(ExamMetadata meta) async {
    final customPath = meta.customLogoPath;
    if (customPath != null && customPath.isNotEmpty) {
      final f = File(customPath);
      if (await f.exists()) {
        return f.readAsBytes();
      }
    }
    if (meta.useAppLogo) {
      if (_cachedAppMark != null) return _cachedAppMark;
      try {
        final data = await rootBundle.load('assets/images/abacus_mind_mark.png');
        _cachedAppMark = data.buffer.asUint8List();
        return _cachedAppMark;
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  static PdfPageFormat resolvePageFormat(ExamLayoutConfig layout) {
    final base = switch (layout.paperSize) {
      ExamPaperSize.a4 => PdfPageFormat.a4,
      ExamPaperSize.letter => PdfPageFormat.letter,
      ExamPaperSize.a5 => PdfPageFormat.a5,
      ExamPaperSize.legal => PdfPageFormat.legal,
    };
    final isLandscape = layout.orientation == ExamPageOrientation.landscape;
    final format = isLandscape ? base.landscape : base.portrait;
    final marginMm = isLandscape ? 10.0 : 12.0;
    final m = marginMm * PdfPageFormat.mm;
    return format.copyWith(
      marginTop: m,
      marginBottom: (marginMm + 1.5) * PdfPageFormat.mm,
      marginLeft: m,
      marginRight: m,
    );
  }

  static Future<Uint8List> buildPdf({
    required ExamDocumentConfig config,
    required GeneratedExamSnapshot snapshot,
    required ExamExportMode exportMode,
    required bool isArabic,
    ExamPdfLabels? labels,
    ExamPdfFonts? injectedFonts,
    Uint8List? injectedLogoBytes,
  }) async {
    final fonts = injectedFonts ?? await loadFonts();
    final logoBytes = injectedLogoBytes ?? await loadLogoBytes(config.metadata);
    final isArabicText =
        config.metadata.sheetLanguage == ExamSheetLanguage.arabic;
    final numStyle = config.metadata.numeralStyle;
    final isArabicNums = numStyle == ExamNumeralStyle.arabicIndic;
    final lbl = labels ??
        ExamPdfLabels.forSheetLanguage(config.metadata.sheetLanguage);

    final pageFormat = resolvePageFormat(config.layout);
    final isLandscape =
        config.layout.orientation == ExamPageOrientation.landscape;
    final accent = PdfColor.fromInt(config.style.accentColorValue);
    final accentLight = _mixWithWhite(accent, 0.91);
    final accentBorder = _mixWithWhite(accent, 0.55);
    final textDir = isArabicText ? pw.TextDirection.rtl : pw.TextDirection.ltr;

    final doc = pw.Document(
      title: config.metadata.title.trim().isEmpty
          ? lbl.defaultExamTitle
          : config.metadata.title.trim(),
      author: 'Abacus Mind',
      theme: pw.ThemeData.withFont(
        base: fonts.regular,
        bold: fonts.bold,
        fontFallback: [fonts.monoBold, fonts.regular],
      ),
    );

    final logoImage = logoBytes != null ? pw.MemoryImage(logoBytes) : null;
    var firstKeyPageNumber = 1;

    if (exportMode == ExamExportMode.questionsOnly ||
        exportMode == ExamExportMode.questionsWithAnswers ||
        exportMode == ExamExportMode.examPlusAnswerKey) {
      final inlineAnswers = exportMode == ExamExportMode.questionsWithAnswers;
      doc.addPage(
        pw.MultiPage(
          pageFormat: pageFormat,
          textDirection: textDir,
          header: (ctx) => ctx.pageNumber == 1
              ? pw.SizedBox.shrink()
              : _buildRepeatHeader(
                  config: config,
                  lbl: lbl,
                  fonts: fonts,
                  accent: accent,
                  textDir: textDir,
                  isAnswerKey: false,
                ),
          footer: (ctx) => _buildFooter(
            ctx: ctx,
            config: config,
            fonts: fonts,
            numStyle: numStyle,
          ),
          build: (ctx) => _buildSheetBody(
            config: config,
            snapshot: snapshot,
            lbl: lbl,
            fonts: fonts,
            accent: accent,
            accentLight: accentLight,
            accentBorder: accentBorder,
            textDir: textDir,
            numStyle: numStyle,
            isArabicNums: isArabicNums,
            isLandscape: isLandscape,
            showAnswers: inlineAnswers,
            isAnswerKeyPage: false,
            logoImage: logoImage,
          ),
        ),
      );
      firstKeyPageNumber = doc.document.pdfPageList.pages.length + 1;
    }

    if (exportMode == ExamExportMode.separateAnswerKey ||
        exportMode == ExamExportMode.examPlusAnswerKey) {
      doc.addPage(
        pw.MultiPage(
          pageFormat: pageFormat,
          textDirection: textDir,
          header: (ctx) => ctx.pageNumber == firstKeyPageNumber
              ? pw.SizedBox.shrink()
              : _buildRepeatHeader(
                  config: config,
                  lbl: lbl,
                  fonts: fonts,
                  accent: accent,
                  textDir: textDir,
                  isAnswerKey: true,
                ),
          footer: (ctx) => _buildFooter(
            ctx: ctx,
            config: config,
            fonts: fonts,
            numStyle: numStyle,
          ),
          build: (ctx) => _buildSheetBody(
            config: config,
            snapshot: snapshot,
            lbl: lbl,
            fonts: fonts,
            accent: accent,
            accentLight: accentLight,
            accentBorder: accentBorder,
            textDir: textDir,
            numStyle: numStyle,
            isArabicNums: isArabicNums,
            isLandscape: isLandscape,
            showAnswers: true,
            isAnswerKeyPage: true,
            logoImage: logoImage,
          ),
        ),
      );
    }

    return doc.save();
  }

  static PdfColor _mixWithWhite(PdfColor c, double whiteRatio) {
    final t = whiteRatio.clamp(0.0, 1.0);
    return PdfColor(
      c.red * (1 - t) + t,
      c.green * (1 - t) + t,
      c.blue * (1 - t) + t,
    );
  }

  static String _num(String raw, ExamNumeralStyle style) =>
      formatExamNumerals(raw, style);

  static String _formatAnswerClean(
    ExamQuestion q,
    ExamNumeralStyle numStyle,
  ) {
    if (q.decimalPlaces > 0) {
      final raw = q.answer.abs().toString().padLeft(q.decimalPlaces + 1, '0');
      final split = raw.length - q.decimalPlaces;
      final sign = q.answer.isNegative ? '−' : '';
      return _num(
        '$sign${raw.substring(0, split)}.${raw.substring(split)}',
        numStyle,
      );
    }
    return _num(SorobanBoard.formatBigInt(q.answer), numStyle);
  }

  /// Splits [questions] into evenly balanced strips with ZERO awkward trailing
  /// 1-column ghost rows (e.g. `10 → [10]`, `14 → [7, 7]`, `20 → [10, 10]`,
  /// `15 → [8, 7]`).
  static List<List<ExamQuestion>> _balancedStrips(
    List<ExamQuestion> questions,
    int maxCols,
  ) {
    final n = questions.length;
    if (n == 0) return const [];
    final stripCount = (n / maxCols).ceil();
    final base = n ~/ stripCount;
    final extra = n % stripCount;
    final result = <List<ExamQuestion>>[];
    var cursor = 0;
    for (var i = 0; i < stripCount; i++) {
      final size = base + (i < extra ? 1 : 0);
      result.add(questions.sublist(cursor, cursor + size));
      cursor += size;
    }
    return result;
  }

  static final RegExp _arabicRegExp =
      RegExp(r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF]');

  static bool _hasArabic(String s) => _arabicRegExp.hasMatch(s);

  static pw.TextDirection _dirFor(String s, pw.TextDirection fallback) =>
      _hasArabic(s) ? pw.TextDirection.rtl : fallback;

  static int _maxVerticalCols(
    List<ExamQuestion> questions,
    bool isLandscape,
  ) {
    var maxDigits = 1;
    for (final q in questions) {
      for (final t in q.terms) {
        final len = SorobanBoard.formatBigInt(t.value).length;
        if (len > maxDigits) maxDigits = len;
      }
    }
    if (maxDigits <= 2) return isLandscape ? 14 : 10;
    if (maxDigits == 3) return isLandscape ? 11 : 8;
    if (maxDigits <= 5) return isLandscape ? 9 : 6;
    if (maxDigits <= 7) return isLandscape ? 6 : 4;
    return isLandscape ? 5 : 3;
  }

  static List<pw.Widget> _buildSheetBody({
    required ExamDocumentConfig config,
    required GeneratedExamSnapshot snapshot,
    required ExamPdfLabels lbl,
    required ExamPdfFonts fonts,
    required PdfColor accent,
    required PdfColor accentLight,
    required PdfColor accentBorder,
    required pw.TextDirection textDir,
    required ExamNumeralStyle numStyle,
    required bool isArabicNums,
    required bool isLandscape,
    required bool showAnswers,
    required bool isAnswerKeyPage,
    required pw.MemoryImage? logoImage,
  }) {
    final widgets = <pw.Widget>[
      _buildHeader(
        config: config,
        snapshot: snapshot,
        lbl: lbl,
        fonts: fonts,
        accent: accent,
        accentLight: accentLight,
        accentBorder: accentBorder,
        textDir: textDir,
        numStyle: numStyle,
        logoImage: logoImage,
        isAnswerKey: isAnswerKeyPage,
      ),
      pw.SizedBox(height: isAnswerKeyPage ? 6 : 10),
    ];

    for (var sIdx = 0; sIdx < snapshot.sectionSnapshots.length; sIdx++) {
      final sec = snapshot.sectionSnapshots[sIdx];
      if (sIdx > 0 && sec.columnPlacement == SectionColumnPlacement.newPage) {
        widgets.add(pw.NewPage());
      } else if (sIdx > 0) {
        widgets.add(pw.SizedBox(height: isAnswerKeyPage ? 4.5 : 7));
      }

      final isVert = sec.displayStyle == QuestionDisplayStyle.vertical ||
          (sec.displayStyle == QuestionDisplayStyle.inherit &&
              sec.questions.any((q) => q.isVertical));
      final heading = _buildSectionHeading(
        sec: sec,
        fonts: fonts,
        accent: accent,
        textDir: textDir,
        compact: isAnswerKeyPage,
      );

      if (isVert && sec.questions.every((q) => q.terms.every((t) => t.operatorSymbol == null))) {
        final maxCols = _maxVerticalCols(sec.questions, isLandscape);
        final strips = _balancedStrips(sec.questions, maxCols);
        if (strips.isNotEmpty) {
          widgets.add(
            pw.Inseparable(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  heading,
                  pw.SizedBox(height: isAnswerKeyPage ? 2 : 3),
                  _buildMentalStripTable(
                    stripQuestions: strips.first,
                    config: config,
                    fonts: fonts,
                    accent: accent,
                    accentLight: accentLight,
                    numStyle: numStyle,
                    isArabicNums: isArabicNums,
                    showAnswers: showAnswers,
                    compact: isAnswerKeyPage,
                  ),
                ],
              ),
            ),
          );
          for (var i = 1; i < strips.length; i++) {
            widgets.add(pw.SizedBox(height: isAnswerKeyPage ? 4 : 6));
            widgets.add(
              _buildMentalStripTable(
                stripQuestions: strips[i],
                config: config,
                fonts: fonts,
                accent: accent,
                accentLight: accentLight,
                numStyle: numStyle,
                isArabicNums: isArabicNums,
                showAnswers: showAnswers,
                compact: isAnswerKeyPage,
              ),
            );
          }
        }
      } else {
        // Horizontal / Multiplication / Division -> Classic Side-by-Side Tables
        const blockCap = 24;
        final blocks = <List<ExamQuestion>>[];
        for (var i = 0; i < sec.questions.length; i += blockCap) {
          final end = (i + blockCap) < sec.questions.length
              ? (i + blockCap)
              : sec.questions.length;
          blocks.add(sec.questions.sublist(i, end));
        }

        if (blocks.isNotEmpty) {
          widgets.add(
            pw.Inseparable(
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.stretch,
                mainAxisSize: pw.MainAxisSize.min,
                children: [
                  heading,
                  pw.SizedBox(height: isAnswerKeyPage ? 2 : 3),
                  _buildSideBySideHorizontalBlock(
                    questions: blocks.first,
                    config: config,
                    fonts: fonts,
                    accent: accent,
                    numStyle: numStyle,
                    isArabicNums: isArabicNums,
                    showAnswers: showAnswers,
                    isAnswerKeyPage: isAnswerKeyPage,
                  ),
                ],
              ),
            ),
          );
          for (var i = 1; i < blocks.length; i++) {
            widgets.add(pw.SizedBox(height: isAnswerKeyPage ? 4 : 6));
            widgets.add(
              _buildSideBySideHorizontalBlock(
                questions: blocks[i],
                config: config,
                fonts: fonts,
                accent: accent,
                numStyle: numStyle,
                isArabicNums: isArabicNums,
                showAnswers: showAnswers,
                isAnswerKeyPage: isAnswerKeyPage,
              ),
            );
          }
        }
      }
    }

    return widgets;
  }

  /// Classic clean section heading directly above each table (no heavy banner box).
  static pw.Widget _buildSectionHeading({
    required GeneratedExamSection sec,
    required ExamPdfFonts fonts,
    required PdfColor accent,
    required pw.TextDirection textDir,
    bool compact = false,
  }) {
    final title = sec.sectionTitle.trim();
    final inst = sec.sectionInstructions.trim();
    if (title.isEmpty && inst.isEmpty) {
      return pw.SizedBox.shrink();
    }
    final titleDir = _dirFor(title, textDir);
    final instDir = _dirFor(inst, textDir);
    final isTitleRtl = titleDir == pw.TextDirection.rtl;
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.end,
      children: [
        pw.Expanded(
          child: pw.Align(
            alignment: isTitleRtl
                ? pw.Alignment.centerRight
                : pw.Alignment.centerLeft,
            child: pw.Text(
              title.isNotEmpty ? '$title :' : '',
              textDirection: titleDir,
              textAlign: isTitleRtl ? pw.TextAlign.right : pw.TextAlign.left,
              style: pw.TextStyle(
                font: fonts.bold,
                fontSize: compact ? 10.2 : 11.2,
                color: accent,
              ),
            ),
          ),
        ),
        if (inst.isNotEmpty)
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 6),
            child: pw.Text(
              inst,
              textDirection: instDir,
              style: pw.TextStyle(
                font: fonts.regular,
                fontSize: compact ? 8.0 : 8.5,
                color: PdfColors.grey700,
              ),
            ),
          ),
      ],
    );
  }

  /// Continuous solid-bordered vertical Soroban / Mental Arithmetic strip table
  /// matching the exact classic exam grid (`1 | 2 | ... | 10`, stacked operands,
  /// bottom rectangular answer cells).
  static pw.Widget _buildMentalStripTable({
    required List<ExamQuestion> stripQuestions,
    required ExamDocumentConfig config,
    required ExamPdfFonts fonts,
    required PdfColor accent,
    required PdfColor accentLight,
    required ExamNumeralStyle numStyle,
    required bool isArabicNums,
    required bool showAnswers,
    bool compact = false,
  }) {
    final ordered = isArabicNums
        ? stripQuestions.reversed.toList()
        : stripQuestions;
    final numFont = isArabicNums ? fonts.bold : fonts.monoBold;
    var maxDigits = 1;
    var maxRows = 1;
    for (final q in ordered) {
      if (q.terms.length > maxRows) maxRows = q.terms.length;
      for (final t in q.terms) {
        final len = SorobanBoard.formatBigInt(t.value).length;
        if (len > maxDigits) maxDigits = len;
      }
    }
    final digitFontSize = (maxDigits >= 8
            ? 8.4
            : maxDigits >= 6
                ? 8.8
                : (ordered.length >= 10
                    ? (maxDigits >= 3 ? 8.8 : 9.8)
                    : (maxDigits >= 4 ? 9.2 : 10.2))) -
        (compact ? 0.4 : 0.0);
    final digitsWidth =
        maxDigits * (digitFontSize * (isArabicNums ? 0.54 : 0.61));
    final minusSlotWidth = digitFontSize * 0.65 + 1.0;

    return pw.Directionality(
      textDirection: pw.TextDirection.ltr,
      child: pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey900, width: 0.8),
        defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
        columnWidths: {
          for (var i = 0; i < ordered.length; i++)
            i: const pw.FlexColumnWidth(1),
        },
        children: [
          // Row 1: Column Question Numbers
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: _zebraTint),
            children: [
              for (final q in ordered)
                pw.Container(
                  padding:
                      pw.EdgeInsets.symmetric(vertical: compact ? 2.2 : 3.5),
                  alignment: pw.Alignment.center,
                  child: pw.Text(
                    _formatStripNumber(q, config.layout.numberingMode, numStyle),
                    style: pw.TextStyle(
                      font: numFont,
                      fontSize: compact ? 8.5 : 9.2,
                      color: PdfColors.black,
                    ),
                  ),
                ),
            ],
          ),
          // Row 2: Stacked Operands — dead-center digits with tight 0.8pt minus sign!
          pw.TableRow(
            verticalAlignment: pw.TableCellVerticalAlignment.top,
            children: [
              for (final q in ordered)
                pw.Container(
                  padding: pw.EdgeInsets.symmetric(
                    horizontal: 2.0,
                    vertical: compact ? 1.8 : 3,
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    mainAxisSize: pw.MainAxisSize.min,
                    children: [
                      for (var r = 0; r < maxRows; r++)
                        pw.Container(
                          height: digitFontSize + (compact ? 1.6 : 2.4),
                          alignment: pw.Alignment.center,
                          child: r >= q.terms.length
                              ? pw.SizedBox.shrink()
                              : pw.Row(
                                  mainAxisSize: pw.MainAxisSize.min,
                                  children: [
                                    pw.Container(
                                      width: minusSlotWidth + digitsWidth,
                                      alignment: pw.Alignment.centerRight,
                                      child: pw.Row(
                                        mainAxisSize: pw.MainAxisSize.min,
                                        children: [
                                          if (q.terms[r].isSubtract) ...[
                                            pw.Text(
                                              '−',
                                              style: pw.TextStyle(
                                                font: numFont,
                                                fontSize: digitFontSize,
                                                color: PdfColors.black,
                                              ),
                                            ),
                                            pw.SizedBox(width: 0.8),
                                          ],
                                          pw.Text(
                                            _num(
                                              SorobanBoard.formatBigInt(
                                                q.terms[r].value,
                                              ),
                                              numStyle,
                                            ),
                                            style: pw.TextStyle(
                                              font: numFont,
                                              fontSize: digitFontSize,
                                              color: PdfColors.black,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    pw.SizedBox(width: minusSlotWidth),
                                  ],
                                ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
          // Row 3: Answer cells (empty white boxes for students, filled on Answer Key)
          pw.TableRow(
            children: [
              for (final q in ordered)
                pw.Container(
                  height: compact ? 16 : 21,
                  alignment: pw.Alignment.center,
                  decoration: showAnswers
                      ? const pw.BoxDecoration(color: _answerCellTint)
                      : null,
                  child: showAnswers
                      ? pw.Text(
                          _formatAnswerClean(q, numStyle),
                          style: pw.TextStyle(
                            font: numFont,
                            fontSize: digitFontSize,
                            color: accent,
                          ),
                        )
                      : pw.SizedBox.shrink(),
                ),
            ],
          ),
        ],
      ),
    );
  }

  /// Classic side-by-side numbered zebra-striped tables for Multiplication,
  /// Division, and 2-operand horizontal arithmetic.
  static pw.Widget _buildSideBySideHorizontalBlock({
    required List<ExamQuestion> questions,
    required ExamDocumentConfig config,
    required ExamPdfFonts fonts,
    required PdfColor accent,
    required ExamNumeralStyle numStyle,
    required bool isArabicNums,
    required bool showAnswers,
    required bool isAnswerKeyPage,
  }) {
    if (questions.length <= 3) {
      return _buildSingleHorizontalTable(
        rows: questions,
        config: config,
        fonts: fonts,
        accent: accent,
        numStyle: numStyle,
        isArabicNums: isArabicNums,
        showAnswers: showAnswers,
        isAnswerKeyPage: isAnswerKeyPage,
      );
    }

    final splitAt = (questions.length + 1) ~/ 2;
    final firstHalf = questions.sublist(0, splitAt);
    final secondHalf = questions.sublist(splitAt);

    final firstTable = _buildSingleHorizontalTable(
      rows: firstHalf,
      config: config,
      fonts: fonts,
      accent: accent,
      numStyle: numStyle,
      isArabicNums: isArabicNums,
      showAnswers: showAnswers,
      isAnswerKeyPage: isAnswerKeyPage,
    );
    final secondTable = _buildSingleHorizontalTable(
      rows: secondHalf,
      config: config,
      fonts: fonts,
      accent: accent,
      numStyle: numStyle,
      isArabicNums: isArabicNums,
      showAnswers: showAnswers,
      isAnswerKeyPage: isAnswerKeyPage,
    );

    return pw.Directionality(
      textDirection: pw.TextDirection.ltr,
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: isArabicNums
            ? [
                pw.Expanded(child: secondTable),
                pw.SizedBox(width: 14),
                pw.Expanded(child: firstTable),
              ]
            : [
                pw.Expanded(child: firstTable),
                pw.SizedBox(width: 14),
                pw.Expanded(child: secondTable),
              ],
      ),
    );
  }

  static pw.Widget _buildSingleHorizontalTable({
    required List<ExamQuestion> rows,
    required ExamDocumentConfig config,
    required ExamPdfFonts fonts,
    required PdfColor accent,
    required ExamNumeralStyle numStyle,
    required bool isArabicNums,
    required bool showAnswers,
    required bool isAnswerKeyPage,
  }) {
    final numFont = isArabicNums ? fonts.bold : fonts.monoBold;
    final eqSize = (showAnswers && isAnswerKeyPage) ? 9.6 : 10.2;

    return pw.Directionality(
      textDirection: pw.TextDirection.ltr,
      child: pw.Table(
        border: pw.TableBorder.all(color: PdfColors.grey900, width: 0.8),
        defaultVerticalAlignment: pw.TableCellVerticalAlignment.middle,
        columnWidths: isArabicNums
            ? const {
                0: pw.FlexColumnWidth(1),
                1: pw.FixedColumnWidth(26),
              }
            : const {
                0: pw.FixedColumnWidth(26),
                1: pw.FlexColumnWidth(1),
              },
        children: [
          for (var i = 0; i < rows.length; i++)
            _buildHorizontalTableRow(
              q: rows[i],
              isEven: i.isOdd,
              config: config,
              fonts: fonts,
              numFont: numFont,
              eqSize: eqSize,
              accent: accent,
              numStyle: numStyle,
              isArabicNums: isArabicNums,
              showAnswers: showAnswers,
              isAnswerKeyPage: isAnswerKeyPage,
            ),
        ],
      ),
    );
  }

  static pw.TableRow _buildHorizontalTableRow({
    required ExamQuestion q,
    required bool isEven,
    required ExamDocumentConfig config,
    required ExamPdfFonts fonts,
    required pw.Font numFont,
    required double eqSize,
    required PdfColor accent,
    required ExamNumeralStyle numStyle,
    required bool isArabicNums,
    required bool showAnswers,
    required bool isAnswerKeyPage,
  }) {
    final numCell = pw.Container(
      padding: pw.EdgeInsets.symmetric(
        vertical: (showAnswers && isAnswerKeyPage) ? 3.0 : 3.5,
      ),
      alignment: pw.Alignment.center,
      child: pw.Text(
        _formatStripNumber(q, config.layout.numberingMode, numStyle),
        style: pw.TextStyle(
          font: numFont,
          fontSize: (showAnswers && isAnswerKeyPage) ? 9.2 : 9.8,
          color: PdfColors.black,
        ),
      ),
    );

    final eqWidget = _buildEquationWidget(
      q: q,
      font: numFont,
      size: eqSize,
      numStyle: numStyle,
      isArabicNums: isArabicNums,
    );
    final answerText = _formatAnswerClean(q, numStyle);

    final pw.Widget bodyCell;
    if (showAnswers) {
      // Crisp inline answer directly NEXT TO `=` on the exact same line.
      final answerPill = pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 1),
        decoration: pw.BoxDecoration(
          color: _answerCellTint,
          borderRadius: pw.BorderRadius.circular(2.5),
        ),
        child: pw.Text(
          answerText,
          style: pw.TextStyle(
            font: numFont,
            fontSize: eqSize,
            color: accent,
          ),
        ),
      );
      bodyCell = pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3.0),
        alignment: isArabicNums
            ? pw.Alignment.centerRight
            : pw.Alignment.centerLeft,
        child: pw.Directionality(
          textDirection: pw.TextDirection.ltr,
          child: pw.Row(
            mainAxisSize: pw.MainAxisSize.min,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: isArabicNums
                ? [answerPill, pw.SizedBox(width: 5), eqWidget]
                : [eqWidget, pw.SizedBox(width: 5), answerPill],
          ),
        ),
      );
    } else {
      // Clean writable equation row (`78 × 2 =` with open space to write answer!)
      bodyCell = pw.Container(
        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
        alignment: isArabicNums
            ? pw.Alignment.centerRight
            : pw.Alignment.centerLeft,
        child: eqWidget,
      );
    }

    return pw.TableRow(
      decoration: pw.BoxDecoration(color: isEven ? _zebraTint : PdfColors.white),
      children: isArabicNums ? [bodyCell, numCell] : [numCell, bodyCell],
    );
  }

  static pw.Widget _buildEquationWidget({
    required ExamQuestion q,
    required pw.Font font,
    required double size,
    required ExamNumeralStyle numStyle,
    required bool isArabicNums,
  }) {
    final ts = pw.TextStyle(font: font, fontSize: size, color: PdfColors.black);
    if (q.terms.length == 2) {
      final a = _num(SorobanBoard.formatBigInt(q.terms[0].value), numStyle);
      final b = _num(SorobanBoard.formatBigInt(q.terms[1].value), numStyle);
      final op = q.terms[1].operatorSymbol ??
          (q.terms[1].isSubtract ? '−' : '+');
      return pw.Directionality(
        textDirection:
            isArabicNums ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        child: pw.Row(
          mainAxisSize: pw.MainAxisSize.min,
          children: [
            pw.Text(a, style: ts),
            pw.Text(' $op ', style: ts),
            pw.Text(b, style: ts),
            pw.Text(' =', style: ts),
          ],
        ),
      );
    }
    return pw.Text(
      '${_num(q.displayExpression, numStyle)} =',
      textDirection: isArabicNums ? pw.TextDirection.rtl : pw.TextDirection.ltr,
      style: ts,
    );
  }

  static String _formatStripNumber(
    ExamQuestion q,
    ExamNumberingMode mode,
    ExamNumeralStyle numStyle,
  ) {
    final n = mode == ExamNumberingMode.perSection
        ? q.sectionNumber
        : q.globalNumber;
    return _num('$n', numStyle);
  }

  static pw.Widget _buildRepeatHeader({
    required ExamDocumentConfig config,
    required ExamPdfLabels lbl,
    required ExamPdfFonts fonts,
    required PdfColor accent,
    required pw.TextDirection textDir,
    required bool isAnswerKey,
  }) {
    final title = config.metadata.title.trim().isEmpty
        ? lbl.defaultExamTitle
        : config.metadata.title.trim();
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: 7),
      padding: const pw.EdgeInsets.only(bottom: 3),
      decoration: pw.BoxDecoration(
        border: pw.Border(bottom: pw.BorderSide(color: accent, width: 0.7)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          isAnswerKey
              ? pw.Row(
                  mainAxisSize: pw.MainAxisSize.min,
                  crossAxisAlignment: pw.CrossAxisAlignment.center,
                  children: [
                    pw.Text(
                      title,
                      textDirection: _dirFor(title, textDir),
                      style: pw.TextStyle(
                        font: fonts.bold,
                        fontSize: 9.0,
                        color: accent,
                      ),
                    ),
                    pw.Text(
                      ' — ',
                      style: pw.TextStyle(
                        font: fonts.bold,
                        fontSize: 9.0,
                        color: PdfColors.grey600,
                      ),
                    ),
                    pw.Text(
                      lbl.answerKeyTitle,
                      textDirection: _dirFor(lbl.answerKeyTitle, textDir),
                      style: pw.TextStyle(
                        font: fonts.bold,
                        fontSize: 8.6,
                        color: PdfColors.grey700,
                      ),
                    ),
                  ],
                )
              : pw.Text(
                  title,
                  textDirection: _dirFor(title, textDir),
                  style: pw.TextStyle(
                    font: fonts.bold,
                    fontSize: 9.0,
                    color: accent,
                  ),
                ),
          pw.Text(
            'Abacus Mind',
            textDirection: pw.TextDirection.ltr,
            style: pw.TextStyle(
              font: fonts.bold,
              fontSize: 8.5,
              color: PdfColors.grey600,
            ),
          ),
        ],
      ),
    );
  }

  /// Centered bare page number ONLY (`1`, `2` or `١`, `٢`).
  static pw.Widget _buildFooter({
    required pw.Context ctx,
    required ExamDocumentConfig config,
    required ExamPdfFonts fonts,
    required ExamNumeralStyle numStyle,
  }) {
    if (!config.layout.showPageNumbers) {
      return pw.SizedBox.shrink();
    }
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 6),
      child: pw.Center(
        child: pw.Text(
          _num('${ctx.pageNumber}', numStyle),
          style: pw.TextStyle(
            font: numStyle == ExamNumeralStyle.arabicIndic
                ? fonts.bold
                : fonts.monoBold,
            fontSize: 9.5,
            color: PdfColors.grey700,
          ),
        ),
      ),
    );
  }

  static pw.Widget _buildHeader({
    required ExamDocumentConfig config,
    required GeneratedExamSnapshot snapshot,
    required ExamPdfLabels lbl,
    required ExamPdfFonts fonts,
    required PdfColor accent,
    required PdfColor accentLight,
    required PdfColor accentBorder,
    required pw.TextDirection textDir,
    required ExamNumeralStyle numStyle,
    required pw.MemoryImage? logoImage,
    required bool isAnswerKey,
  }) {
    final meta = config.metadata;
    final style = config.style;
    final rawTitle =
        meta.title.trim().isEmpty ? lbl.defaultExamTitle : meta.title.trim();
    final showLogo =
        logoImage != null && style.logoPlacement != ExamLogoPlacement.none;

    final brandBlock = showLogo
        ? pw.Column(
            mainAxisSize: pw.MainAxisSize.min,
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Container(
                width: isAnswerKey ? 30 : 38,
                height: isAnswerKey ? 30 : 38,
                child: pw.Image(logoImage, fit: pw.BoxFit.contain),
              ),
              pw.SizedBox(height: 1.5),
              pw.Text(
                'Abacus Mind',
                textDirection: pw.TextDirection.ltr,
                style: pw.TextStyle(
                  font: fonts.bold,
                  fontSize: isAnswerKey ? 6.0 : 6.5,
                  color: PdfColors.grey700,
                ),
              ),
            ],
          )
        : null;

    final titleDir = _dirFor(rawTitle, textDir);
    final titleBlock = pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Text(
          rawTitle,
          textDirection: titleDir,
          textAlign: pw.TextAlign.center,
          style: pw.TextStyle(
            font: fonts.bold,
            fontSize: isAnswerKey ? 12.8 : 14.5,
            color: accent,
          ),
        ),
        if (isAnswerKey) ...[
          pw.SizedBox(height: 1.5),
          pw.Text(
            lbl.answerKeyTitle,
            textDirection: _dirFor(lbl.answerKeyTitle, textDir),
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              font: fonts.bold,
              fontSize: 9.2,
              color: PdfColors.grey700,
            ),
          ),
        ],
        if (!showLogo)
          pw.Text(
            'Abacus Mind',
            textDirection: pw.TextDirection.ltr,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              font: fonts.regular,
              fontSize: 8.5,
              color: PdfColors.grey600,
            ),
          ),
      ],
    );

    final slotWidth = isAnswerKey ? 36.0 : 44.0;
    pw.Widget topRow;
    if (style.logoPlacement == ExamLogoPlacement.center && brandBlock != null) {
      topRow = pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [brandBlock, pw.SizedBox(height: 3), titleBlock],
      );
    } else if (brandBlock != null) {
      // Symmetric 3-slot LTR row keeps the Exam Title mathematically centered!
      final placeRight = style.logoPlacement == ExamLogoPlacement.topRight;
      topRow = pw.Directionality(
        textDirection: pw.TextDirection.ltr,
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.SizedBox(
              width: slotWidth,
              child: placeRight ? pw.SizedBox.shrink() : brandBlock,
            ),
            pw.Expanded(
              child: pw.Center(child: titleBlock),
            ),
            pw.SizedBox(
              width: slotWidth,
              child: placeRight ? brandBlock : pw.SizedBox.shrink(),
            ),
          ],
        ),
      );
    } else {
      topRow = pw.Center(child: titleBlock);
    }

    final metaCells = <pw.Widget>[];
    if (!isAnswerKey) {
      if (meta.showStudentNameField) {
        final v = meta.studentName.trim();
        metaCells.add(
          v.isEmpty
              ? _metaBlankItem('${lbl.studentName}: ', 110, fonts, textDir)
              : _metaItem('${lbl.studentName}: ', v, fonts, textDir),
        );
      }
      if (meta.showTrainerName && meta.trainerName.trim().isNotEmpty) {
        metaCells.add(
          _metaItem(
            '${lbl.trainerName}: ',
            meta.trainerName.trim(),
            fonts,
            textDir,
          ),
        );
      }
      if (meta.showDate) {
        final d = (meta.dateIso ?? '').trim();
        metaCells.add(
          d.isEmpty
              ? _metaBlankItem('${lbl.date}: ', 66, fonts, textDir)
              : _metaItem('${lbl.date}: ', _num(d, numStyle), fonts, textDir),
        );
      }
      if (meta.showClassGroup) {
        final g = meta.classGroup.trim();
        metaCells.add(
          g.isEmpty
              ? _metaBlankItem('${lbl.classGroup}: ', 66, fonts, textDir)
              : _metaItem('${lbl.classGroup}: ', g, fonts, textDir),
        );
      }
      if (meta.showGradeLevel) {
        final gr = meta.gradeLevel.trim();
        metaCells.add(
          gr.isEmpty
              ? _metaBlankItem('${lbl.grade}: ', 66, fonts, textDir)
              : _metaItem('${lbl.grade}: ', gr, fonts, textDir),
        );
      }
      if (meta.showDuration) {
        final hasDur = meta.durationMinutes != null && meta.durationMinutes! > 0;
        metaCells.add(
          pw.Directionality(
            textDirection: textDir,
            child: pw.Row(
              mainAxisSize: pw.MainAxisSize.min,
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text(
                  '${lbl.duration}: ',
                  style: pw.TextStyle(
                    font: fonts.bold,
                    fontSize: 8.8,
                    color: PdfColors.grey800,
                  ),
                ),
                pw.Container(
                  width: 48,
                  height: 15,
                  alignment: pw.Alignment.center,
                  decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    border: pw.Border.all(color: PdfColors.grey800, width: 0.7),
                    borderRadius: pw.BorderRadius.circular(2.5),
                  ),
                  child: hasDur
                      ? pw.Text(
                          '${_num('${meta.durationMinutes}', numStyle)} ${lbl.minutesShort}',
                          textDirection: textDir,
                          style: pw.TextStyle(
                            font: fonts.bold,
                            fontSize: 7.8,
                            color: PdfColors.black,
                          ),
                        )
                      : pw.SizedBox.shrink(),
                ),
              ],
            ),
          ),
        );
      }
    }
    metaCells.add(
      _metaItem(
        '${lbl.questionsLabel}: ',
        _num('${snapshot.totalQuestions}', numStyle),
        fonts,
        textDir,
      ),
    );

    final boxDecoration = switch (style.borderStyle) {
      ExamBorderStyle.none => pw.BoxDecoration(
          border: pw.Border(bottom: pw.BorderSide(color: accent, width: 1.1)),
        ),
      ExamBorderStyle.hairline => pw.BoxDecoration(
          color: style.headerStyle == ExamHeaderStyle.centeredBanner
              ? accentLight
              : null,
          border: pw.Border.all(color: PdfColors.grey800, width: 0.8),
          borderRadius: pw.BorderRadius.circular(3),
        ),
      ExamBorderStyle.cardBox => pw.BoxDecoration(
          color: accentLight,
          border: pw.Border.all(color: accentBorder, width: 0.9),
          borderRadius: pw.BorderRadius.circular(8),
        ),
      ExamBorderStyle.doubleFrame => pw.BoxDecoration(
          border: pw.Border.all(color: accent, width: 1.4),
        ),
    };

    return pw.Container(
      padding: pw.EdgeInsets.all(
        style.borderStyle == ExamBorderStyle.none
            ? (isAnswerKey ? 3 : 4)
            : (isAnswerKey ? 5 : 8),
      ),
      decoration: boxDecoration,
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.stretch,
        children: [
          topRow,
          pw.SizedBox(height: isAnswerKey ? 3 : 5),
          pw.Divider(color: accentBorder, height: 1, thickness: 0.5),
          pw.SizedBox(height: isAnswerKey ? 3 : 5),
          pw.Row(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Expanded(
                child: pw.Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  children: metaCells,
                ),
              ),
              if (style.showScoreBox && !isAnswerKey) ...[
                pw.SizedBox(width: 8),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: pw.BoxDecoration(
                    border: pw.Border.all(color: PdfColors.grey900, width: 0.8),
                    borderRadius: pw.BorderRadius.circular(3),
                  ),
                  child: pw.Column(
                    children: [
                      pw.Text(
                        lbl.score,
                        textDirection: textDir,
                        style: pw.TextStyle(
                          font: fonts.bold,
                          fontSize: 8.0,
                          color: accent,
                        ),
                      ),
                      pw.SizedBox(height: 1),
                      pw.Directionality(
                        textDirection: pw.TextDirection.ltr,
                        child: pw.Row(
                          mainAxisSize: pw.MainAxisSize.min,
                          crossAxisAlignment: pw.CrossAxisAlignment.center,
                          children: numStyle == ExamNumeralStyle.arabicIndic
                              ? [
                                  pw.Text(
                                    '${_num('${snapshot.totalQuestions}', numStyle)} / ',
                                    style: pw.TextStyle(
                                      font: fonts.bold,
                                      fontSize: 8.5,
                                      color: PdfColors.grey800,
                                    ),
                                  ),
                                  pw.SizedBox(width: 22),
                                ]
                              : [
                                  pw.SizedBox(width: 22),
                                  pw.Text(
                                    ' / ${_num('${snapshot.totalQuestions}', numStyle)}',
                                    style: pw.TextStyle(
                                      font: fonts.monoBold,
                                      fontSize: 8.5,
                                      color: PdfColors.grey800,
                                    ),
                                  ),
                                ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          if (!isAnswerKey && meta.instructions.trim().isNotEmpty) ...[
            pw.SizedBox(height: 4),
            pw.Text(
              '${lbl.instructions}: ${meta.instructions.trim()}',
              textDirection: _dirFor(meta.instructions, textDir),
              style: pw.TextStyle(
                font: fonts.regular,
                fontSize: 8.2,
                color: PdfColors.grey700,
              ),
            ),
          ],
        ],
      ),
    );
  }

  static pw.Widget _metaBlankItem(
    String label,
    double blankWidth,
    ExamPdfFonts fonts,
    pw.TextDirection textDir,
  ) {
    return pw.Directionality(
      textDirection: textDir,
      child: pw.Row(
        mainAxisSize: pw.MainAxisSize.min,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              font: fonts.bold,
              fontSize: 8.8,
              color: PdfColors.grey800,
            ),
          ),
          pw.SizedBox(width: blankWidth),
        ],
      ),
    );
  }

  static pw.Widget _metaItem(
    String label,
    String value,
    ExamPdfFonts fonts,
    pw.TextDirection textDir,
  ) {
    final valDir = _dirFor(value, textDir);
    return pw.Directionality(
      textDirection: textDir,
      child: pw.Row(
        mainAxisSize: pw.MainAxisSize.min,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Text(
            label,
            textDirection: textDir,
            style: pw.TextStyle(
              font: fonts.bold,
              fontSize: 8.8,
              color: PdfColors.grey800,
            ),
          ),
          pw.Text(
            value,
            textDirection: valDir,
            style: pw.TextStyle(
              font: fonts.regular,
              fontSize: 8.8,
              color: PdfColors.black,
            ),
          ),
        ],
      ),
    );
  }
}
