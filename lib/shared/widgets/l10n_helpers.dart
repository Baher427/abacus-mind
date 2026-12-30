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
    case 7:
      return l10n.placeMillions;
    case 8:
      return l10n.placeTenMillions;
    default:
      return l10n.placeHundredMillions;
  }
}

String localizedFlashColorName(AppLocalizations l10n, FlashColorPreset preset) {
  switch (preset) {
    case FlashColorPreset.red:
      return l10n.flashColorRed;
    case FlashColorPreset.blue:
      return l10n.flashColorBlue;
    case FlashColorPreset.green:
      return l10n.flashColorGreen;
    case FlashColorPreset.purple:
      return l10n.flashColorPurple;
    case FlashColorPreset.yellow:
      return l10n.flashColorYellow;
    case FlashColorPreset.turquoise:
      return l10n.flashColorTurquoise;
    case FlashColorPreset.charcoal:
      return l10n.flashColorCharcoal;
  }
}

String localizedFlashAnimationName(
  AppLocalizations l10n,
  FlashAnimationStyle style,
) {
  switch (style) {
    case FlashAnimationStyle.fade:
      return l10n.flashAnimFade;
    case FlashAnimationStyle.fadeScale:
      return l10n.flashAnimFadeScale;
    case FlashAnimationStyle.fadeSlide:
      return l10n.flashAnimFadeSlide;
    case FlashAnimationStyle.instant:
      return l10n.flashAnimInstant;
  }
}

String localizedFlashSoundName(
  AppLocalizations l10n,
  FlashSoundProfile profile,
) {
  switch (profile) {
    case FlashSoundProfile.woodTick:
      return l10n.flashSoundWood;
    case FlashSoundProfile.digitalBeep:
      return l10n.flashSoundBeep;
    case FlashSoundProfile.metronomeClick:
      return l10n.flashSoundClick;
    case FlashSoundProfile.zenMarimba:
      return l10n.flashSoundMarimba;
    case FlashSoundProfile.silent:
      return l10n.flashSoundSilent;
  }
}

String localizedStickerCategoryName(
  AppLocalizations l10n,
  StickerCategory category,
) {
  switch (category) {
    case StickerCategory.cartoonAnime:
      return l10n.stickerCatCartoonAnime;
    case StickerCategory.study:
      return l10n.stickerCatStudy;
    case StickerCategory.motivation:
      return l10n.stickerCatMotivation;
    case StickerCategory.animals:
      return l10n.stickerCatAnimals;
    case StickerCategory.nature:
      return l10n.stickerCatNature;
    case StickerCategory.sweets:
      return l10n.stickerCatSweets;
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
