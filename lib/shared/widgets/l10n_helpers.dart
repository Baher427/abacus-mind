import '../../core/engine/soroban_board.dart';
import '../../core/engine/soroban_problem_generator.dart';
import '../../core/engine/soroban_rule_engine.dart';
import '../../core/theme/bead_shape.dart';
import '../../core/theme/stickers_catalog.dart';
import '../../l10n/app_localizations.dart';

/// Clean localization helpers mapping enums to active ARB strings.
String localizedBeadShapeName(AppLocalizations l10n, BeadShape shape) {
  switch (shape) {
    case BeadShape.biconical:
      return l10n.shapeBiconical;
    case BeadShape.roundedWood:
      return l10n.shapeRoundedWood;
    case BeadShape.kidsMontessori:
      return l10n.shapeKidsMontessori;
    case BeadShape.glassCrystal:
      return l10n.shapeGlassCrystal;
    case BeadShape.modernCeramic:
      return l10n.shapeModernCeramic;
  }
}

String localizedOperationName(AppLocalizations l10n, SorobanOperation op) {
  switch (op) {
    case SorobanOperation.addition:
      return l10n.opAddition;
    case SorobanOperation.subtraction:
      return l10n.opSubtraction;
    case SorobanOperation.verticalChain:
      return l10n.opVerticalChain;
    case SorobanOperation.multiplication1Digit:
      return l10n.opMult1;
    case SorobanOperation.multiplication2Digit:
      return l10n.opMult2;
    case SorobanOperation.division:
      return l10n.opDivision;
    case SorobanOperation.mixed:
      return l10n.opMixed;
  }
}

String localizedDifficultyName(AppLocalizations l10n, Difficulty diff) {
  switch (diff) {
    case Difficulty.easy:
      return l10n.easy;
    case Difficulty.medium:
      return l10n.medium;
    case Difficulty.hard:
      return l10n.hard;
  }
}

String languageDisplayName(String code) {
  switch (code) {
    case 'ar':
      return 'العربية';
    case 'fr':
      return 'Français';
    case 'de':
      return 'Deutsch';
    default:
      return 'English';
  }
}

String localizedRuleModeName(AppLocalizations l10n, SorobanRuleMode mode) {
  switch (mode) {
    case SorobanRuleMode.directOnly:
      return l10n.ruleDirectOnly;
    case SorobanRuleMode.smallFriends5:
      return l10n.ruleSmallFriends;
    case SorobanRuleMode.bigFriends10:
      return l10n.ruleBigFriends;
    case SorobanRuleMode.allRules:
      return l10n.ruleAllRules;
  }
}

String localizedPlaceDigitsLabel(AppLocalizations l10n, int digits) {
  switch (digits) {
    case 1:
      return l10n.placeOnes;
    case 2:
      return l10n.placeTens;
    case 3:
      return l10n.placeHundreds;
    case 4:
      return l10n.placeThousands;
    case 5:
      return l10n.placeTenThousands;
    case 6:
      return l10n.placeHundredThousands;
    default:
      return l10n.placeMillions;
  }
}

String localizedFlashColorName(AppLocalizations l10n, FlashColorPreset preset) {
  switch (preset) {
    case FlashColorPreset.neonGreen:
      return l10n.colorNeonGreen;
    case FlashColorPreset.crispWhite:
      return l10n.colorCrispWhite;
    case FlashColorPreset.warmGold:
      return l10n.colorWarmGold;
  }
}

String localizedStickerCategoryName(
  AppLocalizations l10n,
  StickerCategory category,
) {
  switch (category) {
    case StickerCategory.heroesCartoon:
      return l10n.stickerCatHeroesCartoon;
    case StickerCategory.motivation:
      return l10n.stickerCatMotivation;
    case StickerCategory.mathBrain:
      return l10n.stickerCatMathBrain;
    case StickerCategory.animals:
      return l10n.stickerCatAnimals;
    case StickerCategory.nature:
      return l10n.stickerCatNature;
    case StickerCategory.space:
      return l10n.stickerCatSpace;
    case StickerCategory.sweets:
      return l10n.stickerCatSweets;
    case StickerCategory.japanese:
      return l10n.stickerCatJapanese;
    case StickerCategory.sportsAwards:
      return l10n.stickerCatAwards;
  }
}

String localizedStickerPlacementName(
  AppLocalizations l10n,
  StickerPlacement placement,
) {
  switch (placement) {
    case StickerPlacement.backingCenter:
      return l10n.placementCenter;
    case StickerPlacement.frameCorners:
      return l10n.placementCorners;
    case StickerPlacement.beadAccent:
      return l10n.placementAccent;
    case StickerPlacement.hidden:
      return l10n.placementHidden;
  }
}
