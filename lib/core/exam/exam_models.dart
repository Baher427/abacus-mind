import 'dart:math';

import '../engine/soroban_board.dart';
import '../engine/soroban_problem_generator.dart';
import '../engine/soroban_rule_engine.dart';

const int kExamSchemaVersion = 1;

enum ExamCategory { addition, subtraction, multiplication, division, mixed }

/// Selectable categories shown in the Exam Studio UI.
/// Standalone [ExamCategory.subtraction] stays in the enum solely for safe
/// deserialization of older saved exam JSON files.
const List<ExamCategory> kSelectableExamCategories = [
  ExamCategory.addition,
  ExamCategory.multiplication,
  ExamCategory.division,
  ExamCategory.mixed,
];

enum CarryConstraint { any, noCarry, requireCarry }

enum BorrowConstraint { any, noBorrow, requireBorrow }

enum ExamDivisionMode { exact, terminatingDecimal, withRemainder }

enum QuestionDisplayStyle { inherit, vertical, horizontal }

enum SectionColumnPlacement { autoFlow, newColumn, fullWidth, newPage }

enum ExamPaperSize { a4, letter, a5, legal }

enum ExamPageOrientation { portrait, landscape }

enum ExamLayoutStyle {
  singleColumn,
  twoColumn,
  threeColumn,
  grid,
  mentalStrip,
  mixed,
}

enum ExamNumberAlignment { right, center, left }

enum ExamNumberingMode { continuous, perSection }

enum ExamNumberingStyle { dot, paren, qPrefix, boxed }

enum ExamAnswerBoxStyle { line, box, sorobanGrid, none }

enum ExamTemplatePreset {
  minimal,
  professional,
  childFriendly,
  mentalArithmetic,
  competition,
}

enum ExamHeaderStyle { classicBoxed, splitTwoSide, centeredBanner, compactStrip }

enum ExamBorderStyle { none, hairline, cardBox, doubleFrame }

enum ExamLogoPlacement { none, topLeft, topRight, center }

enum ExamSheetLanguage { arabic, english }

enum ExamNumeralStyle { western, arabicIndic }

/// Converts ASCII digits `0..9` into Arabic-Indic digits `٠..٩` when [style]
/// is [ExamNumeralStyle.arabicIndic]. Decimal dot `.` is preserved for clean
/// font rendering across bundled TTF fonts.
String formatExamNumerals(String input, ExamNumeralStyle style) {
  if (style == ExamNumeralStyle.western) return input;
  const arabicDigits = ['٠', '١', '٢', '٣', '٤', '٥', '٦', '٧', '٨', '٩'];
  final sb = StringBuffer();
  for (final code in input.codeUnits) {
    if (code >= 48 && code <= 57) {
      sb.write(arabicDigits[code - 48]);
    } else {
      sb.writeCharCode(code);
    }
  }
  return sb.toString();
}

enum ExamExportMode {
  questionsOnly,
  questionsWithAnswers,
  separateAnswerKey,
  examPlusAnswerKey,
}

T _enumByName<T extends Enum>(List<T> values, dynamic raw, T fallback) {
  if (raw is! String) return fallback;
  return values.firstWhere((e) => e.name == raw, orElse: () => fallback);
}

/// Optional exam sheet header & branding fields. Every field stays clean/blank
/// by default so the exam creator decides exactly what appears on the sheet.
class ExamMetadata {
  const ExamMetadata({
    this.title = '',
    this.sheetLanguage = ExamSheetLanguage.arabic,
    this.numeralStyle = ExamNumeralStyle.western,
    this.showStudentNameField = true,
    this.studentName = '',
    this.showTrainerName = false,
    this.trainerName = '',
    this.dateIso,
    this.showDate = true,
    this.showClassGroup = true,
    this.classGroup = '',
    this.showGradeLevel = true,
    this.gradeLevel = '',
    this.showDuration = true,
    this.durationMinutes,
    this.instructions = '',
    this.schoolName = '',
    this.useAppLogo = true,
    this.customLogoPath,
  });

  final String title;
  final ExamSheetLanguage sheetLanguage;
  final ExamNumeralStyle numeralStyle;
  final bool showStudentNameField;
  final String studentName;
  final bool showTrainerName;
  final String trainerName;
  final String? dateIso;
  final bool showDate;
  final bool showClassGroup;
  final String classGroup;
  final bool showGradeLevel;
  final String gradeLevel;
  final bool showDuration;
  final int? durationMinutes;
  final String instructions;
  final String schoolName;
  final bool useAppLogo;
  final String? customLogoPath;

  ExamMetadata copyWith({
    String? title,
    ExamSheetLanguage? sheetLanguage,
    ExamNumeralStyle? numeralStyle,
    bool? showStudentNameField,
    String? studentName,
    bool? showTrainerName,
    String? trainerName,
    String? dateIso,
    bool clearDate = false,
    bool? showDate,
    bool? showClassGroup,
    String? classGroup,
    bool? showGradeLevel,
    String? gradeLevel,
    bool? showDuration,
    int? durationMinutes,
    bool clearDuration = false,
    String? instructions,
    String? schoolName,
    bool? useAppLogo,
    String? customLogoPath,
    bool clearCustomLogo = false,
  }) =>
      ExamMetadata(
        title: title ?? this.title,
        sheetLanguage: sheetLanguage ?? this.sheetLanguage,
        numeralStyle: numeralStyle ?? this.numeralStyle,
        showStudentNameField: showStudentNameField ?? this.showStudentNameField,
        studentName: studentName ?? this.studentName,
        showTrainerName: showTrainerName ?? this.showTrainerName,
        trainerName: trainerName ?? this.trainerName,
        dateIso: clearDate ? null : (dateIso ?? this.dateIso),
        showDate: showDate ?? this.showDate,
        showClassGroup: showClassGroup ?? this.showClassGroup,
        classGroup: classGroup ?? this.classGroup,
        showGradeLevel: showGradeLevel ?? this.showGradeLevel,
        gradeLevel: gradeLevel ?? this.gradeLevel,
        showDuration: showDuration ?? this.showDuration,
        durationMinutes:
            clearDuration ? null : (durationMinutes ?? this.durationMinutes),
        instructions: instructions ?? this.instructions,
        schoolName: schoolName ?? this.schoolName,
        useAppLogo: useAppLogo ?? this.useAppLogo,
        customLogoPath:
            clearCustomLogo ? null : (customLogoPath ?? this.customLogoPath),
      );

  Map<String, dynamic> toJson() => {
        'title': title,
        'sheetLanguage': sheetLanguage.name,
        'numeralStyle': numeralStyle.name,
        'showStudentNameField': showStudentNameField,
        'studentName': studentName,
        'showTrainerName': showTrainerName,
        'trainerName': trainerName,
        'dateIso': dateIso,
        'showDate': showDate,
        'showClassGroup': showClassGroup,
        'classGroup': classGroup,
        'showGradeLevel': showGradeLevel,
        'gradeLevel': gradeLevel,
        'showDuration': showDuration,
        'durationMinutes': durationMinutes,
        'instructions': instructions,
        'schoolName': schoolName,
        'useAppLogo': useAppLogo,
        'customLogoPath': customLogoPath,
      };

  factory ExamMetadata.fromJson(Map<String, dynamic> json) => ExamMetadata(
        title: (json['title'] as String?) ?? '',
        sheetLanguage: _enumByName(
          ExamSheetLanguage.values,
          json['sheetLanguage'],
          ExamSheetLanguage.arabic,
        ),
        numeralStyle: _enumByName(
          ExamNumeralStyle.values,
          json['numeralStyle'],
          ExamNumeralStyle.western,
        ),
        showStudentNameField: (json['showStudentNameField'] as bool?) ?? true,
        studentName: (json['studentName'] as String?) ?? '',
        showTrainerName: (json['showTrainerName'] as bool?) ?? false,
        trainerName: (json['trainerName'] as String?) ?? '',
        dateIso: json['dateIso'] as String?,
        showDate: (json['showDate'] as bool?) ?? true,
        showClassGroup: (json['showClassGroup'] as bool?) ?? true,
        classGroup: (json['classGroup'] as String?) ?? '',
        showGradeLevel: (json['showGradeLevel'] as bool?) ?? true,
        gradeLevel: (json['gradeLevel'] as String?) ?? '',
        showDuration: (json['showDuration'] as bool?) ?? true,
        durationMinutes: (json['durationMinutes'] as num?)?.toInt(),
        instructions: (json['instructions'] as String?) ?? '',
        schoolName: (json['schoolName'] as String?) ?? '',
        useAppLogo: (json['useAppLogo'] as bool?) ?? true,
        customLogoPath: json['customLogoPath'] as String?,
      );
}

/// Complete mathematical rules & bounds governing one exam section.
class ExamQuestionConstraint {
  const ExamQuestionConstraint({
    this.presetId = 'add_2d_2d',
    this.minFirst = 10,
    this.maxFirst = 99,
    this.minSecond = 10,
    this.maxSecond = 99,
    this.firstDigits = 2,
    this.secondDigits = 2,
    this.useCustomRange = false,
    this.operandCount = 2,
    this.carryMode = CarryConstraint.any,
    this.borrowMode = BorrowConstraint.any,
    this.divisionMode = ExamDivisionMode.exact,
    this.decimalQuestionCount = 0,
    this.allowNegativeIntermediate = false,
    this.allowNegativeResult = false,
    this.useAbacusRules = false,
    this.abacusRuleConfig = const SorobanRuleConfig(
      digits: 1,
      rowCount: 5,
      questionCount: 10,
      ruleMode: SorobanRuleMode.directOnly,
    ),
    this.mixedCategories = const {
      ExamCategory.addition,
      ExamCategory.multiplication,
      ExamCategory.division,
    },
  });

  final String presetId;
  final int minFirst;
  final int maxFirst;
  final int minSecond;
  final int maxSecond;
  final int firstDigits;
  final int secondDigits;
  final bool useCustomRange;
  final int operandCount;
  final CarryConstraint carryMode;
  final BorrowConstraint borrowMode;
  final ExamDivisionMode divisionMode;
  final int decimalQuestionCount;
  final bool allowNegativeIntermediate;
  final bool allowNegativeResult;
  final bool useAbacusRules;
  final SorobanRuleConfig abacusRuleConfig;
  final Set<ExamCategory> mixedCategories;

  ExamQuestionConstraint copyWith({
    String? presetId,
    int? minFirst,
    int? maxFirst,
    int? minSecond,
    int? maxSecond,
    int? firstDigits,
    int? secondDigits,
    bool? useCustomRange,
    int? operandCount,
    CarryConstraint? carryMode,
    BorrowConstraint? borrowMode,
    ExamDivisionMode? divisionMode,
    int? decimalQuestionCount,
    bool? allowNegativeIntermediate,
    bool? allowNegativeResult,
    bool? useAbacusRules,
    SorobanRuleConfig? abacusRuleConfig,
    Set<ExamCategory>? mixedCategories,
  }) =>
      ExamQuestionConstraint(
        presetId: presetId ?? this.presetId,
        minFirst: minFirst ?? this.minFirst,
        maxFirst: maxFirst ?? this.maxFirst,
        minSecond: minSecond ?? this.minSecond,
        maxSecond: maxSecond ?? this.maxSecond,
        firstDigits: (firstDigits ?? this.firstDigits).clamp(1, 7),
        secondDigits: (secondDigits ?? this.secondDigits).clamp(1, 7),
        useCustomRange: useCustomRange ?? this.useCustomRange,
        operandCount: (operandCount ?? this.operandCount).clamp(2, 15),
        carryMode: carryMode ?? this.carryMode,
        borrowMode: borrowMode ?? this.borrowMode,
        divisionMode: divisionMode ?? this.divisionMode,
        decimalQuestionCount:
            (decimalQuestionCount ?? this.decimalQuestionCount).clamp(0, 100),
        allowNegativeIntermediate:
            allowNegativeIntermediate ?? this.allowNegativeIntermediate,
        allowNegativeResult: allowNegativeResult ?? this.allowNegativeResult,
        useAbacusRules: useAbacusRules ?? this.useAbacusRules,
        abacusRuleConfig: abacusRuleConfig ?? this.abacusRuleConfig,
        mixedCategories: mixedCategories ?? this.mixedCategories,
      );

  Map<String, dynamic> toJson() => {
        'presetId': presetId,
        'minFirst': minFirst,
        'maxFirst': maxFirst,
        'minSecond': minSecond,
        'maxSecond': maxSecond,
        'firstDigits': firstDigits,
        'secondDigits': secondDigits,
        'useCustomRange': useCustomRange,
        'operandCount': operandCount,
        'carryMode': carryMode.name,
        'borrowMode': borrowMode.name,
        'divisionMode': divisionMode.name,
        'decimalQuestionCount': decimalQuestionCount,
        'allowNegativeIntermediate': allowNegativeIntermediate,
        'allowNegativeResult': allowNegativeResult,
        'useAbacusRules': useAbacusRules,
        'abacusRuleConfig': abacusRuleConfig.toJson(),
        'mixedCategories': mixedCategories.map((e) => e.name).toList(),
      };

  factory ExamQuestionConstraint.fromJson(Map<String, dynamic> json) {
    final rawMixed = json['mixedCategories'];
    final mixed = rawMixed is List
        ? rawMixed
            .whereType<String>()
            .map((s) => _enumByName(ExamCategory.values, s, ExamCategory.addition))
            .where((c) => c != ExamCategory.mixed)
            .toSet()
        : const {
            ExamCategory.addition,
            ExamCategory.multiplication,
            ExamCategory.division,
          };
    final rawRule = json['abacusRuleConfig'];
    final parsedDivisionMode =
        json['divisionMode'] == ExamDivisionMode.withRemainder.name
            ? ExamDivisionMode.terminatingDecimal
            : _enumByName(
                ExamDivisionMode.values,
                json['divisionMode'],
                ExamDivisionMode.exact,
              );
    final rawDecimalCount = json['decimalQuestionCount'];
    final parsedDecimalCount = rawDecimalCount != null
        ? (rawDecimalCount as num).toInt().clamp(0, 100)
        : (parsedDivisionMode == ExamDivisionMode.terminatingDecimal ? 100 : 0);
    return ExamQuestionConstraint(
      presetId: (json['presetId'] as String?) ?? 'add_2d_2d',
      minFirst: (json['minFirst'] as num?)?.toInt() ?? 10,
      maxFirst: (json['maxFirst'] as num?)?.toInt() ?? 99,
      minSecond: (json['minSecond'] as num?)?.toInt() ?? 10,
      maxSecond: (json['maxSecond'] as num?)?.toInt() ?? 99,
      firstDigits: ((json['firstDigits'] as num?)?.toInt() ?? 2).clamp(1, 7),
      secondDigits: ((json['secondDigits'] as num?)?.toInt() ?? 2).clamp(1, 7),
      useCustomRange: (json['useCustomRange'] as bool?) ?? false,
      operandCount: ((json['operandCount'] as num?)?.toInt() ?? 2).clamp(2, 15),
      carryMode: _enumByName(
        CarryConstraint.values,
        json['carryMode'],
        CarryConstraint.any,
      ),
      borrowMode: _enumByName(
        BorrowConstraint.values,
        json['borrowMode'],
        BorrowConstraint.any,
      ),
      divisionMode: parsedDivisionMode,
      decimalQuestionCount: parsedDecimalCount,
      allowNegativeIntermediate:
          (json['allowNegativeIntermediate'] as bool?) ?? false,
      allowNegativeResult: (json['allowNegativeResult'] as bool?) ?? false,
      useAbacusRules: (json['useAbacusRules'] as bool?) ?? false,
      abacusRuleConfig: rawRule is Map<String, dynamic>
          ? SorobanRuleConfig.fromJson(rawRule)
          : const SorobanRuleConfig(
              digits: 1,
              rowCount: 5,
              questionCount: 10,
              ruleMode: SorobanRuleMode.directOnly,
            ),
      mixedCategories: mixed.isEmpty
          ? const {
              ExamCategory.addition,
              ExamCategory.multiplication,
              ExamCategory.division,
            }
          : mixed,
    );
  }

  /// Convenience bounds helper for `1..7` digit integers.
  static (int, int) rangeForDigits(int digits, {bool allowZero = false}) {
    final d = digits.clamp(1, 7);
    if (d == 1) return (allowZero ? 0 : 1, 9);
    final lo = pow(10, d - 1).toInt();
    final hi = pow(10, d).toInt() - 1;
    return (lo, hi);
  }

  /// Applies a named built-in preset cleanly for any category.
  static ExamQuestionConstraint forPreset(String presetId) {
    switch (presetId) {
      // Addition
      case 'add_1d_1d':
        return const ExamQuestionConstraint(
          presetId: 'add_1d_1d',
          minFirst: 1, maxFirst: 9, minSecond: 1, maxSecond: 9,
          firstDigits: 1, secondDigits: 1,
        );
      case 'add_1d_2d':
        return const ExamQuestionConstraint(
          presetId: 'add_1d_2d',
          minFirst: 1, maxFirst: 9, minSecond: 10, maxSecond: 99,
          firstDigits: 1, secondDigits: 2,
        );
      case 'add_2d_2d':
        return const ExamQuestionConstraint(
          presetId: 'add_2d_2d',
          minFirst: 10, maxFirst: 99, minSecond: 10, maxSecond: 99,
          firstDigits: 2, secondDigits: 2,
        );
      case 'add_2d_3d':
        return const ExamQuestionConstraint(
          presetId: 'add_2d_3d',
          minFirst: 10, maxFirst: 99, minSecond: 100, maxSecond: 999,
          firstDigits: 2, secondDigits: 3,
        );
      case 'add_3d_3d':
        return const ExamQuestionConstraint(
          presetId: 'add_3d_3d',
          minFirst: 100, maxFirst: 999, minSecond: 100, maxSecond: 999,
          firstDigits: 3, secondDigits: 3,
        );
      case 'add_multi':
        return const ExamQuestionConstraint(
          presetId: 'add_multi',
          minFirst: 1, maxFirst: 99, minSecond: 1, maxSecond: 99,
          firstDigits: 2, secondDigits: 2, operandCount: 5,
        );
      case 'add_abacus_rules':
        return const ExamQuestionConstraint(
          presetId: 'add_abacus_rules',
          useAbacusRules: true,
          operandCount: 5,
          abacusRuleConfig: SorobanRuleConfig(
            digits: 1,
            rowCount: 5,
            questionCount: 10,
            allowSubtraction: true,
            ruleMode: SorobanRuleMode.smallFriends5,
          ),
        );
      case 'add_custom_range':
        return const ExamQuestionConstraint(
          presetId: 'add_custom_range',
          useCustomRange: true,
          minFirst: 10, maxFirst: 50, minSecond: 5, maxSecond: 40,
        );

      // Subtraction
      case 'sub_1d_1d':
        return const ExamQuestionConstraint(
          presetId: 'sub_1d_1d',
          minFirst: 2, maxFirst: 9, minSecond: 1, maxSecond: 9,
          firstDigits: 1, secondDigits: 1,
        );
      case 'sub_2d_2d':
        return const ExamQuestionConstraint(
          presetId: 'sub_2d_2d',
          minFirst: 20, maxFirst: 99, minSecond: 10, maxSecond: 89,
          firstDigits: 2, secondDigits: 2,
        );
      case 'sub_3d_2d':
        return const ExamQuestionConstraint(
          presetId: 'sub_3d_2d',
          minFirst: 100, maxFirst: 999, minSecond: 10, maxSecond: 99,
          firstDigits: 3, secondDigits: 2,
        );
      case 'sub_3d_3d':
        return const ExamQuestionConstraint(
          presetId: 'sub_3d_3d',
          minFirst: 200, maxFirst: 999, minSecond: 100, maxSecond: 899,
          firstDigits: 3, secondDigits: 3,
        );
      case 'sub_multi':
        return const ExamQuestionConstraint(
          presetId: 'sub_multi',
          minFirst: 1, maxFirst: 99, minSecond: 1, maxSecond: 50,
          firstDigits: 2, secondDigits: 2, operandCount: 4,
        );
      case 'sub_abacus_rules':
        return const ExamQuestionConstraint(
          presetId: 'sub_abacus_rules',
          useAbacusRules: true,
          operandCount: 5,
          abacusRuleConfig: SorobanRuleConfig(
            digits: 1,
            rowCount: 5,
            questionCount: 10,
            allowSubtraction: true,
            ruleMode: SorobanRuleMode.bigFriends10,
          ),
        );
      case 'sub_custom_range':
        return const ExamQuestionConstraint(
          presetId: 'sub_custom_range',
          useCustomRange: true,
          minFirst: 50, maxFirst: 200, minSecond: 10, maxSecond: 90,
        );

      // Multiplication
      case 'mul_1x1':
        return const ExamQuestionConstraint(
          presetId: 'mul_1x1',
          minFirst: 2, maxFirst: 9, minSecond: 2, maxSecond: 9,
          firstDigits: 1, secondDigits: 1,
        );
      case 'mul_1x2':
        return const ExamQuestionConstraint(
          presetId: 'mul_1x2',
          minFirst: 2, maxFirst: 9, minSecond: 10, maxSecond: 99,
          firstDigits: 1, secondDigits: 2,
        );
      case 'mul_2x1':
        return const ExamQuestionConstraint(
          presetId: 'mul_2x1',
          minFirst: 10, maxFirst: 99, minSecond: 2, maxSecond: 9,
          firstDigits: 2, secondDigits: 1,
        );
      case 'mul_2x2':
        return const ExamQuestionConstraint(
          presetId: 'mul_2x2',
          minFirst: 10, maxFirst: 99, minSecond: 10, maxSecond: 99,
          firstDigits: 2, secondDigits: 2,
        );
      case 'mul_3x1':
        return const ExamQuestionConstraint(
          presetId: 'mul_3x1',
          minFirst: 100, maxFirst: 999, minSecond: 2, maxSecond: 9,
          firstDigits: 3, secondDigits: 1,
        );
      case 'mul_3x2':
        return const ExamQuestionConstraint(
          presetId: 'mul_3x2',
          minFirst: 100, maxFirst: 999, minSecond: 10, maxSecond: 99,
          firstDigits: 3, secondDigits: 2,
        );
      case 'mul_custom':
        return const ExamQuestionConstraint(
          presetId: 'mul_custom',
          useCustomRange: true,
          minFirst: 12, maxFirst: 99, minSecond: 2, maxSecond: 15,
          firstDigits: 2, secondDigits: 2,
        );

      // Division
      case 'div_2d_1d':
        return const ExamQuestionConstraint(
          presetId: 'div_2d_1d',
          minFirst: 10, maxFirst: 99, minSecond: 2, maxSecond: 9,
          firstDigits: 2, secondDigits: 1,
        );
      case 'div_3d_1d':
        return const ExamQuestionConstraint(
          presetId: 'div_3d_1d',
          minFirst: 100, maxFirst: 999, minSecond: 2, maxSecond: 9,
          firstDigits: 3, secondDigits: 1,
        );
      case 'div_3d_2d':
        return const ExamQuestionConstraint(
          presetId: 'div_3d_2d',
          minFirst: 100, maxFirst: 999, minSecond: 10, maxSecond: 99,
          firstDigits: 3, secondDigits: 2,
        );
      case 'div_4d_2d':
        return const ExamQuestionConstraint(
          presetId: 'div_4d_2d',
          minFirst: 1000, maxFirst: 9999, minSecond: 10, maxSecond: 99,
          firstDigits: 4, secondDigits: 2,
        );
      case 'div_decimal':
        return const ExamQuestionConstraint(
          presetId: 'div_decimal',
          minFirst: 10, maxFirst: 999, minSecond: 2, maxSecond: 20,
          firstDigits: 3, secondDigits: 1,
          divisionMode: ExamDivisionMode.terminatingDecimal,
          decimalQuestionCount: 100,
        );
      case 'div_remainder':
        return const ExamQuestionConstraint(
          presetId: 'div_decimal',
          minFirst: 10, maxFirst: 999, minSecond: 2, maxSecond: 20,
          firstDigits: 3, secondDigits: 1,
          divisionMode: ExamDivisionMode.terminatingDecimal,
          decimalQuestionCount: 100,
        );
      case 'div_custom':
        return const ExamQuestionConstraint(
          presetId: 'div_custom',
          useCustomRange: true,
          minFirst: 20, maxFirst: 500, minSecond: 2, maxSecond: 12,
          firstDigits: 3, secondDigits: 1,
        );

      // Mixed
      case 'mix_all':
      default:
        return const ExamQuestionConstraint(
          presetId: 'mix_all',
          minFirst: 10, maxFirst: 99, minSecond: 2, maxSecond: 25,
          firstDigits: 2, secondDigits: 1,
          mixedCategories: {
            ExamCategory.addition,
            ExamCategory.multiplication,
            ExamCategory.division,
          },
        );
    }
  }

  static List<String> presetsForCategory(ExamCategory category) {
    switch (category) {
      case ExamCategory.addition:
        return const [
          'add_1d_1d',
          'add_1d_2d',
          'add_2d_2d',
          'add_2d_3d',
          'add_3d_3d',
          'add_multi',
          'add_abacus_rules',
          'add_custom_range',
        ];
      case ExamCategory.subtraction:
        return const [
          'sub_1d_1d',
          'sub_2d_2d',
          'sub_3d_2d',
          'sub_3d_3d',
          'sub_multi',
          'sub_abacus_rules',
          'sub_custom_range',
        ];
      case ExamCategory.multiplication:
        return const [
          'mul_1x1',
          'mul_1x2',
          'mul_2x1',
          'mul_2x2',
          'mul_3x1',
          'mul_3x2',
          'mul_custom',
        ];
      case ExamCategory.division:
        return const [
          'div_2d_1d',
          'div_3d_1d',
          'div_3d_2d',
          'div_4d_2d',
          'div_custom',
        ];
      case ExamCategory.mixed:
        return const ['mix_all'];
    }
  }
}

/// One ordered question group inside an examination sheet.
class ExamSectionConfig {
  const ExamSectionConfig({
    required this.id,
    required this.title,
    this.instructions = '',
    required this.category,
    this.questionCount = 10,
    this.constraint = const ExamQuestionConstraint(),
    this.displayStyle = QuestionDisplayStyle.inherit,
    this.columnPlacement = SectionColumnPlacement.autoFlow,
  });

  final String id;
  final String title;
  final String instructions;
  final ExamCategory category;
  final int questionCount;
  final ExamQuestionConstraint constraint;
  final QuestionDisplayStyle displayStyle;
  final SectionColumnPlacement columnPlacement;

  ExamSectionConfig copyWith({
    String? id,
    String? title,
    String? instructions,
    ExamCategory? category,
    int? questionCount,
    ExamQuestionConstraint? constraint,
    QuestionDisplayStyle? displayStyle,
    SectionColumnPlacement? columnPlacement,
  }) =>
      ExamSectionConfig(
        id: id ?? this.id,
        title: title ?? this.title,
        instructions: instructions ?? this.instructions,
        category: category ?? this.category,
        questionCount: (questionCount ?? this.questionCount).clamp(1, 100),
        constraint: constraint ?? this.constraint,
        displayStyle: displayStyle ?? this.displayStyle,
        columnPlacement: columnPlacement ?? this.columnPlacement,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'instructions': instructions,
        'category': category.name,
        'questionCount': questionCount,
        'constraint': constraint.toJson(),
        'displayStyle': displayStyle.name,
        'columnPlacement': columnPlacement.name,
      };

  factory ExamSectionConfig.fromJson(Map<String, dynamic> json) =>
      ExamSectionConfig(
        id: (json['id'] as String?) ?? 'sec_${DateTime.now().microsecondsSinceEpoch}',
        title: (json['title'] as String?) ?? '',
        instructions: (json['instructions'] as String?) ?? '',
        category: _enumByName(
          ExamCategory.values,
          json['category'],
          ExamCategory.addition,
        ),
        questionCount: ((json['questionCount'] as num?)?.toInt() ?? 10).clamp(1, 100),
        constraint: json['constraint'] is Map<String, dynamic>
            ? ExamQuestionConstraint.fromJson(
                json['constraint'] as Map<String, dynamic>,
              )
            : const ExamQuestionConstraint(),
        displayStyle: _enumByName(
          QuestionDisplayStyle.values,
          json['displayStyle'],
          QuestionDisplayStyle.inherit,
        ),
        columnPlacement: _enumByName(
          SectionColumnPlacement.values,
          json['columnPlacement'],
          SectionColumnPlacement.autoFlow,
        ),
      );
}

/// One validated, immutable question stored inside a [GeneratedExamSnapshot].
class ExamQuestion {
  const ExamQuestion({
    required this.id,
    required this.sectionId,
    required this.globalNumber,
    required this.sectionNumber,
    required this.category,
    required this.terms,
    required this.displayExpression,
    required this.answer,
    this.decimalPlaces = 0,
    this.remainder,
    this.isVertical = false,
  });

  final String id;
  final String sectionId;
  final int globalNumber;
  final int sectionNumber;
  final ExamCategory category;
  final List<VerticalTerm> terms;
  final String displayExpression;
  final BigInt answer;
  final int decimalPlaces;
  final BigInt? remainder;
  final bool isVertical;

  String get signature =>
      '${category.name}|${terms.map((t) => '${t.operatorSymbol ?? (t.isSubtract ? '-' : '+')}${t.value}').join(',')}|d$decimalPlaces|r${remainder ?? ''}';

  String formatAnswer({bool isArabic = false}) {
    final rem = remainder;
    if (rem != null && rem > BigInt.zero) {
      final qStr = SorobanBoard.formatBigInt(answer);
      final rStr = SorobanBoard.formatBigInt(rem);
      return isArabic ? '$qStr والباقي $rStr' : '$qStr R $rStr';
    }
    if (decimalPlaces > 0) {
      final raw = answer.abs().toString().padLeft(decimalPlaces + 1, '0');
      final split = raw.length - decimalPlaces;
      final sign = answer.isNegative ? '−' : '';
      return '$sign${raw.substring(0, split)}.${raw.substring(split)}';
    }
    return SorobanBoard.formatBigInt(answer);
  }

  String get formattedAnswer => formatAnswer(isArabic: false);

  ExamQuestion copyWith({
    String? id,
    String? sectionId,
    int? globalNumber,
    int? sectionNumber,
    ExamCategory? category,
    List<VerticalTerm>? terms,
    String? displayExpression,
    BigInt? answer,
    int? decimalPlaces,
    BigInt? remainder,
    bool clearRemainder = false,
    bool? isVertical,
  }) =>
      ExamQuestion(
        id: id ?? this.id,
        sectionId: sectionId ?? this.sectionId,
        globalNumber: globalNumber ?? this.globalNumber,
        sectionNumber: sectionNumber ?? this.sectionNumber,
        category: category ?? this.category,
        terms: terms ?? this.terms,
        displayExpression: displayExpression ?? this.displayExpression,
        answer: answer ?? this.answer,
        decimalPlaces: decimalPlaces ?? this.decimalPlaces,
        remainder: clearRemainder ? null : (remainder ?? this.remainder),
        isVertical: isVertical ?? this.isVertical,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'sectionId': sectionId,
        'globalNumber': globalNumber,
        'sectionNumber': sectionNumber,
        'category': category.name,
        'terms': terms
            .map(
              (t) => {
                'v': t.value.toString(),
                'sub': t.isSubtract,
                if (t.operatorSymbol != null) 'op': t.operatorSymbol,
              },
            )
            .toList(),
        'displayExpression': displayExpression,
        'answer': answer.toString(),
        'decimalPlaces': decimalPlaces,
        if (remainder != null) 'remainder': remainder.toString(),
        'isVertical': isVertical,
      };

  factory ExamQuestion.fromJson(Map<String, dynamic> json) {
    final rawTerms = (json['terms'] as List?) ?? const [];
    return ExamQuestion(
      id: (json['id'] as String?) ?? '',
      sectionId: (json['sectionId'] as String?) ?? '',
      globalNumber: (json['globalNumber'] as num?)?.toInt() ?? 1,
      sectionNumber: (json['sectionNumber'] as num?)?.toInt() ?? 1,
      category: _enumByName(
        ExamCategory.values,
        json['category'],
        ExamCategory.addition,
      ),
      terms: rawTerms
          .whereType<Map<String, dynamic>>()
          .map(
            (m) => VerticalTerm(
              value: BigInt.tryParse((m['v'] as String?) ?? '0') ?? BigInt.zero,
              isSubtract: (m['sub'] as bool?) ?? false,
              operatorSymbol: m['op'] as String?,
            ),
          )
          .toList(),
      displayExpression: (json['displayExpression'] as String?) ?? '',
      answer: BigInt.tryParse((json['answer'] as String?) ?? '0') ?? BigInt.zero,
      decimalPlaces: (json['decimalPlaces'] as num?)?.toInt() ?? 0,
      remainder: json['remainder'] != null
          ? BigInt.tryParse(json['remainder'] as String)
          : null,
      isVertical: (json['isVertical'] as bool?) ?? false,
    );
  }
}

/// Ordered section slice inside a [GeneratedExamSnapshot].
class GeneratedExamSection {
  const GeneratedExamSection({
    required this.sectionId,
    required this.sectionTitle,
    this.sectionInstructions = '',
    required this.category,
    required this.displayStyle,
    required this.columnPlacement,
    required this.questions,
  });

  final String sectionId;
  final String sectionTitle;
  final String sectionInstructions;
  final ExamCategory category;
  final QuestionDisplayStyle displayStyle;
  final SectionColumnPlacement columnPlacement;
  final List<ExamQuestion> questions;

  GeneratedExamSection copyWith({List<ExamQuestion>? questions}) =>
      GeneratedExamSection(
        sectionId: sectionId,
        sectionTitle: sectionTitle,
        sectionInstructions: sectionInstructions,
        category: category,
        displayStyle: displayStyle,
        columnPlacement: columnPlacement,
        questions: questions ?? this.questions,
      );

  Map<String, dynamic> toJson() => {
        'sectionId': sectionId,
        'sectionTitle': sectionTitle,
        'sectionInstructions': sectionInstructions,
        'category': category.name,
        'displayStyle': displayStyle.name,
        'columnPlacement': columnPlacement.name,
        'questions': questions.map((q) => q.toJson()).toList(),
      };

  factory GeneratedExamSection.fromJson(Map<String, dynamic> json) =>
      GeneratedExamSection(
        sectionId: (json['sectionId'] as String?) ?? '',
        sectionTitle: (json['sectionTitle'] as String?) ?? '',
        sectionInstructions: (json['sectionInstructions'] as String?) ?? '',
        category: _enumByName(
          ExamCategory.values,
          json['category'],
          ExamCategory.addition,
        ),
        displayStyle: _enumByName(
          QuestionDisplayStyle.values,
          json['displayStyle'],
          QuestionDisplayStyle.inherit,
        ),
        columnPlacement: _enumByName(
          SectionColumnPlacement.values,
          json['columnPlacement'],
          SectionColumnPlacement.autoFlow,
        ),
        questions: ((json['questions'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(ExamQuestion.fromJson)
            .toList(),
      );
}

/// Frozen snapshot serving Questions Only, Inline Answers, and Separate Answer Key
/// from the exact same generated problems.
class GeneratedExamSnapshot {
  const GeneratedExamSnapshot({
    required this.configId,
    required this.seed,
    required this.generatedAtIso,
    required this.sectionSnapshots,
  });

  final String configId;
  final int seed;
  final String generatedAtIso;
  final List<GeneratedExamSection> sectionSnapshots;

  List<ExamQuestion> get allQuestions => [
        for (final s in sectionSnapshots) ...s.questions,
      ];

  int get totalQuestions =>
      sectionSnapshots.fold(0, (sum, s) => sum + s.questions.length);

  GeneratedExamSnapshot copyWith({
    List<GeneratedExamSection>? sectionSnapshots,
    int? seed,
    String? generatedAtIso,
  }) =>
      GeneratedExamSnapshot(
        configId: configId,
        seed: seed ?? this.seed,
        generatedAtIso: generatedAtIso ?? this.generatedAtIso,
        sectionSnapshots: sectionSnapshots ?? this.sectionSnapshots,
      );

  Map<String, dynamic> toJson() => {
        'schemaVersion': kExamSchemaVersion,
        'configId': configId,
        'seed': seed,
        'generatedAtIso': generatedAtIso,
        'sectionSnapshots': sectionSnapshots.map((s) => s.toJson()).toList(),
      };

  factory GeneratedExamSnapshot.fromJson(Map<String, dynamic> json) =>
      GeneratedExamSnapshot(
        configId: (json['configId'] as String?) ?? '',
        seed: (json['seed'] as num?)?.toInt() ?? 0,
        generatedAtIso: (json['generatedAtIso'] as String?) ??
            DateTime.now().toIso8601String(),
        sectionSnapshots: ((json['sectionSnapshots'] as List?) ?? const [])
            .whereType<Map<String, dynamic>>()
            .map(GeneratedExamSection.fromJson)
            .toList(),
      );
}

/// Page geometry, grid/column density, spacing, and typography settings.
class ExamLayoutConfig {
  const ExamLayoutConfig({
    this.paperSize = ExamPaperSize.a4,
    this.orientation = ExamPageOrientation.portrait,
    this.layoutStyle = ExamLayoutStyle.twoColumn,
    this.gridColumns = 3,
    this.marginMm = 14.0,
    this.columnSpacingMm = 7.0,
    this.questionSpacingMm = 7.0,
    this.fontSizePt = 11.5,
    this.numberAlignment = ExamNumberAlignment.right,
    this.numberingMode = ExamNumberingMode.continuous,
    this.answerBoxStyle = ExamAnswerBoxStyle.line,
    this.showPageNumbers = true,
    this.showBorders = true,
    this.showSectionSeparators = true,
  });

  final ExamPaperSize paperSize;
  final ExamPageOrientation orientation;
  final ExamLayoutStyle layoutStyle;
  final int gridColumns;
  final double marginMm;
  final double columnSpacingMm;
  final double questionSpacingMm;
  final double fontSizePt;
  final ExamNumberAlignment numberAlignment;
  final ExamNumberingMode numberingMode;
  final ExamAnswerBoxStyle answerBoxStyle;
  final bool showPageNumbers;
  final bool showBorders;
  final bool showSectionSeparators;

  ExamLayoutConfig copyWith({
    ExamPaperSize? paperSize,
    ExamPageOrientation? orientation,
    ExamLayoutStyle? layoutStyle,
    int? gridColumns,
    double? marginMm,
    double? columnSpacingMm,
    double? questionSpacingMm,
    double? fontSizePt,
    ExamNumberAlignment? numberAlignment,
    ExamNumberingMode? numberingMode,
    ExamAnswerBoxStyle? answerBoxStyle,
    bool? showPageNumbers,
    bool? showBorders,
    bool? showSectionSeparators,
  }) =>
      ExamLayoutConfig(
        paperSize: paperSize ?? this.paperSize,
        orientation: orientation ?? this.orientation,
        layoutStyle: layoutStyle ?? this.layoutStyle,
        gridColumns: (gridColumns ?? this.gridColumns).clamp(2, 5),
        marginMm: (marginMm ?? this.marginMm).clamp(8.0, 25.0),
        columnSpacingMm: (columnSpacingMm ?? this.columnSpacingMm).clamp(3.0, 16.0),
        questionSpacingMm:
            (questionSpacingMm ?? this.questionSpacingMm).clamp(3.0, 18.0),
        fontSizePt: (fontSizePt ?? this.fontSizePt).clamp(9.0, 18.0),
        numberAlignment: numberAlignment ?? this.numberAlignment,
        numberingMode: numberingMode ?? this.numberingMode,
        answerBoxStyle: answerBoxStyle ?? this.answerBoxStyle,
        showPageNumbers: showPageNumbers ?? this.showPageNumbers,
        showBorders: showBorders ?? this.showBorders,
        showSectionSeparators:
            showSectionSeparators ?? this.showSectionSeparators,
      );

  Map<String, dynamic> toJson() => {
        'paperSize': paperSize.name,
        'orientation': orientation.name,
        'layoutStyle': layoutStyle.name,
        'gridColumns': gridColumns,
        'marginMm': marginMm,
        'columnSpacingMm': columnSpacingMm,
        'questionSpacingMm': questionSpacingMm,
        'fontSizePt': fontSizePt,
        'numberAlignment': numberAlignment.name,
        'numberingMode': numberingMode.name,
        'answerBoxStyle': answerBoxStyle.name,
        'showPageNumbers': showPageNumbers,
        'showBorders': showBorders,
        'showSectionSeparators': showSectionSeparators,
      };

  factory ExamLayoutConfig.fromJson(Map<String, dynamic> json) =>
      ExamLayoutConfig(
        paperSize: _enumByName(
          ExamPaperSize.values,
          json['paperSize'],
          ExamPaperSize.a4,
        ),
        orientation: _enumByName(
          ExamPageOrientation.values,
          json['orientation'],
          ExamPageOrientation.portrait,
        ),
        layoutStyle: _enumByName(
          ExamLayoutStyle.values,
          json['layoutStyle'],
          ExamLayoutStyle.twoColumn,
        ),
        gridColumns: ((json['gridColumns'] as num?)?.toInt() ?? 3).clamp(2, 5),
        marginMm: ((json['marginMm'] as num?)?.toDouble() ?? 14.0).clamp(8.0, 25.0),
        columnSpacingMm:
            ((json['columnSpacingMm'] as num?)?.toDouble() ?? 7.0).clamp(3.0, 16.0),
        questionSpacingMm:
            ((json['questionSpacingMm'] as num?)?.toDouble() ?? 7.0).clamp(3.0, 18.0),
        fontSizePt:
            ((json['fontSizePt'] as num?)?.toDouble() ?? 11.5).clamp(9.0, 18.0),
        numberAlignment: _enumByName(
          ExamNumberAlignment.values,
          json['numberAlignment'],
          ExamNumberAlignment.right,
        ),
        numberingMode: _enumByName(
          ExamNumberingMode.values,
          json['numberingMode'],
          ExamNumberingMode.continuous,
        ),
        answerBoxStyle: _enumByName(
          ExamAnswerBoxStyle.values,
          json['answerBoxStyle'],
          ExamAnswerBoxStyle.line,
        ),
        showPageNumbers: (json['showPageNumbers'] as bool?) ?? true,
        showBorders: (json['showBorders'] as bool?) ?? true,
        showSectionSeparators: (json['showSectionSeparators'] as bool?) ?? true,
      );
}

/// Visual print template & branding styling.
class ExamStyleConfig {
  const ExamStyleConfig({
    this.template = ExamTemplatePreset.professional,
    this.headerStyle = ExamHeaderStyle.classicBoxed,
    this.numberingStyle = ExamNumberingStyle.dot,
    this.borderStyle = ExamBorderStyle.hairline,
    this.logoPlacement = ExamLogoPlacement.topLeft,
    this.accentColorValue = 0xFF1F3A5F,
    this.footerText = '',
    this.showScoreBox = true,
  });

  final ExamTemplatePreset template;
  final ExamHeaderStyle headerStyle;
  final ExamNumberingStyle numberingStyle;
  final ExamBorderStyle borderStyle;
  final ExamLogoPlacement logoPlacement;
  final int accentColorValue;
  final String footerText;
  final bool showScoreBox;

  ExamStyleConfig copyWith({
    ExamTemplatePreset? template,
    ExamHeaderStyle? headerStyle,
    ExamNumberingStyle? numberingStyle,
    ExamBorderStyle? borderStyle,
    ExamLogoPlacement? logoPlacement,
    int? accentColorValue,
    String? footerText,
    bool? showScoreBox,
  }) =>
      ExamStyleConfig(
        template: template ?? this.template,
        headerStyle: headerStyle ?? this.headerStyle,
        numberingStyle: numberingStyle ?? this.numberingStyle,
        borderStyle: borderStyle ?? this.borderStyle,
        logoPlacement: logoPlacement ?? this.logoPlacement,
        accentColorValue: accentColorValue ?? this.accentColorValue,
        footerText: footerText ?? this.footerText,
        showScoreBox: showScoreBox ?? this.showScoreBox,
      );

  Map<String, dynamic> toJson() => {
        'template': template.name,
        'headerStyle': headerStyle.name,
        'numberingStyle': numberingStyle.name,
        'borderStyle': borderStyle.name,
        'logoPlacement': logoPlacement.name,
        'accentColorValue': accentColorValue,
        'footerText': footerText,
        'showScoreBox': showScoreBox,
      };

  factory ExamStyleConfig.fromJson(Map<String, dynamic> json) =>
      ExamStyleConfig(
        template: _enumByName(
          ExamTemplatePreset.values,
          json['template'],
          ExamTemplatePreset.professional,
        ),
        headerStyle: _enumByName(
          ExamHeaderStyle.values,
          json['headerStyle'],
          ExamHeaderStyle.classicBoxed,
        ),
        numberingStyle: _enumByName(
          ExamNumberingStyle.values,
          json['numberingStyle'],
          ExamNumberingStyle.dot,
        ),
        borderStyle: _enumByName(
          ExamBorderStyle.values,
          json['borderStyle'],
          ExamBorderStyle.hairline,
        ),
        logoPlacement: _enumByName(
          ExamLogoPlacement.values,
          json['logoPlacement'],
          ExamLogoPlacement.topLeft,
        ),
        accentColorValue:
            (json['accentColorValue'] as num?)?.toInt() ?? 0xFF1F3A5F,
        footerText: (json['footerText'] as String?) ?? '',
        showScoreBox: (json['showScoreBox'] as bool?) ?? true,
      );
}

/// Complete editable exam worksheet blueprint saved locally.
class ExamDocumentConfig {
  const ExamDocumentConfig({
    required this.id,
    required this.name,
    required this.metadata,
    this.targetTotalQuestions,
    required this.sections,
    this.layout = const ExamLayoutConfig(),
    this.style = const ExamStyleConfig(),
    required this.createdAtIso,
    required this.updatedAtIso,
  });

  final String id;
  final String name;
  final ExamMetadata metadata;

  /// When `null`, total auto-syncs to `sum(sections.questionCount)`.
  /// When non-null, allocation bar enforces exact quota matching.
  final int? targetTotalQuestions;
  final List<ExamSectionConfig> sections;
  final ExamLayoutConfig layout;
  final ExamStyleConfig style;
  final String createdAtIso;
  final String updatedAtIso;

  int get allocatedQuestions =>
      sections.fold(0, (sum, s) => sum + s.questionCount);

  int get effectiveTotalQuestions => targetTotalQuestions ?? allocatedQuestions;

  int get remainingQuestions =>
      (targetTotalQuestions ?? allocatedQuestions) - allocatedQuestions;

  bool get isAllocationValid =>
      sections.isNotEmpty &&
      (targetTotalQuestions == null ||
          allocatedQuestions == targetTotalQuestions);

  ExamDocumentConfig copyWith({
    String? id,
    String? name,
    ExamMetadata? metadata,
    int? targetTotalQuestions,
    bool clearTargetTotal = false,
    List<ExamSectionConfig>? sections,
    ExamLayoutConfig? layout,
    ExamStyleConfig? style,
    String? createdAtIso,
    String? updatedAtIso,
  }) =>
      ExamDocumentConfig(
        id: id ?? this.id,
        name: name ?? this.name,
        metadata: metadata ?? this.metadata,
        targetTotalQuestions: clearTargetTotal
            ? null
            : (targetTotalQuestions ?? this.targetTotalQuestions),
        sections: sections ?? this.sections,
        layout: layout ?? this.layout,
        style: style ?? this.style,
        createdAtIso: createdAtIso ?? this.createdAtIso,
        updatedAtIso: updatedAtIso ?? this.updatedAtIso,
      );

  Map<String, dynamic> toJson() => {
        'schemaVersion': kExamSchemaVersion,
        'id': id,
        'name': name,
        'metadata': metadata.toJson(),
        'targetTotalQuestions': targetTotalQuestions,
        'sections': sections.map((s) => s.toJson()).toList(),
        'layout': layout.toJson(),
        'style': style.toJson(),
        'createdAtIso': createdAtIso,
        'updatedAtIso': updatedAtIso,
      };

  factory ExamDocumentConfig.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now().toIso8601String();
    return ExamDocumentConfig(
      id: (json['id'] as String?) ?? 'exam_${DateTime.now().microsecondsSinceEpoch}',
      name: (json['name'] as String?) ?? 'Exam',
      metadata: json['metadata'] is Map<String, dynamic>
          ? ExamMetadata.fromJson(json['metadata'] as Map<String, dynamic>)
          : const ExamMetadata(),
      targetTotalQuestions: (json['targetTotalQuestions'] as num?)?.toInt(),
      sections: ((json['sections'] as List?) ?? const [])
          .whereType<Map<String, dynamic>>()
          .map(ExamSectionConfig.fromJson)
          .toList(),
      layout: json['layout'] is Map<String, dynamic>
          ? ExamLayoutConfig.fromJson(json['layout'] as Map<String, dynamic>)
          : const ExamLayoutConfig(),
      style: json['style'] is Map<String, dynamic>
          ? ExamStyleConfig.fromJson(json['style'] as Map<String, dynamic>)
          : const ExamStyleConfig(),
      createdAtIso: (json['createdAtIso'] as String?) ?? now,
      updatedAtIso: (json['updatedAtIso'] as String?) ?? now,
    );
  }

  /// Clean starter exam with blank optional header fields & manual titles.
  factory ExamDocumentConfig.blank({
    bool isArabic = true,
  }) {
    final now = DateTime.now();
    final nowIso = now.toIso8601String();
    return ExamDocumentConfig(
      id: 'exam_${now.microsecondsSinceEpoch}',
      name: isArabic ? 'ورقة امتحان جديدة' : 'New Exam Sheet',
      metadata: ExamMetadata(
        sheetLanguage:
            isArabic ? ExamSheetLanguage.arabic : ExamSheetLanguage.english,
        numeralStyle: ExamNumeralStyle.western,
        showStudentNameField: true,
        showTrainerName: false,
        showDate: true,
        dateIso: null,
        showClassGroup: true,
        showGradeLevel: true,
        showDuration: true,
        durationMinutes: null,
        instructions: '',
        useAppLogo: true,
      ),
      sections: [
        ExamSectionConfig(
          id: 'sec_1',
          title: isArabic ? 'الحساب الذهني (سوروبان)' : 'Mental Arithmetic',
          category: ExamCategory.addition,
          questionCount: 10,
          displayStyle: QuestionDisplayStyle.vertical,
          constraint: ExamQuestionConstraint.forPreset('add_abacus_rules'),
        ),
        ExamSectionConfig(
          id: 'sec_2',
          title: isArabic ? 'الضرب' : 'Multiplication',
          category: ExamCategory.multiplication,
          questionCount: 8,
          displayStyle: QuestionDisplayStyle.horizontal,
          constraint: ExamQuestionConstraint.forPreset('mul_2x1'),
        ),
        ExamSectionConfig(
          id: 'sec_3',
          title: isArabic ? 'القسمة' : 'Division',
          category: ExamCategory.division,
          questionCount: 8,
          displayStyle: QuestionDisplayStyle.horizontal,
          constraint: ExamQuestionConstraint.forPreset('div_3d_1d'),
        ),
      ],
      layout: const ExamLayoutConfig(
        paperSize: ExamPaperSize.a4,
        orientation: ExamPageOrientation.portrait,
        layoutStyle: ExamLayoutStyle.mixed,
        answerBoxStyle: ExamAnswerBoxStyle.box,
        showPageNumbers: true,
        showBorders: true,
      ),
      style: const ExamStyleConfig(
        template: ExamTemplatePreset.professional,
        headerStyle: ExamHeaderStyle.classicBoxed,
        borderStyle: ExamBorderStyle.hairline,
        logoPlacement: ExamLogoPlacement.topRight,
        accentColorValue: 0xFF141A28,
        footerText: '',
        showScoreBox: true,
      ),
      createdAtIso: nowIso,
      updatedAtIso: nowIso,
    );
  }

  /// Creates a ready-to-print starter exam configured for any of the 5 presets.
  factory ExamDocumentConfig.fromTemplate(
    ExamTemplatePreset preset, {
    bool isArabic = true,
  }) {
    final now = DateTime.now();
    final nowIso = now.toIso8601String();
    final dateOnly = nowIso.split('T').first;
    final id = 'exam_${preset.name}_${now.microsecondsSinceEpoch}';

    switch (preset) {
      case ExamTemplatePreset.minimal:
        return ExamDocumentConfig(
          id: id,
          name: isArabic ? 'ورقة تدريب بسيطة' : 'Minimal Practice Sheet',
          metadata: ExamMetadata(
            title: isArabic ? 'ورقة تدريب رياضيات' : 'Math Practice Sheet',
            dateIso: dateOnly,
            instructions: isArabic
                ? 'أجب عن جميع الأسئلة التالية بتركيز ودقة.'
                : 'Answer all questions carefully.',
          ),
          sections: [
            ExamSectionConfig(
              id: 'sec_add',
              title: isArabic ? 'الجمع' : 'Addition',
              category: ExamCategory.addition,
              questionCount: 10,
              constraint: ExamQuestionConstraint.forPreset('add_2d_2d'),
            ),
            ExamSectionConfig(
              id: 'sec_sub',
              title: isArabic ? 'الطرح' : 'Subtraction',
              category: ExamCategory.subtraction,
              questionCount: 10,
              constraint: ExamQuestionConstraint.forPreset('sub_2d_2d'),
            ),
          ],
          layout: const ExamLayoutConfig(
            layoutStyle: ExamLayoutStyle.twoColumn,
            answerBoxStyle: ExamAnswerBoxStyle.line,
            showBorders: false,
          ),
          style: const ExamStyleConfig(
            template: ExamTemplatePreset.minimal,
            headerStyle: ExamHeaderStyle.compactStrip,
            borderStyle: ExamBorderStyle.none,
            accentColorValue: 0xFF334155,
            showScoreBox: true,
          ),
          createdAtIso: nowIso,
          updatedAtIso: nowIso,
        );

      case ExamTemplatePreset.professional:
        return ExamDocumentConfig(
          id: id,
          name: isArabic ? 'امتحان رياضيات رسمي' : 'Professional Math Exam',
          metadata: ExamMetadata(
            title: isArabic ? 'اختبار تقييم الحساب الذهني' : 'Arithmetic Assessment Exam',
            dateIso: dateOnly,
            durationMinutes: 20,
            gradeLevel: isArabic ? 'المستوى المتوسط' : 'Intermediate',
            instructions: isArabic
                ? 'الزمن 20 دقيقة. ممنوع استخدام الآلة الحاسبة.'
                : 'Time limit: 20 minutes. Calculators are not allowed.',
          ),
          sections: [
            ExamSectionConfig(
              id: 'sec_add',
              title: isArabic ? 'أولاً: الجمع' : 'Part 1: Addition',
              category: ExamCategory.addition,
              questionCount: 10,
              constraint: ExamQuestionConstraint.forPreset('add_2d_2d'),
            ),
            ExamSectionConfig(
              id: 'sec_sub',
              title: isArabic ? 'ثانياً: الطرح' : 'Part 2: Subtraction',
              category: ExamCategory.subtraction,
              questionCount: 10,
              constraint: ExamQuestionConstraint.forPreset('sub_3d_2d'),
            ),
            ExamSectionConfig(
              id: 'sec_mul',
              title: isArabic ? 'ثالثاً: الضرب' : 'Part 3: Multiplication',
              category: ExamCategory.multiplication,
              questionCount: 6,
              constraint: ExamQuestionConstraint.forPreset('mul_2x1'),
            ),
            ExamSectionConfig(
              id: 'sec_div',
              title: isArabic ? 'رابعاً: القسمة' : 'Part 4: Division',
              category: ExamCategory.division,
              questionCount: 4,
              constraint: ExamQuestionConstraint.forPreset('div_3d_1d'),
            ),
          ],
          layout: const ExamLayoutConfig(
            layoutStyle: ExamLayoutStyle.twoColumn,
            answerBoxStyle: ExamAnswerBoxStyle.box,
            showBorders: true,
          ),
          style: const ExamStyleConfig(
            template: ExamTemplatePreset.professional,
            headerStyle: ExamHeaderStyle.classicBoxed,
            borderStyle: ExamBorderStyle.hairline,
            accentColorValue: 0xFF1F3A5F,
            showScoreBox: true,
          ),
          createdAtIso: nowIso,
          updatedAtIso: nowIso,
        );

      case ExamTemplatePreset.childFriendly:
        return ExamDocumentConfig(
          id: id,
          name: isArabic ? 'ورقة نشاط للأطفال' : 'Child-Friendly Worksheet',
          metadata: ExamMetadata(
            title: isArabic ? 'هيا نلعب مع الأرقام!' : "Let's Practice Numbers!",
            dateIso: dateOnly,
            instructions: isArabic
                ? 'حل المسائل واكتب الإجابة داخل المربع.'
                : 'Solve each problem and write your answer in the box.',
          ),
          sections: [
            ExamSectionConfig(
              id: 'sec_add',
              title: isArabic ? 'مسائل الجمع السهلة' : 'Fun Addition',
              category: ExamCategory.addition,
              questionCount: 8,
              constraint: ExamQuestionConstraint.forPreset('add_1d_1d'),
            ),
            ExamSectionConfig(
              id: 'sec_sub',
              title: isArabic ? 'مسائل الطرح' : 'Subtraction Practice',
              category: ExamCategory.subtraction,
              questionCount: 8,
              constraint: ExamQuestionConstraint.forPreset('sub_1d_1d'),
            ),
          ],
          layout: const ExamLayoutConfig(
            layoutStyle: ExamLayoutStyle.twoColumn,
            fontSizePt: 14.0,
            questionSpacingMm: 10.0,
            answerBoxStyle: ExamAnswerBoxStyle.box,
          ),
          style: const ExamStyleConfig(
            template: ExamTemplatePreset.childFriendly,
            headerStyle: ExamHeaderStyle.centeredBanner,
            borderStyle: ExamBorderStyle.cardBox,
            numberingStyle: ExamNumberingStyle.paren,
            accentColorValue: 0xFF0F766E,
            showScoreBox: true,
          ),
          createdAtIso: nowIso,
          updatedAtIso: nowIso,
        );

      case ExamTemplatePreset.mentalArithmetic:
        return ExamDocumentConfig(
          id: id,
          name: isArabic ? 'صفحة سوروبان عمودية' : 'Mental Arithmetic Columns',
          metadata: ExamMetadata(
            title: isArabic ? 'ورقة الحساب الذهني (سوروبان)' : 'Soroban Mental Arithmetic Sheet',
            dateIso: dateOnly,
            durationMinutes: 10,
            instructions: isArabic
                ? 'احسب كل عمود من الأعلى للأسفل وضع الناتج في الخانة السفلية.'
                : 'Calculate each column top-to-bottom and write the total below.',
          ),
          sections: [
            ExamSectionConfig(
              id: 'sec_soroban_1',
              title: isArabic ? 'أصدقاء الخمسة (5)' : 'Small Friends (5)',
              category: ExamCategory.addition,
              questionCount: 15,
              displayStyle: QuestionDisplayStyle.vertical,
              constraint: ExamQuestionConstraint.forPreset('add_abacus_rules'),
            ),
            ExamSectionConfig(
              id: 'sec_soroban_2',
              title: isArabic ? 'أصدقاء العشرة (10)' : 'Big Friends (10)',
              category: ExamCategory.subtraction,
              questionCount: 15,
              displayStyle: QuestionDisplayStyle.vertical,
              constraint: ExamQuestionConstraint.forPreset('sub_abacus_rules'),
            ),
          ],
          layout: const ExamLayoutConfig(
            layoutStyle: ExamLayoutStyle.mentalStrip,
            gridColumns: 5,
            fontSizePt: 11.0,
            questionSpacingMm: 5.0,
            answerBoxStyle: ExamAnswerBoxStyle.sorobanGrid,
          ),
          style: const ExamStyleConfig(
            template: ExamTemplatePreset.mentalArithmetic,
            headerStyle: ExamHeaderStyle.splitTwoSide,
            borderStyle: ExamBorderStyle.hairline,
            numberingStyle: ExamNumberingStyle.boxed,
            accentColorValue: 0xFF7C2D12,
            showScoreBox: true,
          ),
          createdAtIso: nowIso,
          updatedAtIso: nowIso,
        );

      case ExamTemplatePreset.competition:
        return ExamDocumentConfig(
          id: id,
          name: isArabic ? 'امتحان مسابقة رسمي' : 'Competition Examination',
          metadata: ExamMetadata(
            title: isArabic ? 'بطولة الحساب الذهني السريع' : 'Speed Arithmetic Championship',
            dateIso: dateOnly,
            durationMinutes: 15,
            gradeLevel: isArabic ? 'الفئة المتقدمة' : 'Championship',
            instructions: isArabic
                ? 'ابدأ عند الإشارة فقط. يُحتسب الناتج النهائي الدقيق.'
                : 'Begin only when signaled. Exact final answers only.',
          ),
          sections: [
            ExamSectionConfig(
              id: 'sec_comp_1',
              title: isArabic ? 'الجولة 1: السلاسل' : 'Round 1: Vertical Chains',
              category: ExamCategory.addition,
              questionCount: 15,
              displayStyle: QuestionDisplayStyle.vertical,
              constraint: ExamQuestionConstraint.forPreset('add_multi'),
            ),
            ExamSectionConfig(
              id: 'sec_comp_2',
              title: isArabic ? 'الجولة 2: الضرب' : 'Round 2: Multiplication',
              category: ExamCategory.multiplication,
              questionCount: 15,
              displayStyle: QuestionDisplayStyle.horizontal,
              constraint: ExamQuestionConstraint.forPreset('mul_2x2'),
            ),
            ExamSectionConfig(
              id: 'sec_comp_3',
              title: isArabic ? 'الجولة 3: القسمة' : 'Round 3: Division',
              category: ExamCategory.division,
              questionCount: 15,
              displayStyle: QuestionDisplayStyle.horizontal,
              constraint: ExamQuestionConstraint.forPreset('div_4d_2d'),
            ),
          ],
          layout: const ExamLayoutConfig(
            layoutStyle: ExamLayoutStyle.threeColumn,
            fontSizePt: 10.5,
            questionSpacingMm: 5.0,
            answerBoxStyle: ExamAnswerBoxStyle.box,
          ),
          style: const ExamStyleConfig(
            template: ExamTemplatePreset.competition,
            headerStyle: ExamHeaderStyle.classicBoxed,
            borderStyle: ExamBorderStyle.doubleFrame,
            numberingStyle: ExamNumberingStyle.qPrefix,
            accentColorValue: 0xFF0F172A,
            showScoreBox: true,
          ),
          createdAtIso: nowIso,
          updatedAtIso: nowIso,
        );
    }
  }
}
