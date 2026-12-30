import '../../core/exam/exam_models.dart';
import '../../core/exam/exam_pdf_builder.dart';
import '../../l10n/app_localizations.dart';

String examCategoryLabel(AppLocalizations l10n, ExamCategory c) => switch (c) {
      ExamCategory.addition => l10n.examCatAddition,
      ExamCategory.subtraction => l10n.examCatSubtraction,
      ExamCategory.multiplication => l10n.examCatMultiplication,
      ExamCategory.division => l10n.examCatDivision,
      ExamCategory.mixed => l10n.examCatMixed,
    };

String examTemplateLabel(AppLocalizations l10n, ExamTemplatePreset t) =>
    switch (t) {
      ExamTemplatePreset.minimal => l10n.examTemplateMinimal,
      ExamTemplatePreset.professional => l10n.examTemplateProfessional,
      ExamTemplatePreset.childFriendly => l10n.examTemplateChildFriendly,
      ExamTemplatePreset.mentalArithmetic => l10n.examTemplateMental,
      ExamTemplatePreset.competition => l10n.examTemplateCompetition,
    };

String examAnswerBoxLabel(ExamAnswerBoxStyle s, bool isArabic) => switch (s) {
      ExamAnswerBoxStyle.line => isArabic ? 'خط' : 'Line',
      ExamAnswerBoxStyle.box => isArabic ? 'مربع' : 'Box',
      ExamAnswerBoxStyle.sorobanGrid => isArabic ? 'مربع مظلّل' : 'Shaded Box',
      ExamAnswerBoxStyle.none => isArabic ? 'بدون' : 'None',
    };

String examHeaderStyleLabel(ExamHeaderStyle s, bool isArabic) => switch (s) {
      ExamHeaderStyle.classicBoxed => isArabic ? 'إطار كلاسيكي' : 'Classic Box',
      ExamHeaderStyle.splitTwoSide => isArabic ? 'مقسّم جانبين' : 'Split Sides',
      ExamHeaderStyle.centeredBanner => isArabic ? 'شريط وسطي' : 'Centered Banner',
      ExamHeaderStyle.compactStrip => isArabic ? 'بسيط' : 'Compact',
    };

String examBorderStyleLabel(ExamBorderStyle s, bool isArabic) => switch (s) {
      ExamBorderStyle.none => isArabic ? 'بدون حدود' : 'No Borders',
      ExamBorderStyle.hairline => isArabic ? 'خط رفيع' : 'Hairline',
      ExamBorderStyle.cardBox => isArabic ? 'بطاقة دائرية' : 'Rounded Card',
      ExamBorderStyle.doubleFrame => isArabic ? 'إطار مزدوج' : 'Double Frame',
    };

String examNumberingStyleLabel(
  ExamNumberingStyle s,
  ExamNumeralStyle numStyle,
) =>
    switch (s) {
      ExamNumberingStyle.dot =>
        numStyle == ExamNumeralStyle.arabicIndic ? '١.' : '1.',
      ExamNumberingStyle.paren =>
        numStyle == ExamNumeralStyle.arabicIndic ? '(١)' : '(1)',
      ExamNumberingStyle.qPrefix =>
        numStyle == ExamNumeralStyle.arabicIndic ? 'س١' : 'Q1',
      ExamNumberingStyle.boxed =>
        numStyle == ExamNumeralStyle.arabicIndic ? '[١]' : '[1]',
    };

String examLogoPlacementLabel(ExamLogoPlacement p, bool isArabic) => switch (p) {
      ExamLogoPlacement.none => isArabic ? 'بدون شعار' : 'None',
      ExamLogoPlacement.topRight => isArabic ? 'أعلى اليمين' : 'Top Right',
      ExamLogoPlacement.topLeft => isArabic ? 'أعلى اليسار' : 'Top Left',
      ExamLogoPlacement.center => isArabic ? 'وسط الأعلى' : 'Center',
    };

String examPresetLabel(String presetId, bool isArabic) {
  final map = isArabic ? _presetsAr : _presetsEn;
  return map[presetId] ?? presetId;
}

const _presetsEn = <String, String>{
  'add_1d_1d': '1-digit + 1-digit',
  'add_1d_2d': '1-digit + 2-digit',
  'add_2d_2d': '2-digit + 2-digit',
  'add_2d_3d': '2-digit + 3-digit',
  'add_3d_3d': '3-digit + 3-digit',
  'add_multi': 'Multi-number vertical',
  'add_abacus_rules': 'Abacus rule-based',
  'add_custom_range': 'Custom range',
  'sub_1d_1d': '1-digit subtraction',
  'sub_2d_2d': '2-digit subtraction',
  'sub_3d_2d': '2-digit from 3-digit',
  'sub_3d_3d': '3-digit subtraction',
  'sub_multi': 'Multi-step subtraction',
  'sub_abacus_rules': 'Abacus rule-based',
  'sub_custom_range': 'Custom range',
  'mul_1x1': '1-digit × 1-digit',
  'mul_1x2': '1-digit × 2-digit',
  'mul_2x1': '2-digit × 1-digit',
  'mul_2x2': '2-digit × 2-digit',
  'mul_3x1': '3-digit × 1-digit',
  'mul_3x2': '3-digit × 2-digit',
  'mul_custom': 'Custom range',
  'div_2d_1d': '2-digit ÷ 1-digit',
  'div_3d_1d': '3-digit ÷ 1-digit',
  'div_3d_2d': '3-digit ÷ 2-digit',
  'div_4d_2d': '4-digit ÷ 2-digit',
  'div_decimal': 'Decimal division',
  'div_custom': 'Custom range',
  'mix_all': 'Mixed operations',
};

const _presetsAr = <String, String>{
  'add_1d_1d': 'رقم + رقم',
  'add_1d_2d': 'رقم + رقمين',
  'add_2d_2d': 'رقمين + رقمين',
  'add_2d_3d': 'رقمين + 3 أرقام',
  'add_3d_3d': '3 أرقام + 3 أرقام',
  'add_multi': 'جمع متعدد الأرقام (عمودي)',
  'add_abacus_rules': 'قواعد السوروبان',
  'add_custom_range': 'نطاق مخصص',
  'sub_1d_1d': 'طرح رقم واحد',
  'sub_2d_2d': 'طرح رقمين',
  'sub_3d_2d': 'طرح رقمين من 3 أرقام',
  'sub_3d_3d': 'طرح 3 أرقام',
  'sub_multi': 'طرح متعدد الخطوات',
  'sub_abacus_rules': 'قواعد السوروبان',
  'sub_custom_range': 'نطاق مخصص',
  'mul_1x1': 'رقم × رقم',
  'mul_1x2': 'رقم × رقمين',
  'mul_2x1': 'رقمين × رقم',
  'mul_2x2': 'رقمين × رقمين',
  'mul_3x1': '3 أرقام × رقم',
  'mul_3x2': '3 أرقام × رقمين',
  'mul_custom': 'نطاق مخصص',
  'div_2d_1d': 'رقمين ÷ رقم',
  'div_3d_1d': '3 أرقام ÷ رقم',
  'div_3d_2d': '3 أرقام ÷ رقمين',
  'div_4d_2d': '4 أرقام ÷ رقمين',
  'div_decimal': 'قسمة عشرية',
  'div_custom': 'نطاق مخصص',
  'mix_all': 'عمليات مختلطة',
};

String examLayoutLabel(AppLocalizations l10n, ExamLayoutStyle s) => switch (s) {
      ExamLayoutStyle.singleColumn => l10n.examLayoutSingle,
      ExamLayoutStyle.twoColumn => l10n.examLayoutTwo,
      ExamLayoutStyle.threeColumn => l10n.examLayoutThree,
      ExamLayoutStyle.grid => l10n.examLayoutGrid,
      ExamLayoutStyle.mentalStrip => l10n.examLayoutMental,
      ExamLayoutStyle.mixed => l10n.examLayoutMixed,
    };

String examDisplayStyleLabel(AppLocalizations l10n, QuestionDisplayStyle d) =>
    switch (d) {
      QuestionDisplayStyle.inherit => l10n.examDisplayInherit,
      QuestionDisplayStyle.vertical => l10n.examDisplayVertical,
      QuestionDisplayStyle.horizontal => l10n.examDisplayHorizontal,
    };

String examPlacementLabel(AppLocalizations l10n, SectionColumnPlacement p) =>
    switch (p) {
      SectionColumnPlacement.autoFlow => l10n.examPlacementAuto,
      SectionColumnPlacement.newColumn => l10n.examPlacementNewCol,
      SectionColumnPlacement.fullWidth => l10n.examPlacementFullWidth,
      SectionColumnPlacement.newPage => l10n.examPlacementNewPage,
    };

String examValidationMessage(String code, bool isArabic) {
  final map = isArabic
      ? const {
          'mixed_empty': 'اختر عملية واحدة على الأقل في القسم المختلط.',
          'min_gt_max_first': 'الحد الأدنى للأول أكبر من الحد الأقصى.',
          'min_gt_max_second': 'الحد الأدنى للثاني أكبر من الحد الأقصى.',
          'negative_bounds': 'لا يمكن إدخال حدود سالبة.',
          'divisor_zero': 'لا يمكن أن يكون المقسوم عليه صفراً.',
          'remainder_divisor_too_small': 'القسمة تتطلب مقسوماً عليه ≥ 2.',
          'dividend_lt_divisor': 'أقصى مقسوم أصغر من أدنى مقسوم عليه.',
          'impossible_no_carry': 'لا يمكن توليد جمع بدون حمل ضمن هذا النطاق.',
          'impossible_require_carry': 'هذا النطاق صغير جداً لإحداث حمل بالجمع.',
          'impossible_require_borrow': 'الاستلاف يحتاج أعداداً من رقمين فأكثر.',
          'impossible_non_negative_sub': 'أكبر مطروح منه أصغر من أصغر مطروح.',
        }
      : const {
          'mixed_empty': 'Select at least one operation for Mixed section.',
          'min_gt_max_first': 'First minimum is greater than maximum.',
          'min_gt_max_second': 'Second minimum is greater than maximum.',
          'negative_bounds': 'Negative bounds are not allowed.',
          'divisor_zero': 'Divisor cannot be zero.',
          'remainder_divisor_too_small': 'Division needs divisor >= 2.',
          'dividend_lt_divisor': 'Max dividend is smaller than min divisor.',
          'impossible_no_carry': 'No-carry addition is impossible in this range.',
          'impossible_require_carry': 'Range is too small to require a carry.',
          'impossible_require_borrow': 'Borrowing requires 2+ digit numbers.',
          'impossible_non_negative_sub': 'Max minuend is below min subtrahend.',
        };
  return map[code] ?? code;
}

ExamPdfLabels buildPdfLabels(
  AppLocalizations l10n,
  ExamSheetLanguage sheetLang,
) {
  return ExamPdfLabels.forSheetLanguage(sheetLang);
}
