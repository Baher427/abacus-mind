// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Abacus Mind';

  @override
  String get appSubtitle => 'Soroban • Offline Japanese Abacus';

  @override
  String get noAdsBadge => 'No Ads';

  @override
  String get playAndLearn => 'Play & Learn';

  @override
  String get customizeAndProgress => 'Customize & Progress';

  @override
  String statSolved(int count) {
    return '$count solved';
  }

  @override
  String statLessons(int done, int total) {
    return '$done/$total lessons';
  }

  @override
  String statBadges(int done, int total) {
    return '$done/$total badges';
  }

  @override
  String get freeMode => 'Free Mode';

  @override
  String get freeModeSubtitle =>
      '13-rod landscape sandbox, target practice & step solver';

  @override
  String get tutorial => 'Tutorial';

  @override
  String tutorialSubtitle(int done, int total) {
    return '7 interactive modules ($done / $total completed)';
  }

  @override
  String get challengeMode => 'Challenge Mode';

  @override
  String get challengeModeSubtitle =>
      'Vertical stacked sprints (up to 15 rows) & custom runs';

  @override
  String get relaxMode => 'Relax Mode';

  @override
  String get relaxModeSubtitle =>
      'Calm, untimed problems with gentle step hints';

  @override
  String get themes => 'Themes & Beads';

  @override
  String get badges => 'Badges';

  @override
  String badgesUnlocked(int done, int total) {
    return '$done / $total unlocked';
  }

  @override
  String get settings => 'Settings';

  @override
  String get guideAndInfo => 'Guide & Info';

  @override
  String get guideSubtitle => 'Complements & help';

  @override
  String get done => 'Done';

  @override
  String get active => 'Active';

  @override
  String get apply => 'Apply';

  @override
  String get cancel => 'Cancel';

  @override
  String get reset => 'Reset';

  @override
  String get clear => 'Clear';

  @override
  String get zero => '0';

  @override
  String get skip => 'Skip';

  @override
  String get hint => 'Hint';

  @override
  String get showHint => 'Show Hint';

  @override
  String get hideHint => 'Hide Hint';

  @override
  String get nextStep => 'Next Step';

  @override
  String get prev => 'Prev';

  @override
  String get finishModule => 'Finish Module';

  @override
  String get correctWellDone => 'Correct! Well done.';

  @override
  String get target => 'Target';

  @override
  String get exitTarget => 'Exit';

  @override
  String get currentValue => 'CURRENT VALUE';

  @override
  String get targetValue => 'TARGET VALUE';

  @override
  String yourBoard(String value) {
    return 'Board: $value';
  }

  @override
  String rodsLabel(int count) {
    return '$count rods';
  }

  @override
  String get chooseRods => 'Choose Rod Count';

  @override
  String get solver => 'Solver';

  @override
  String get solverTitle => 'Step-by-Step Soroban Solver';

  @override
  String get solverSubtitle =>
      'Walk through left-to-right bead moves with 5-complement and 10-complement explanations.';

  @override
  String get addPlus => 'Add (+)';

  @override
  String get subtractMinus => 'Subtract (−)';

  @override
  String get firstNumber => 'First number';

  @override
  String get secondNumber => 'Second number';

  @override
  String get startWalkthrough => 'Start Walkthrough';

  @override
  String get flipSide => 'Flip question side';

  @override
  String get rowHighlight => 'Row focus';

  @override
  String get rowCountLabel => 'Rows';

  @override
  String rowsShort(int count) {
    return '$count rows';
  }

  @override
  String questionProgress(int current, int total) {
    return 'Q $current/$total';
  }

  @override
  String solvedCount(int count) {
    return 'Solved: $count';
  }

  @override
  String streakCount(int count) {
    return 'Streak $count';
  }

  @override
  String get standardTab => 'Standard (10 Q)';

  @override
  String get customTab => 'Custom';

  @override
  String get operations => 'Operations';

  @override
  String get difficulty => 'Difficulty';

  @override
  String get easy => 'Easy';

  @override
  String get medium => 'Medium';

  @override
  String get hard => 'Hard';

  @override
  String get numQuestions => 'Number of Questions';

  @override
  String get verticalRows => 'Vertical Column Rows';

  @override
  String get startCustomChallenge => 'Start Custom Challenge';

  @override
  String get challengeComplete => 'Challenge Complete';

  @override
  String get newBestRecord => 'New Best Record!';

  @override
  String get score => 'Score';

  @override
  String get accuracy => 'Accuracy';

  @override
  String get skipped => 'Skipped';

  @override
  String get time => 'Time';

  @override
  String get playAgain => 'Play Again';

  @override
  String get bestNone => 'Best: —';

  @override
  String get beadShape => 'Bead Shape';

  @override
  String get shapeBiconical => 'Classic Wood';

  @override
  String get shapeRoundedWood => 'Smooth Round';

  @override
  String get shapeKidsMontessori => 'Kids Colorful';

  @override
  String get shapeModernCeramic => 'Modern Ceramic';

  @override
  String get shapeGlassCrystal => 'Crystal Glass';

  @override
  String get sectionWood => 'Wood (7)';

  @override
  String get sectionGlass => 'Glass (7)';

  @override
  String get sectionCeramic => 'Ceramic (7)';

  @override
  String get language => 'Language';

  @override
  String get questionSideTitle => 'Question Column Side';

  @override
  String get questionSideRight => 'Right';

  @override
  String get questionSideLeft => 'Left';

  @override
  String get rowHighlightTitle => 'Row Highlight Tracker';

  @override
  String get rowHighlightSubtitle =>
      'Highlight the active number row while reading long columns';

  @override
  String get soundTitle => 'Wooden Bead Click Sound';

  @override
  String get soundSubtitle => 'Low-latency boxwood click & sweep audio';

  @override
  String get hapticsTitle => 'Haptic Feedback';

  @override
  String get hapticsSubtitle => 'Tactile vibration for crisp bead snaps';

  @override
  String get readoutTitle => 'Show Numeric Readout';

  @override
  String get readoutSubtitle => 'Display digit labels and live total value';

  @override
  String get placeValuesTitle => 'Show Place-Value Labels';

  @override
  String get placeValuesSubtitle => 'Show 1, 10, 100, 1K labels above rods';

  @override
  String get defaultRodsTitle => 'Default Free Mode Rods';

  @override
  String get defaultRodsSubtitle =>
      'Choose how many columns appear initially (up to 13).';

  @override
  String get resetProgressTitle => 'Reset All Progress';

  @override
  String get resetProgressSubtitle =>
      'Clears lessons, records, badges, and stats';

  @override
  String get resetDialogBody =>
      'This clears completed tutorials, challenge records, badges, and statistics. Your theme, language, and preferences stay intact.';

  @override
  String get progressResetDone => 'Progress reset cleanly.';

  @override
  String get opAddition => 'Addition';

  @override
  String get opSubtraction => 'Subtraction';

  @override
  String get opVerticalChain => 'Vertical Column';

  @override
  String get opMult1 => '1-Digit Mult';

  @override
  String get opMult2 => '2-Digit Mult';

  @override
  String get opDivision => 'Division';

  @override
  String get opMixed => 'Mixed';

  @override
  String badgeUnlockedBanner(String title) {
    return 'Badge unlocked: $title';
  }

  @override
  String get allTab => 'All';

  @override
  String get learningTab => 'Learning';

  @override
  String get practiceTab => 'Practice';

  @override
  String get masteryTab => 'Mastery';

  @override
  String get collectionTab => 'Collection';

  @override
  String get yourLearningProgress => 'Your Learning Progress';

  @override
  String stepsProgress(int done, int total) {
    return '$done / $total steps';
  }

  @override
  String get guideAboutTitle => 'About Japanese Soroban';

  @override
  String get guideAboutBody =>
      'A modern Japanese soroban uses a 1:4 bead layout on each vertical rod. The upper (heaven) bead equals 5 when pulled down to the reckoning beam. Each of the 4 lower (earth) beads equals 1 when pushed up. Unit dots mark ones, thousands, millions, and billions.';

  @override
  String get guideSmallFriends => 'Small Friends (5-Complements)';

  @override
  String get guideBigFriends => 'Big Friends (10-Complements)';

  @override
  String get guideOfflineTitle => '100% Offline & Private';

  @override
  String get guideOfflineBody =>
      'No ads, no analytics, no internet permission. All lessons, records, themes, and badges stay locally on your device.';

  @override
  String get boardControlsHint =>
      'Tap or flick beads • Floating 0 appears when > 0';

  @override
  String goalChip(String value) {
    return 'Goal: $value';
  }

  @override
  String stepHeader(int current, int total) {
    return 'STEP $current OF $total';
  }

  @override
  String get checkAnswer => 'Check';

  @override
  String get tryAgain => 'Check your beads';

  @override
  String get confirmAnswerTitle => 'Confirm Answer Button';

  @override
  String get confirmAnswerSubtitle =>
      'Tap ✓ to submit instead of accidental auto-skip';

  @override
  String get livePreviewHint => 'Slide beads here to test feel & colors';

  @override
  String get navHome => 'Home';

  @override
  String get navFlash => 'Flash';

  @override
  String get navExams => 'Exams';

  @override
  String get navBadges => 'Badges';

  @override
  String get navSettings => 'Settings';

  @override
  String get settingsSectionAppearance => 'Appearance';

  @override
  String get settingsSectionPractice => 'Practice & Soroban';

  @override
  String get settingsSectionAudio => 'Audio & Haptics';

  @override
  String get settingsSectionGuide => 'Guide & Data';

  @override
  String get uiFontSizeTitle => 'Interface Text Size';

  @override
  String get uiFontSizeSubtitle =>
      'Scale menus and labels for comfortable reading';

  @override
  String get fontSmall => 'Small';

  @override
  String get fontNormal => 'Normal';

  @override
  String get fontLarge => 'Large';

  @override
  String get fontXLarge => 'XL';

  @override
  String get themesSubtitle => 'Wood, glass & ceramic styles + bead shapes';

  @override
  String get progressSummaryTitle => 'Progress Summary';

  @override
  String get bestFlashStreakLabel => 'Best Flash';

  @override
  String get lessonsShortLabel => 'Lessons';

  @override
  String get solvedShortLabel => 'Solved';

  @override
  String get flashTitle => 'Flash Anzan';

  @override
  String get flashSubtitle => 'Mental abacus speed flashes with exact timing';

  @override
  String get flashPresets => 'Presets';

  @override
  String get presetBeginner => 'Beginner';

  @override
  String get presetIntermediate => 'Intermediate';

  @override
  String get presetPro => 'Pro';

  @override
  String get presetMaster => 'Master';

  @override
  String get digitsLabel => 'Digits';

  @override
  String get digitsFixed => 'Fixed';

  @override
  String get digitsMixed => 'Mixed up to';

  @override
  String get placeOnes => 'Ones (1)';

  @override
  String get placeTens => 'Tens (2)';

  @override
  String get placeHundreds => 'Hundreds (3)';

  @override
  String get placeThousands => 'Thousands (4)';

  @override
  String get placeTenThousands => '10K (5)';

  @override
  String get placeHundredThousands => '100K (6)';

  @override
  String get ruleModeLabel => 'Calculation Rule';

  @override
  String get ruleDirectOnly => 'Direct Only';

  @override
  String get ruleSmallFriends => 'Small Friends (5)';

  @override
  String get ruleBigFriends => 'Big Friends (10)';

  @override
  String get ruleAllRules => 'All Rules';

  @override
  String get selectFriends => 'Select Friends';

  @override
  String get combo510Label => 'Include 5+10 Combo';

  @override
  String get opAddOnly => 'Add (+)';

  @override
  String get opAddSub => 'Add & Sub (+/−)';

  @override
  String get flashCountLabel => 'Numbers per Flash';

  @override
  String get flashSpeedLabel => 'Flash Speed';

  @override
  String flashSpeedValue(String seconds) {
    return '${seconds}s';
  }

  @override
  String get sessionTypeLabel => 'Session Type';

  @override
  String get sessionEndless => 'Endless';

  @override
  String get sessionFixed => 'Fixed Set';

  @override
  String get flashInputLabel => 'Answer Input';

  @override
  String get inputKeypad => 'Keypad';

  @override
  String get inputSoroban => 'Soroban';

  @override
  String get flashColorLabel => 'Number Color';

  @override
  String get colorNeonGreen => 'Neon Green';

  @override
  String get colorCrispWhite => 'White';

  @override
  String get colorWarmGold => 'Gold';

  @override
  String get antiConfusionTitle => 'Anti-Confusion Gap';

  @override
  String get antiConfusionSubtitle =>
      'Blank gap & tint pulse on repeated numbers';

  @override
  String get flashTickTitle => 'Wooden Tick Sound';

  @override
  String get flashTickSubtitle => 'Low-latency tick on every flashed number';

  @override
  String get startFlash => 'Start Flash Anzan';

  @override
  String get enterYourAnswer => 'Enter your answer';

  @override
  String get sequenceReview => 'Sequence Review';

  @override
  String get replaySlower => 'Replay Slower';

  @override
  String get nextFlash => 'Next Flash';

  @override
  String correctAnswerIs(String value) {
    return 'Answer: $value';
  }

  @override
  String yourAnswerIs(String value) {
    return 'You entered: $value';
  }

  @override
  String get flashSessionSummary => 'Session Complete';

  @override
  String get timerModeLabel => 'Timer Mode';

  @override
  String get timerOpen => 'Open Timer';

  @override
  String get timerPerQuestion => 'Per Question';

  @override
  String secondsShort(int sec) {
    return '${sec}s';
  }

  @override
  String get relaxConfigTitle => 'Relax Drill Settings';

  @override
  String get configRulesLabel => 'Rules & Digits';

  @override
  String get timeUp => 'Time\'s Up!';

  @override
  String flashRunningTotal(String value) {
    return 'Total: $value';
  }

  @override
  String get startReady => 'Ready...';

  @override
  String get placeMillions => 'Millions (7)';

  @override
  String get placeTenMillions => 'Ten Millions (8)';

  @override
  String get placeHundredMillions => 'Hundred Millions (9)';

  @override
  String get addFriendsLabel => 'Add (+)';

  @override
  String get subFriendsLabel => 'Subtract (−)';

  @override
  String get selectAll => 'All';

  @override
  String get sectionWood10 => 'Wood (10)';

  @override
  String get sectionGlass10 => 'Glass (10)';

  @override
  String get sectionCeramic10 => 'Ceramic (10)';

  @override
  String get sectionStickers => 'Stickers (450)';

  @override
  String get sectionStudio => 'Custom Studio';

  @override
  String get stickerNone => 'None';

  @override
  String get stickerPlacement => 'Sticker Placement';

  @override
  String get placementCenter => 'Center';

  @override
  String get placementCorners => 'Corners';

  @override
  String get placementAccent => 'Corner Badge';

  @override
  String get placementHidden => 'Hidden';

  @override
  String get stickerOpacity => 'Sticker Opacity';

  @override
  String get stickerCatAnimals => 'Animals';

  @override
  String get stickerCatNature => 'Nature';

  @override
  String get stickerCatSpace => 'Space';

  @override
  String get stickerCatSweets => 'Sweets & Fruit';

  @override
  String get stickerCatJapanese => 'Japanese';

  @override
  String get stickerCatAwards => 'Awards';

  @override
  String get studioTitle => 'Custom Abacus Studio';

  @override
  String get studioDesignName => 'Design Name';

  @override
  String get studioMaterialBase => 'Material Base';

  @override
  String get studioSaveDesign => 'Save & Apply Design';

  @override
  String get studioSavedDesigns => 'Saved Custom Designs';

  @override
  String get studioNoDesigns => 'No custom designs saved yet.';

  @override
  String get studioNewDesign => 'New Design';

  @override
  String get studioFrameOuter => 'Outer Frame';

  @override
  String get studioFrameInner => 'Inner Frame';

  @override
  String get studioBackingTop => 'Backing Top';

  @override
  String get studioBackingBottom => 'Backing Bottom';

  @override
  String get studioBeam => 'Beam';

  @override
  String get studioRods => 'Rods';

  @override
  String get studioHeavenInactive => 'Heaven (5) Off';

  @override
  String get studioEarthInactive => 'Earth (1) Off';

  @override
  String get studioHeavenActive => 'Heaven (5) On';

  @override
  String get studioEarthActive => 'Earth (1) On';

  @override
  String get studioTouchHighlight => 'Touch Color';

  @override
  String get studioDarkMode => 'Dark UI Surface';

  @override
  String get studioSavedToast => 'Custom design saved & applied!';

  @override
  String get lessonLocked => 'Complete previous lesson to unlock';

  @override
  String get lessonStageDemo => 'Watch & Learn';

  @override
  String get lessonStagePractice => 'Practice Drill';

  @override
  String lessonStartPractice(int count) {
    return 'Start Practice ($count Q)';
  }

  @override
  String get lessonQuestionsPerDrill => 'Questions per Lesson';

  @override
  String get lessonPlay => 'Play';

  @override
  String get lessonPause => 'Pause';

  @override
  String get lessonReplay => 'Replay';

  @override
  String get lessonSlowMode => 'Slow 0.5×';

  @override
  String get lessonCompleteTitle => 'Lesson Complete!';

  @override
  String get lessonNextUnlocked => 'Next lesson unlocked';

  @override
  String lessonResumeNote(int done, int total) {
    return 'Resume ($done/$total)';
  }

  @override
  String get lessonFormulaLabel => 'Rule';

  @override
  String get curriculumTitle => '110 Interactive Lessons';

  @override
  String get curriculumChapters => '12 Chapters • Sequential Path';

  @override
  String tutorialSubtitle110(int done, int total) {
    return '12 chapters • 110 animated lessons ($done/$total)';
  }

  @override
  String get stickerCatAll => 'All / Mixed';

  @override
  String get stickerCatHeroes => 'Heroes';

  @override
  String get stickerCatCartoon => 'Cartoon';

  @override
  String get stickerCatMathBrain => 'Math & Brain';

  @override
  String get studioLayers => 'Layers';

  @override
  String get studioColorWheel => 'Color Wheel';

  @override
  String get studioRgbHex => 'RGB / HEX';

  @override
  String get studioPalette => 'Palette';

  @override
  String get studioUndo => 'Undo';

  @override
  String get studioRedo => 'Redo';

  @override
  String get studioTransform => 'Transform';

  @override
  String get stickerCatHeroesCartoon => 'Heroes & Cartoon';

  @override
  String get stickerCatMotivation => 'Motivation';

  @override
  String get studioToggleOrientation => 'Switch Portrait / Landscape';

  @override
  String get directAddOnlyCeilingNote =>
      'Direct-Only without subtraction supports at most 5 fixed-digit rows per rod mathematically. Enable Subtraction or reduce rows to 5.';

  @override
  String get enableSubtractionAction => 'Enable Subtraction';

  @override
  String get clampToFiveRowsAction => 'Set 5 rows';

  @override
  String get appThemeModeTitle => 'App Theme Mode';

  @override
  String get themeModeLight => 'Light';

  @override
  String get themeModeDark => 'Dark';

  @override
  String get themeModeSystem => 'System';

  @override
  String get appAccentColorTitle => 'App Accent Color';

  @override
  String get settingsSectionLanguage => 'Language';

  @override
  String get languageSeparateNote =>
      'Changing language never resets your theme or abacus colors.';

  @override
  String get beadVolumeLabel => 'Bead Sound Volume';

  @override
  String get flashVolumeLabel => 'Flash Sound Volume';

  @override
  String get hapticIntensityLabel => 'Vibration Intensity';

  @override
  String get hapticsUnsupportedNote =>
      'Vibration motor not available on this device.';

  @override
  String get hapticsDurationFallbackNote =>
      'This device supports step-duration haptics (no amplitude control).';

  @override
  String get previewAction => 'Preview';

  @override
  String get exitDialogTitle => 'Exit Abacus Mind?';

  @override
  String get exitDialogBody => 'Are you sure you want to close the app?';

  @override
  String get exitAppAction => 'Exit';

  @override
  String get controlMaintenanceTitle => 'Maintenance in Progress';

  @override
  String get controlForceUpdateTitle => 'Update Required';

  @override
  String get controlOptionalUpdateTitle => 'Update Available';

  @override
  String get controlOfflineTitle => 'Internet Check Required';

  @override
  String controlOfflineBody(int days) {
    return 'To keep your version and security settings verified, please connect to the internet at least once every $days days, then tap Retry.';
  }

  @override
  String get controlTamperTitle => 'Unverified App Copy';

  @override
  String get controlTamperBody =>
      'This copy\'s digital signature has been modified. Please install only the official release.';

  @override
  String get controlUpdateNow => 'Update Now';

  @override
  String get controlLater => 'Later';

  @override
  String get controlRetry => 'Retry';

  @override
  String get controlChecking => 'Checking...';

  @override
  String get controlOfficialDownload => 'Get Official Release';

  @override
  String get flashColorRed => 'Red';

  @override
  String get flashColorBlue => 'Blue';

  @override
  String get flashColorGreen => 'Green';

  @override
  String get flashColorPurple => 'Purple';

  @override
  String get flashColorYellow => 'Yellow';

  @override
  String get flashColorTurquoise => 'Turquoise';

  @override
  String get flashColorCharcoal => 'Charcoal';

  @override
  String get flashAnimationLabel => 'Number Animation';

  @override
  String get flashAnimFade => 'Smooth Fade';

  @override
  String get flashAnimFadeScale => 'Fade + Scale';

  @override
  String get flashAnimFadeSlide => 'Fade + Slide';

  @override
  String get flashAnimInstant => 'Instant (No Animation)';

  @override
  String get flashSoundProfileLabel => 'Flash Sound Style';

  @override
  String get flashSoundWood => 'Classic Wood Tick';

  @override
  String get flashSoundBeep => 'Digital Beep';

  @override
  String get flashSoundClick => 'Metronome Click';

  @override
  String get flashSoundMarimba => 'Zen Marimba Bell';

  @override
  String get flashSoundSilent => 'Silent';

  @override
  String get flashCueSoundsTitle => 'Start & Finish Cues';

  @override
  String get flashCueSoundsSubtitle =>
      'Play a short cue when numbers begin and end.';

  @override
  String get studioBeamDot => 'Beam Dots';

  @override
  String get studioNumberText => 'Board Numbers';

  @override
  String get studioZeroDigit => 'Zero Digits';

  @override
  String get studioPlaceLabel => 'Place Labels';

  @override
  String get studioUnitLabel => 'Ones Label';

  @override
  String get studioBoardSurface => 'Board Surface';

  @override
  String get studioBoardSurfaceNote =>
      'Changes only the abacus backdrop, not app theme.';

  @override
  String get studioUnsavedTitle => 'Discard unsaved edits?';

  @override
  String get studioUnsavedBody =>
      'Your Studio changes have not been saved yet.';

  @override
  String get studioDiscardAction => 'Discard';

  @override
  String get stickerCatCartoonAnime => 'Cartoon & Anime';

  @override
  String get stickerCatStudy => 'Study & Math';

  @override
  String get onboardingWelcomeTitle => 'Welcome to Abacus Mind';

  @override
  String get onboardingStep1Subtitle =>
      'Pick your language and favorite abacus look before you start.';

  @override
  String get onboardingChooseAbacus => 'Choose Bead Shape & Abacus Colors';

  @override
  String get onboardingNext => 'Next';

  @override
  String get onboardingStickersTitle => 'Add Stickers to Your Abacus?';

  @override
  String get onboardingStickersBody =>
      'Open the Studio to pick and place stickers behind the rods, or skip and start right away.';

  @override
  String get onboardingOpenStudioStickers => 'Add Stickers in Studio';

  @override
  String get onboardingSkipAndStart => 'Save & Start';

  @override
  String get flashTabTraining => 'Training';

  @override
  String get flashTabChallenge => 'Challenge';

  @override
  String get flashTrainingModeHint =>
      'Mental flash: a ? appears after numbers. Tap to reveal the answer, then hold 2s for the next question.';

  @override
  String get flashChallengeModeHint =>
      'Answer with the bottom keyboard or Soroban. Correct auto-advances; wrong offers step-by-step walkthrough.';

  @override
  String get startFlashTraining => 'Start Mental Training';

  @override
  String get flashTapToReveal => 'Tap anywhere to reveal the answer';

  @override
  String get flashHoldTwoSecondsNext => 'Hold for 2 seconds for next problem';

  @override
  String get watchWalkthrough => 'Watch on Abacus';

  @override
  String get walkthroughSkipNext => 'Next';

  @override
  String get opGroupAddSubRules => 'Add / Sub (Rules)';

  @override
  String get opGroupMultiply => 'Multiply';

  @override
  String get opGroupDivide => 'Divide';

  @override
  String get multFirstDigitsLabel => 'First number digits';

  @override
  String get multSecondDigitsLabel => 'Second number digits';

  @override
  String get divDividendDigitsLabel => 'Dividend digits';

  @override
  String get divDivisorDigitsLabel => 'Divisor digits';

  @override
  String get divAllowDecimalsTitle => 'Allow Decimals';

  @override
  String get divAllowDecimalsSubtitle =>
      'Clean terminating decimals (1–2 places) with decimal dot marker on the abacus.';

  @override
  String get examStudioTitle => 'Exam Sheet Studio';

  @override
  String get examStudioSubtitle =>
      'Design custom printable PDF exams & answer keys';

  @override
  String get examNewBlank => 'New Exam Sheet';

  @override
  String get examTemplatesSection => 'Ready-Made Templates';

  @override
  String get examSavedSection => 'Saved Exams';

  @override
  String get examEmptySaved =>
      'No saved exams yet. Start from a template or create a new sheet.';

  @override
  String get examDuplicate => 'Duplicate';

  @override
  String get examReopen => 'Edit';

  @override
  String get examDelete => 'Delete';

  @override
  String get examSave => 'Save Exam';

  @override
  String get examSavedDone => 'Exam saved to library';

  @override
  String get examStepBasic => 'Info';

  @override
  String get examStepSections => 'Sections';

  @override
  String get examStepOrder => 'Order';

  @override
  String get examStepLayout => 'Layout';

  @override
  String get examStepPreview => 'Export';

  @override
  String get examTitleField => 'Exam Title';

  @override
  String get examShowStudentLine => 'Show Student Name Field';

  @override
  String get examStudentName => 'Student Name (optional)';

  @override
  String get examTrainerName => 'Trainer / Teacher Name';

  @override
  String get examDate => 'Date';

  @override
  String get examShowDate => 'Show Date Field';

  @override
  String get examClassGroup => 'Class / Group';

  @override
  String get examGradeLevel => 'Grade / Level';

  @override
  String get examDuration => 'Duration (minutes)';

  @override
  String get examInstructions => 'Instructions';

  @override
  String get examSchoolName => 'School / Academy Name';

  @override
  String get examTotalModeAuto => 'Auto Total';

  @override
  String get examTotalModeQuota => 'Fixed Quota';

  @override
  String get examTargetTotal => 'Target Questions';

  @override
  String get examAllocated => 'Allocated';

  @override
  String get examRemaining => 'Remaining';

  @override
  String get examDistributeRemaining => 'Distribute Remaining';

  @override
  String get examSyncTotal => 'Sync Total';

  @override
  String get examAddSection => 'Add Section';

  @override
  String get examSectionTitle => 'Section Title';

  @override
  String get examSectionInstructions => 'Section Instructions';

  @override
  String get examCatAddition => 'Mental Arithmetic (+/−)';

  @override
  String get examCatSubtraction => 'Subtraction';

  @override
  String get examCatMultiplication => 'Multiplication';

  @override
  String get examCatDivision => 'Division';

  @override
  String get examCatMixed => 'Mixed';

  @override
  String get examDisplayInherit => 'Auto';

  @override
  String get examDisplayVertical => 'Vertical';

  @override
  String get examDisplayHorizontal => 'Horizontal';

  @override
  String get examPlacementAuto => 'Auto Flow';

  @override
  String get examPlacementNewCol => 'New Column';

  @override
  String get examPlacementFullWidth => 'Full Width';

  @override
  String get examPlacementNewPage => 'New Page';

  @override
  String get examSectionOrderTab => 'Section Order';

  @override
  String get examIndividualOrderTab => 'Questions';

  @override
  String get examRegenerateAll => 'Regenerate All';

  @override
  String get examNumberingContinuous => 'Continuous (1..N)';

  @override
  String get examNumberingPerSection => 'Restart Per Section';

  @override
  String get examLayoutTab => 'Page Layout';

  @override
  String get examDesignTab => 'Design & Brand';

  @override
  String get examPaperSize => 'Paper Size';

  @override
  String get examOrientation => 'Orientation';

  @override
  String get examPortrait => 'Portrait';

  @override
  String get examLandscape => 'Landscape';

  @override
  String get examLayoutStyle => 'Layout Style';

  @override
  String get examLayoutSingle => '1 Column';

  @override
  String get examLayoutTwo => '2 Columns';

  @override
  String get examLayoutThree => '3 Columns';

  @override
  String get examLayoutGrid => 'Grid';

  @override
  String get examLayoutMental => 'Mental Columns';

  @override
  String get examLayoutMixed => 'Mixed';

  @override
  String get examMargins => 'Margins (mm)';

  @override
  String get examColumnGap => 'Column Gap (mm)';

  @override
  String get examQuestionGap => 'Question Gap (mm)';

  @override
  String get examFontSize => 'Font Size (pt)';

  @override
  String get examGridColumns => 'Grid Columns';

  @override
  String get examAnswerBoxStyle => 'Answer Style';

  @override
  String get examShowPageNumbers => 'Show Page Numbers';

  @override
  String get examShowBorders => 'Show Question Borders';

  @override
  String get examShowSeparators => 'Section Spacing';

  @override
  String get examShowScoreBox => 'Show Score Box';

  @override
  String get examTemplateMinimal => 'Minimal Educational';

  @override
  String get examTemplateProfessional => 'Professional Exam';

  @override
  String get examTemplateChildFriendly => 'Child-Friendly';

  @override
  String get examTemplateMental => 'Mental Arithmetic';

  @override
  String get examTemplateCompetition => 'Competition Exam';

  @override
  String get examLogoPlacement => 'Logo Placement';

  @override
  String get examPickCustomLogo => 'Pick Logo Image';

  @override
  String get examUseAppLogo => 'Use App Logo';

  @override
  String get examFooterText => 'Footer Text';

  @override
  String get examExportQuestionsOnly => 'Questions Only';

  @override
  String get examExportWithAnswers => 'With Answers';

  @override
  String get examExportAnswerKey => 'Answer Key';

  @override
  String get examExportBoth => 'Exam + Key';

  @override
  String get examPrint => 'Print';

  @override
  String get examSharePdf => 'Share / Save PDF';

  @override
  String get examTestSample => 'Preview 3 Samples';

  @override
  String get examUseAbacusRules => 'Use Abacus (Soroban) Rules';

  @override
  String get examUseCustomRange => 'Custom Min / Max Range';

  @override
  String get examOperandCount => 'Operands / Rows';

  @override
  String get examCarryMode => 'Carry Constraint';

  @override
  String get examBorrowMode => 'Borrow Constraint';

  @override
  String get examConstraintAny => 'Any';

  @override
  String get examConstraintNone => 'No Carry/Borrow';

  @override
  String get examConstraintRequire => 'Require';

  @override
  String get examDivisionMode => 'Division Type';

  @override
  String get examDivExact => 'Exact';

  @override
  String get examDivDecimal => 'Decimals';

  @override
  String get examDivRemainder => 'Remainder';

  @override
  String get examAllowNegInter => 'Allow negative intermediate';

  @override
  String get examAllowNegResult => 'Allow negative result';
}
