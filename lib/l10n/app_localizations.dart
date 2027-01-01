import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_de.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('de'),
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Abacus Mind'**
  String get appTitle;

  /// No description provided for @appSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Soroban • Offline Japanese Abacus'**
  String get appSubtitle;

  /// No description provided for @noAdsBadge.
  ///
  /// In en, this message translates to:
  /// **'No Ads'**
  String get noAdsBadge;

  /// No description provided for @playAndLearn.
  ///
  /// In en, this message translates to:
  /// **'Play & Learn'**
  String get playAndLearn;

  /// No description provided for @customizeAndProgress.
  ///
  /// In en, this message translates to:
  /// **'Customize & Progress'**
  String get customizeAndProgress;

  /// No description provided for @statSolved.
  ///
  /// In en, this message translates to:
  /// **'{count} solved'**
  String statSolved(int count);

  /// No description provided for @statLessons.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} lessons'**
  String statLessons(int done, int total);

  /// No description provided for @statBadges.
  ///
  /// In en, this message translates to:
  /// **'{done}/{total} badges'**
  String statBadges(int done, int total);

  /// No description provided for @freeMode.
  ///
  /// In en, this message translates to:
  /// **'Free Mode'**
  String get freeMode;

  /// No description provided for @freeModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'13-rod landscape sandbox, target practice & step solver'**
  String get freeModeSubtitle;

  /// No description provided for @tutorial.
  ///
  /// In en, this message translates to:
  /// **'Tutorial'**
  String get tutorial;

  /// No description provided for @tutorialSubtitle.
  ///
  /// In en, this message translates to:
  /// **'7 interactive modules ({done} / {total} completed)'**
  String tutorialSubtitle(int done, int total);

  /// No description provided for @challengeMode.
  ///
  /// In en, this message translates to:
  /// **'Challenge Mode'**
  String get challengeMode;

  /// No description provided for @challengeModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Vertical stacked sprints (up to 15 rows) & custom runs'**
  String get challengeModeSubtitle;

  /// No description provided for @relaxMode.
  ///
  /// In en, this message translates to:
  /// **'Relax Mode'**
  String get relaxMode;

  /// No description provided for @relaxModeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Calm, untimed problems with gentle step hints'**
  String get relaxModeSubtitle;

  /// No description provided for @themes.
  ///
  /// In en, this message translates to:
  /// **'Themes & Beads'**
  String get themes;

  /// No description provided for @badges.
  ///
  /// In en, this message translates to:
  /// **'Badges'**
  String get badges;

  /// No description provided for @badgesUnlocked.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total} unlocked'**
  String badgesUnlocked(int done, int total);

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @guideAndInfo.
  ///
  /// In en, this message translates to:
  /// **'Guide & Info'**
  String get guideAndInfo;

  /// No description provided for @guideSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Complements & help'**
  String get guideSubtitle;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @active.
  ///
  /// In en, this message translates to:
  /// **'Active'**
  String get active;

  /// No description provided for @apply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get apply;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @clear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @zero.
  ///
  /// In en, this message translates to:
  /// **'0'**
  String get zero;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @hint.
  ///
  /// In en, this message translates to:
  /// **'Hint'**
  String get hint;

  /// No description provided for @showHint.
  ///
  /// In en, this message translates to:
  /// **'Show Hint'**
  String get showHint;

  /// No description provided for @hideHint.
  ///
  /// In en, this message translates to:
  /// **'Hide Hint'**
  String get hideHint;

  /// No description provided for @nextStep.
  ///
  /// In en, this message translates to:
  /// **'Next Step'**
  String get nextStep;

  /// No description provided for @prev.
  ///
  /// In en, this message translates to:
  /// **'Prev'**
  String get prev;

  /// No description provided for @finishModule.
  ///
  /// In en, this message translates to:
  /// **'Finish Module'**
  String get finishModule;

  /// No description provided for @correctWellDone.
  ///
  /// In en, this message translates to:
  /// **'Correct! Well done.'**
  String get correctWellDone;

  /// No description provided for @target.
  ///
  /// In en, this message translates to:
  /// **'Target'**
  String get target;

  /// No description provided for @exitTarget.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exitTarget;

  /// No description provided for @currentValue.
  ///
  /// In en, this message translates to:
  /// **'CURRENT VALUE'**
  String get currentValue;

  /// No description provided for @targetValue.
  ///
  /// In en, this message translates to:
  /// **'TARGET VALUE'**
  String get targetValue;

  /// No description provided for @yourBoard.
  ///
  /// In en, this message translates to:
  /// **'Board: {value}'**
  String yourBoard(String value);

  /// No description provided for @rodsLabel.
  ///
  /// In en, this message translates to:
  /// **'{count} rods'**
  String rodsLabel(int count);

  /// No description provided for @chooseRods.
  ///
  /// In en, this message translates to:
  /// **'Choose Rod Count'**
  String get chooseRods;

  /// No description provided for @solver.
  ///
  /// In en, this message translates to:
  /// **'Solver'**
  String get solver;

  /// No description provided for @solverTitle.
  ///
  /// In en, this message translates to:
  /// **'Step-by-Step Soroban Solver'**
  String get solverTitle;

  /// No description provided for @solverSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Walk through left-to-right bead moves with 5-complement and 10-complement explanations.'**
  String get solverSubtitle;

  /// No description provided for @addPlus.
  ///
  /// In en, this message translates to:
  /// **'Add (+)'**
  String get addPlus;

  /// No description provided for @subtractMinus.
  ///
  /// In en, this message translates to:
  /// **'Subtract (−)'**
  String get subtractMinus;

  /// No description provided for @firstNumber.
  ///
  /// In en, this message translates to:
  /// **'First number'**
  String get firstNumber;

  /// No description provided for @secondNumber.
  ///
  /// In en, this message translates to:
  /// **'Second number'**
  String get secondNumber;

  /// No description provided for @startWalkthrough.
  ///
  /// In en, this message translates to:
  /// **'Start Walkthrough'**
  String get startWalkthrough;

  /// No description provided for @flipSide.
  ///
  /// In en, this message translates to:
  /// **'Flip question side'**
  String get flipSide;

  /// No description provided for @rowHighlight.
  ///
  /// In en, this message translates to:
  /// **'Row focus'**
  String get rowHighlight;

  /// No description provided for @rowCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Rows'**
  String get rowCountLabel;

  /// No description provided for @rowsShort.
  ///
  /// In en, this message translates to:
  /// **'{count} rows'**
  String rowsShort(int count);

  /// No description provided for @questionProgress.
  ///
  /// In en, this message translates to:
  /// **'Q {current}/{total}'**
  String questionProgress(int current, int total);

  /// No description provided for @solvedCount.
  ///
  /// In en, this message translates to:
  /// **'Solved: {count}'**
  String solvedCount(int count);

  /// No description provided for @streakCount.
  ///
  /// In en, this message translates to:
  /// **'Streak {count}'**
  String streakCount(int count);

  /// No description provided for @standardTab.
  ///
  /// In en, this message translates to:
  /// **'Standard (10 Q)'**
  String get standardTab;

  /// No description provided for @customTab.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get customTab;

  /// No description provided for @operations.
  ///
  /// In en, this message translates to:
  /// **'Operations'**
  String get operations;

  /// No description provided for @difficulty.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get difficulty;

  /// No description provided for @easy.
  ///
  /// In en, this message translates to:
  /// **'Easy'**
  String get easy;

  /// No description provided for @medium.
  ///
  /// In en, this message translates to:
  /// **'Medium'**
  String get medium;

  /// No description provided for @hard.
  ///
  /// In en, this message translates to:
  /// **'Hard'**
  String get hard;

  /// No description provided for @numQuestions.
  ///
  /// In en, this message translates to:
  /// **'Number of Questions'**
  String get numQuestions;

  /// No description provided for @verticalRows.
  ///
  /// In en, this message translates to:
  /// **'Vertical Column Rows'**
  String get verticalRows;

  /// No description provided for @startCustomChallenge.
  ///
  /// In en, this message translates to:
  /// **'Start Custom Challenge'**
  String get startCustomChallenge;

  /// No description provided for @challengeComplete.
  ///
  /// In en, this message translates to:
  /// **'Challenge Complete'**
  String get challengeComplete;

  /// No description provided for @newBestRecord.
  ///
  /// In en, this message translates to:
  /// **'New Best Record!'**
  String get newBestRecord;

  /// No description provided for @score.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get score;

  /// No description provided for @accuracy.
  ///
  /// In en, this message translates to:
  /// **'Accuracy'**
  String get accuracy;

  /// No description provided for @skipped.
  ///
  /// In en, this message translates to:
  /// **'Skipped'**
  String get skipped;

  /// No description provided for @time.
  ///
  /// In en, this message translates to:
  /// **'Time'**
  String get time;

  /// No description provided for @playAgain.
  ///
  /// In en, this message translates to:
  /// **'Play Again'**
  String get playAgain;

  /// No description provided for @bestNone.
  ///
  /// In en, this message translates to:
  /// **'Best: —'**
  String get bestNone;

  /// No description provided for @beadShape.
  ///
  /// In en, this message translates to:
  /// **'Bead Shape'**
  String get beadShape;

  /// No description provided for @shapeBiconical.
  ///
  /// In en, this message translates to:
  /// **'Classic Wood'**
  String get shapeBiconical;

  /// No description provided for @shapeRoundedWood.
  ///
  /// In en, this message translates to:
  /// **'Smooth Round'**
  String get shapeRoundedWood;

  /// No description provided for @shapeKidsMontessori.
  ///
  /// In en, this message translates to:
  /// **'Kids Colorful'**
  String get shapeKidsMontessori;

  /// No description provided for @shapeModernCeramic.
  ///
  /// In en, this message translates to:
  /// **'Modern Ceramic'**
  String get shapeModernCeramic;

  /// No description provided for @shapeGlassCrystal.
  ///
  /// In en, this message translates to:
  /// **'Crystal Glass'**
  String get shapeGlassCrystal;

  /// No description provided for @sectionWood.
  ///
  /// In en, this message translates to:
  /// **'Wood (7)'**
  String get sectionWood;

  /// No description provided for @sectionGlass.
  ///
  /// In en, this message translates to:
  /// **'Glass (7)'**
  String get sectionGlass;

  /// No description provided for @sectionCeramic.
  ///
  /// In en, this message translates to:
  /// **'Ceramic (7)'**
  String get sectionCeramic;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @questionSideTitle.
  ///
  /// In en, this message translates to:
  /// **'Question Column Side'**
  String get questionSideTitle;

  /// No description provided for @questionSideRight.
  ///
  /// In en, this message translates to:
  /// **'Right'**
  String get questionSideRight;

  /// No description provided for @questionSideLeft.
  ///
  /// In en, this message translates to:
  /// **'Left'**
  String get questionSideLeft;

  /// No description provided for @rowHighlightTitle.
  ///
  /// In en, this message translates to:
  /// **'Row Highlight Tracker'**
  String get rowHighlightTitle;

  /// No description provided for @rowHighlightSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Highlight the active number row while reading long columns'**
  String get rowHighlightSubtitle;

  /// No description provided for @soundTitle.
  ///
  /// In en, this message translates to:
  /// **'Wooden Bead Click Sound'**
  String get soundTitle;

  /// No description provided for @soundSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Low-latency boxwood click & sweep audio'**
  String get soundSubtitle;

  /// No description provided for @hapticsTitle.
  ///
  /// In en, this message translates to:
  /// **'Haptic Feedback'**
  String get hapticsTitle;

  /// No description provided for @hapticsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tactile vibration for crisp bead snaps'**
  String get hapticsSubtitle;

  /// No description provided for @readoutTitle.
  ///
  /// In en, this message translates to:
  /// **'Show Numeric Readout'**
  String get readoutTitle;

  /// No description provided for @readoutSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Display digit labels and live total value'**
  String get readoutSubtitle;

  /// No description provided for @placeValuesTitle.
  ///
  /// In en, this message translates to:
  /// **'Show Place-Value Labels'**
  String get placeValuesTitle;

  /// No description provided for @placeValuesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Show 1, 10, 100, 1K labels above rods'**
  String get placeValuesSubtitle;

  /// No description provided for @defaultRodsTitle.
  ///
  /// In en, this message translates to:
  /// **'Default Free Mode Rods'**
  String get defaultRodsTitle;

  /// No description provided for @defaultRodsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose how many columns appear initially (up to 13).'**
  String get defaultRodsSubtitle;

  /// No description provided for @resetProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset All Progress'**
  String get resetProgressTitle;

  /// No description provided for @resetProgressSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Clears lessons, records, badges, and stats'**
  String get resetProgressSubtitle;

  /// No description provided for @resetDialogBody.
  ///
  /// In en, this message translates to:
  /// **'This clears completed tutorials, challenge records, badges, and statistics. Your theme, language, and preferences stay intact.'**
  String get resetDialogBody;

  /// No description provided for @progressResetDone.
  ///
  /// In en, this message translates to:
  /// **'Progress reset cleanly.'**
  String get progressResetDone;

  /// No description provided for @opAddition.
  ///
  /// In en, this message translates to:
  /// **'Addition'**
  String get opAddition;

  /// No description provided for @opSubtraction.
  ///
  /// In en, this message translates to:
  /// **'Subtraction'**
  String get opSubtraction;

  /// No description provided for @opVerticalChain.
  ///
  /// In en, this message translates to:
  /// **'Vertical Column'**
  String get opVerticalChain;

  /// No description provided for @opMult1.
  ///
  /// In en, this message translates to:
  /// **'1-Digit Mult'**
  String get opMult1;

  /// No description provided for @opMult2.
  ///
  /// In en, this message translates to:
  /// **'2-Digit Mult'**
  String get opMult2;

  /// No description provided for @opDivision.
  ///
  /// In en, this message translates to:
  /// **'Division'**
  String get opDivision;

  /// No description provided for @opMixed.
  ///
  /// In en, this message translates to:
  /// **'Mixed'**
  String get opMixed;

  /// No description provided for @badgeUnlockedBanner.
  ///
  /// In en, this message translates to:
  /// **'Badge unlocked: {title}'**
  String badgeUnlockedBanner(String title);

  /// No description provided for @allTab.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get allTab;

  /// No description provided for @learningTab.
  ///
  /// In en, this message translates to:
  /// **'Learning'**
  String get learningTab;

  /// No description provided for @practiceTab.
  ///
  /// In en, this message translates to:
  /// **'Practice'**
  String get practiceTab;

  /// No description provided for @masteryTab.
  ///
  /// In en, this message translates to:
  /// **'Mastery'**
  String get masteryTab;

  /// No description provided for @collectionTab.
  ///
  /// In en, this message translates to:
  /// **'Collection'**
  String get collectionTab;

  /// No description provided for @yourLearningProgress.
  ///
  /// In en, this message translates to:
  /// **'Your Learning Progress'**
  String get yourLearningProgress;

  /// No description provided for @stepsProgress.
  ///
  /// In en, this message translates to:
  /// **'{done} / {total} steps'**
  String stepsProgress(int done, int total);

  /// No description provided for @guideAboutTitle.
  ///
  /// In en, this message translates to:
  /// **'About Japanese Soroban'**
  String get guideAboutTitle;

  /// No description provided for @guideAboutBody.
  ///
  /// In en, this message translates to:
  /// **'A modern Japanese soroban uses a 1:4 bead layout on each vertical rod. The upper (heaven) bead equals 5 when pulled down to the reckoning beam. Each of the 4 lower (earth) beads equals 1 when pushed up. Unit dots mark ones, thousands, millions, and billions.'**
  String get guideAboutBody;

  /// No description provided for @guideSmallFriends.
  ///
  /// In en, this message translates to:
  /// **'Small Friends (5-Complements)'**
  String get guideSmallFriends;

  /// No description provided for @guideBigFriends.
  ///
  /// In en, this message translates to:
  /// **'Big Friends (10-Complements)'**
  String get guideBigFriends;

  /// No description provided for @guideOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'100% Offline & Private'**
  String get guideOfflineTitle;

  /// No description provided for @guideOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'No ads, no analytics, no internet permission. All lessons, records, themes, and badges stay locally on your device.'**
  String get guideOfflineBody;

  /// No description provided for @boardControlsHint.
  ///
  /// In en, this message translates to:
  /// **'Tap or flick beads • Floating 0 appears when > 0'**
  String get boardControlsHint;

  /// No description provided for @goalChip.
  ///
  /// In en, this message translates to:
  /// **'Goal: {value}'**
  String goalChip(String value);

  /// No description provided for @stepHeader.
  ///
  /// In en, this message translates to:
  /// **'STEP {current} OF {total}'**
  String stepHeader(int current, int total);

  /// No description provided for @checkAnswer.
  ///
  /// In en, this message translates to:
  /// **'Check'**
  String get checkAnswer;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Check your beads'**
  String get tryAgain;

  /// No description provided for @confirmAnswerTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Answer Button'**
  String get confirmAnswerTitle;

  /// No description provided for @confirmAnswerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Tap ✓ to submit instead of accidental auto-skip'**
  String get confirmAnswerSubtitle;

  /// No description provided for @livePreviewHint.
  ///
  /// In en, this message translates to:
  /// **'Slide beads here to test feel & colors'**
  String get livePreviewHint;

  /// No description provided for @navHome.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get navHome;

  /// No description provided for @navFlash.
  ///
  /// In en, this message translates to:
  /// **'Flash'**
  String get navFlash;

  /// No description provided for @navExams.
  ///
  /// In en, this message translates to:
  /// **'Exams'**
  String get navExams;

  /// No description provided for @navBadges.
  ///
  /// In en, this message translates to:
  /// **'Badges'**
  String get navBadges;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @settingsSectionAppearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get settingsSectionAppearance;

  /// No description provided for @settingsSectionPractice.
  ///
  /// In en, this message translates to:
  /// **'Practice & Soroban'**
  String get settingsSectionPractice;

  /// No description provided for @settingsSectionAudio.
  ///
  /// In en, this message translates to:
  /// **'Audio & Haptics'**
  String get settingsSectionAudio;

  /// No description provided for @settingsSectionGuide.
  ///
  /// In en, this message translates to:
  /// **'Guide & Data'**
  String get settingsSectionGuide;

  /// No description provided for @uiFontSizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Interface Text Size'**
  String get uiFontSizeTitle;

  /// No description provided for @uiFontSizeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Scale menus and labels for comfortable reading'**
  String get uiFontSizeSubtitle;

  /// No description provided for @fontSmall.
  ///
  /// In en, this message translates to:
  /// **'Small'**
  String get fontSmall;

  /// No description provided for @fontNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get fontNormal;

  /// No description provided for @fontLarge.
  ///
  /// In en, this message translates to:
  /// **'Large'**
  String get fontLarge;

  /// No description provided for @fontXLarge.
  ///
  /// In en, this message translates to:
  /// **'XL'**
  String get fontXLarge;

  /// No description provided for @themesSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Wood, glass & ceramic styles + bead shapes'**
  String get themesSubtitle;

  /// No description provided for @progressSummaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Progress Summary'**
  String get progressSummaryTitle;

  /// No description provided for @bestFlashStreakLabel.
  ///
  /// In en, this message translates to:
  /// **'Best Flash'**
  String get bestFlashStreakLabel;

  /// No description provided for @lessonsShortLabel.
  ///
  /// In en, this message translates to:
  /// **'Lessons'**
  String get lessonsShortLabel;

  /// No description provided for @solvedShortLabel.
  ///
  /// In en, this message translates to:
  /// **'Solved'**
  String get solvedShortLabel;

  /// No description provided for @flashTitle.
  ///
  /// In en, this message translates to:
  /// **'Flash Anzan'**
  String get flashTitle;

  /// No description provided for @flashSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Mental abacus speed flashes with exact timing'**
  String get flashSubtitle;

  /// No description provided for @flashPresets.
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get flashPresets;

  /// No description provided for @presetBeginner.
  ///
  /// In en, this message translates to:
  /// **'Beginner'**
  String get presetBeginner;

  /// No description provided for @presetIntermediate.
  ///
  /// In en, this message translates to:
  /// **'Intermediate'**
  String get presetIntermediate;

  /// No description provided for @presetPro.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get presetPro;

  /// No description provided for @presetMaster.
  ///
  /// In en, this message translates to:
  /// **'Master'**
  String get presetMaster;

  /// No description provided for @digitsLabel.
  ///
  /// In en, this message translates to:
  /// **'Digits'**
  String get digitsLabel;

  /// No description provided for @digitsFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed'**
  String get digitsFixed;

  /// No description provided for @digitsMixed.
  ///
  /// In en, this message translates to:
  /// **'Mixed up to'**
  String get digitsMixed;

  /// No description provided for @placeOnes.
  ///
  /// In en, this message translates to:
  /// **'Ones (1)'**
  String get placeOnes;

  /// No description provided for @placeTens.
  ///
  /// In en, this message translates to:
  /// **'Tens (2)'**
  String get placeTens;

  /// No description provided for @placeHundreds.
  ///
  /// In en, this message translates to:
  /// **'Hundreds (3)'**
  String get placeHundreds;

  /// No description provided for @placeThousands.
  ///
  /// In en, this message translates to:
  /// **'Thousands (4)'**
  String get placeThousands;

  /// No description provided for @placeTenThousands.
  ///
  /// In en, this message translates to:
  /// **'10K (5)'**
  String get placeTenThousands;

  /// No description provided for @placeHundredThousands.
  ///
  /// In en, this message translates to:
  /// **'100K (6)'**
  String get placeHundredThousands;

  /// No description provided for @ruleModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Calculation Rule'**
  String get ruleModeLabel;

  /// No description provided for @ruleDirectOnly.
  ///
  /// In en, this message translates to:
  /// **'Direct Only'**
  String get ruleDirectOnly;

  /// No description provided for @ruleSmallFriends.
  ///
  /// In en, this message translates to:
  /// **'Small Friends (5)'**
  String get ruleSmallFriends;

  /// No description provided for @ruleBigFriends.
  ///
  /// In en, this message translates to:
  /// **'Big Friends (10)'**
  String get ruleBigFriends;

  /// No description provided for @ruleAllRules.
  ///
  /// In en, this message translates to:
  /// **'All Rules'**
  String get ruleAllRules;

  /// No description provided for @selectFriends.
  ///
  /// In en, this message translates to:
  /// **'Select Friends'**
  String get selectFriends;

  /// No description provided for @combo510Label.
  ///
  /// In en, this message translates to:
  /// **'Include 5+10 Combo'**
  String get combo510Label;

  /// No description provided for @opAddOnly.
  ///
  /// In en, this message translates to:
  /// **'Add (+)'**
  String get opAddOnly;

  /// No description provided for @opAddSub.
  ///
  /// In en, this message translates to:
  /// **'Add & Sub (+/−)'**
  String get opAddSub;

  /// No description provided for @flashCountLabel.
  ///
  /// In en, this message translates to:
  /// **'Numbers per Flash'**
  String get flashCountLabel;

  /// No description provided for @flashSpeedLabel.
  ///
  /// In en, this message translates to:
  /// **'Flash Speed'**
  String get flashSpeedLabel;

  /// No description provided for @flashSpeedValue.
  ///
  /// In en, this message translates to:
  /// **'{seconds}s'**
  String flashSpeedValue(String seconds);

  /// No description provided for @sessionTypeLabel.
  ///
  /// In en, this message translates to:
  /// **'Session Type'**
  String get sessionTypeLabel;

  /// No description provided for @sessionEndless.
  ///
  /// In en, this message translates to:
  /// **'Endless'**
  String get sessionEndless;

  /// No description provided for @sessionFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed Set'**
  String get sessionFixed;

  /// No description provided for @flashInputLabel.
  ///
  /// In en, this message translates to:
  /// **'Answer Input'**
  String get flashInputLabel;

  /// No description provided for @inputKeypad.
  ///
  /// In en, this message translates to:
  /// **'Keypad'**
  String get inputKeypad;

  /// No description provided for @inputSoroban.
  ///
  /// In en, this message translates to:
  /// **'Soroban'**
  String get inputSoroban;

  /// No description provided for @flashColorLabel.
  ///
  /// In en, this message translates to:
  /// **'Number Color'**
  String get flashColorLabel;

  /// No description provided for @colorNeonGreen.
  ///
  /// In en, this message translates to:
  /// **'Neon Green'**
  String get colorNeonGreen;

  /// No description provided for @colorCrispWhite.
  ///
  /// In en, this message translates to:
  /// **'White'**
  String get colorCrispWhite;

  /// No description provided for @colorWarmGold.
  ///
  /// In en, this message translates to:
  /// **'Gold'**
  String get colorWarmGold;

  /// No description provided for @antiConfusionTitle.
  ///
  /// In en, this message translates to:
  /// **'Anti-Confusion Gap'**
  String get antiConfusionTitle;

  /// No description provided for @antiConfusionSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Blank gap & tint pulse on repeated numbers'**
  String get antiConfusionSubtitle;

  /// No description provided for @flashTickTitle.
  ///
  /// In en, this message translates to:
  /// **'Wooden Tick Sound'**
  String get flashTickTitle;

  /// No description provided for @flashTickSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Low-latency tick on every flashed number'**
  String get flashTickSubtitle;

  /// No description provided for @startFlash.
  ///
  /// In en, this message translates to:
  /// **'Start Flash Anzan'**
  String get startFlash;

  /// No description provided for @enterYourAnswer.
  ///
  /// In en, this message translates to:
  /// **'Enter your answer'**
  String get enterYourAnswer;

  /// No description provided for @sequenceReview.
  ///
  /// In en, this message translates to:
  /// **'Sequence Review'**
  String get sequenceReview;

  /// No description provided for @replaySlower.
  ///
  /// In en, this message translates to:
  /// **'Replay Slower'**
  String get replaySlower;

  /// No description provided for @nextFlash.
  ///
  /// In en, this message translates to:
  /// **'Next Flash'**
  String get nextFlash;

  /// No description provided for @correctAnswerIs.
  ///
  /// In en, this message translates to:
  /// **'Answer: {value}'**
  String correctAnswerIs(String value);

  /// No description provided for @yourAnswerIs.
  ///
  /// In en, this message translates to:
  /// **'You entered: {value}'**
  String yourAnswerIs(String value);

  /// No description provided for @flashSessionSummary.
  ///
  /// In en, this message translates to:
  /// **'Session Complete'**
  String get flashSessionSummary;

  /// No description provided for @timerModeLabel.
  ///
  /// In en, this message translates to:
  /// **'Timer Mode'**
  String get timerModeLabel;

  /// No description provided for @timerOpen.
  ///
  /// In en, this message translates to:
  /// **'Open Timer'**
  String get timerOpen;

  /// No description provided for @timerPerQuestion.
  ///
  /// In en, this message translates to:
  /// **'Per Question'**
  String get timerPerQuestion;

  /// No description provided for @secondsShort.
  ///
  /// In en, this message translates to:
  /// **'{sec}s'**
  String secondsShort(int sec);

  /// No description provided for @relaxConfigTitle.
  ///
  /// In en, this message translates to:
  /// **'Relax Drill Settings'**
  String get relaxConfigTitle;

  /// No description provided for @configRulesLabel.
  ///
  /// In en, this message translates to:
  /// **'Rules & Digits'**
  String get configRulesLabel;

  /// No description provided for @timeUp.
  ///
  /// In en, this message translates to:
  /// **'Time\'s Up!'**
  String get timeUp;

  /// No description provided for @flashRunningTotal.
  ///
  /// In en, this message translates to:
  /// **'Total: {value}'**
  String flashRunningTotal(String value);

  /// No description provided for @startReady.
  ///
  /// In en, this message translates to:
  /// **'Ready...'**
  String get startReady;

  /// No description provided for @placeMillions.
  ///
  /// In en, this message translates to:
  /// **'Millions (7)'**
  String get placeMillions;

  /// No description provided for @placeTenMillions.
  ///
  /// In en, this message translates to:
  /// **'Ten Millions (8)'**
  String get placeTenMillions;

  /// No description provided for @placeHundredMillions.
  ///
  /// In en, this message translates to:
  /// **'Hundred Millions (9)'**
  String get placeHundredMillions;

  /// No description provided for @addFriendsLabel.
  ///
  /// In en, this message translates to:
  /// **'Add (+)'**
  String get addFriendsLabel;

  /// No description provided for @subFriendsLabel.
  ///
  /// In en, this message translates to:
  /// **'Subtract (−)'**
  String get subFriendsLabel;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get selectAll;

  /// No description provided for @sectionWood10.
  ///
  /// In en, this message translates to:
  /// **'Wood (10)'**
  String get sectionWood10;

  /// No description provided for @sectionGlass10.
  ///
  /// In en, this message translates to:
  /// **'Glass (10)'**
  String get sectionGlass10;

  /// No description provided for @sectionCeramic10.
  ///
  /// In en, this message translates to:
  /// **'Ceramic (10)'**
  String get sectionCeramic10;

  /// No description provided for @sectionStickers.
  ///
  /// In en, this message translates to:
  /// **'Stickers (450)'**
  String get sectionStickers;

  /// No description provided for @sectionStudio.
  ///
  /// In en, this message translates to:
  /// **'Custom Studio'**
  String get sectionStudio;

  /// No description provided for @stickerNone.
  ///
  /// In en, this message translates to:
  /// **'None'**
  String get stickerNone;

  /// No description provided for @stickerPlacement.
  ///
  /// In en, this message translates to:
  /// **'Sticker Placement'**
  String get stickerPlacement;

  /// No description provided for @placementCenter.
  ///
  /// In en, this message translates to:
  /// **'Center'**
  String get placementCenter;

  /// No description provided for @placementCorners.
  ///
  /// In en, this message translates to:
  /// **'Corners'**
  String get placementCorners;

  /// No description provided for @placementAccent.
  ///
  /// In en, this message translates to:
  /// **'Corner Badge'**
  String get placementAccent;

  /// No description provided for @placementHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get placementHidden;

  /// No description provided for @stickerOpacity.
  ///
  /// In en, this message translates to:
  /// **'Sticker Opacity'**
  String get stickerOpacity;

  /// No description provided for @stickerCatAnimals.
  ///
  /// In en, this message translates to:
  /// **'Animals'**
  String get stickerCatAnimals;

  /// No description provided for @stickerCatNature.
  ///
  /// In en, this message translates to:
  /// **'Nature'**
  String get stickerCatNature;

  /// No description provided for @stickerCatSpace.
  ///
  /// In en, this message translates to:
  /// **'Space'**
  String get stickerCatSpace;

  /// No description provided for @stickerCatSweets.
  ///
  /// In en, this message translates to:
  /// **'Sweets & Fruit'**
  String get stickerCatSweets;

  /// No description provided for @stickerCatJapanese.
  ///
  /// In en, this message translates to:
  /// **'Japanese'**
  String get stickerCatJapanese;

  /// No description provided for @stickerCatAwards.
  ///
  /// In en, this message translates to:
  /// **'Awards'**
  String get stickerCatAwards;

  /// No description provided for @studioTitle.
  ///
  /// In en, this message translates to:
  /// **'Custom Abacus Studio'**
  String get studioTitle;

  /// No description provided for @studioDesignName.
  ///
  /// In en, this message translates to:
  /// **'Design Name'**
  String get studioDesignName;

  /// No description provided for @studioMaterialBase.
  ///
  /// In en, this message translates to:
  /// **'Material Base'**
  String get studioMaterialBase;

  /// No description provided for @studioSaveDesign.
  ///
  /// In en, this message translates to:
  /// **'Save & Apply Design'**
  String get studioSaveDesign;

  /// No description provided for @studioSavedDesigns.
  ///
  /// In en, this message translates to:
  /// **'Saved Custom Designs'**
  String get studioSavedDesigns;

  /// No description provided for @studioNoDesigns.
  ///
  /// In en, this message translates to:
  /// **'No custom designs saved yet.'**
  String get studioNoDesigns;

  /// No description provided for @studioNewDesign.
  ///
  /// In en, this message translates to:
  /// **'New Design'**
  String get studioNewDesign;

  /// No description provided for @studioFrameOuter.
  ///
  /// In en, this message translates to:
  /// **'Outer Frame'**
  String get studioFrameOuter;

  /// No description provided for @studioFrameInner.
  ///
  /// In en, this message translates to:
  /// **'Inner Frame'**
  String get studioFrameInner;

  /// No description provided for @studioBackingTop.
  ///
  /// In en, this message translates to:
  /// **'Backing Top'**
  String get studioBackingTop;

  /// No description provided for @studioBackingBottom.
  ///
  /// In en, this message translates to:
  /// **'Backing Bottom'**
  String get studioBackingBottom;

  /// No description provided for @studioBeam.
  ///
  /// In en, this message translates to:
  /// **'Beam'**
  String get studioBeam;

  /// No description provided for @studioRods.
  ///
  /// In en, this message translates to:
  /// **'Rods'**
  String get studioRods;

  /// No description provided for @studioHeavenInactive.
  ///
  /// In en, this message translates to:
  /// **'Heaven (5) Off'**
  String get studioHeavenInactive;

  /// No description provided for @studioEarthInactive.
  ///
  /// In en, this message translates to:
  /// **'Earth (1) Off'**
  String get studioEarthInactive;

  /// No description provided for @studioHeavenActive.
  ///
  /// In en, this message translates to:
  /// **'Heaven (5) On'**
  String get studioHeavenActive;

  /// No description provided for @studioEarthActive.
  ///
  /// In en, this message translates to:
  /// **'Earth (1) On'**
  String get studioEarthActive;

  /// No description provided for @studioTouchHighlight.
  ///
  /// In en, this message translates to:
  /// **'Touch Color'**
  String get studioTouchHighlight;

  /// No description provided for @studioDarkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark UI Surface'**
  String get studioDarkMode;

  /// No description provided for @studioSavedToast.
  ///
  /// In en, this message translates to:
  /// **'Custom design saved & applied!'**
  String get studioSavedToast;

  /// No description provided for @lessonLocked.
  ///
  /// In en, this message translates to:
  /// **'Complete previous lesson to unlock'**
  String get lessonLocked;

  /// No description provided for @lessonStageDemo.
  ///
  /// In en, this message translates to:
  /// **'Watch & Learn'**
  String get lessonStageDemo;

  /// No description provided for @lessonStagePractice.
  ///
  /// In en, this message translates to:
  /// **'Practice Drill'**
  String get lessonStagePractice;

  /// No description provided for @lessonStartPractice.
  ///
  /// In en, this message translates to:
  /// **'Start Practice ({count} Q)'**
  String lessonStartPractice(int count);

  /// No description provided for @lessonQuestionsPerDrill.
  ///
  /// In en, this message translates to:
  /// **'Questions per Lesson'**
  String get lessonQuestionsPerDrill;

  /// No description provided for @lessonPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get lessonPlay;

  /// No description provided for @lessonPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get lessonPause;

  /// No description provided for @lessonReplay.
  ///
  /// In en, this message translates to:
  /// **'Replay'**
  String get lessonReplay;

  /// No description provided for @lessonSlowMode.
  ///
  /// In en, this message translates to:
  /// **'Slow 0.5×'**
  String get lessonSlowMode;

  /// No description provided for @lessonCompleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Lesson Complete!'**
  String get lessonCompleteTitle;

  /// No description provided for @lessonNextUnlocked.
  ///
  /// In en, this message translates to:
  /// **'Next lesson unlocked'**
  String get lessonNextUnlocked;

  /// No description provided for @lessonResumeNote.
  ///
  /// In en, this message translates to:
  /// **'Resume ({done}/{total})'**
  String lessonResumeNote(int done, int total);

  /// No description provided for @lessonFormulaLabel.
  ///
  /// In en, this message translates to:
  /// **'Rule'**
  String get lessonFormulaLabel;

  /// No description provided for @curriculumTitle.
  ///
  /// In en, this message translates to:
  /// **'110 Interactive Lessons'**
  String get curriculumTitle;

  /// No description provided for @curriculumChapters.
  ///
  /// In en, this message translates to:
  /// **'12 Chapters • Sequential Path'**
  String get curriculumChapters;

  /// No description provided for @tutorialSubtitle110.
  ///
  /// In en, this message translates to:
  /// **'12 chapters • 110 animated lessons ({done}/{total})'**
  String tutorialSubtitle110(int done, int total);

  /// No description provided for @stickerCatAll.
  ///
  /// In en, this message translates to:
  /// **'All / Mixed'**
  String get stickerCatAll;

  /// No description provided for @stickerCatHeroes.
  ///
  /// In en, this message translates to:
  /// **'Heroes'**
  String get stickerCatHeroes;

  /// No description provided for @stickerCatCartoon.
  ///
  /// In en, this message translates to:
  /// **'Cartoon'**
  String get stickerCatCartoon;

  /// No description provided for @stickerCatMathBrain.
  ///
  /// In en, this message translates to:
  /// **'Math & Brain'**
  String get stickerCatMathBrain;

  /// No description provided for @studioLayers.
  ///
  /// In en, this message translates to:
  /// **'Layers'**
  String get studioLayers;

  /// No description provided for @studioColorWheel.
  ///
  /// In en, this message translates to:
  /// **'Color Wheel'**
  String get studioColorWheel;

  /// No description provided for @studioRgbHex.
  ///
  /// In en, this message translates to:
  /// **'RGB / HEX'**
  String get studioRgbHex;

  /// No description provided for @studioPalette.
  ///
  /// In en, this message translates to:
  /// **'Palette'**
  String get studioPalette;

  /// No description provided for @studioUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get studioUndo;

  /// No description provided for @studioRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get studioRedo;

  /// No description provided for @studioTransform.
  ///
  /// In en, this message translates to:
  /// **'Transform'**
  String get studioTransform;

  /// No description provided for @stickerCatHeroesCartoon.
  ///
  /// In en, this message translates to:
  /// **'Heroes & Cartoon'**
  String get stickerCatHeroesCartoon;

  /// No description provided for @stickerCatMotivation.
  ///
  /// In en, this message translates to:
  /// **'Motivation'**
  String get stickerCatMotivation;

  /// No description provided for @studioToggleOrientation.
  ///
  /// In en, this message translates to:
  /// **'Switch Portrait / Landscape'**
  String get studioToggleOrientation;

  /// No description provided for @directAddOnlyCeilingNote.
  ///
  /// In en, this message translates to:
  /// **'Direct-Only without subtraction supports at most 5 fixed-digit rows per rod mathematically. Enable Subtraction or reduce rows to 5.'**
  String get directAddOnlyCeilingNote;

  /// No description provided for @enableSubtractionAction.
  ///
  /// In en, this message translates to:
  /// **'Enable Subtraction'**
  String get enableSubtractionAction;

  /// No description provided for @clampToFiveRowsAction.
  ///
  /// In en, this message translates to:
  /// **'Set 5 rows'**
  String get clampToFiveRowsAction;

  /// No description provided for @appThemeModeTitle.
  ///
  /// In en, this message translates to:
  /// **'App Theme Mode'**
  String get appThemeModeTitle;

  /// No description provided for @themeModeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeModeLight;

  /// No description provided for @themeModeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeModeDark;

  /// No description provided for @themeModeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeModeSystem;

  /// No description provided for @appAccentColorTitle.
  ///
  /// In en, this message translates to:
  /// **'App Accent Color'**
  String get appAccentColorTitle;

  /// No description provided for @settingsSectionLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsSectionLanguage;

  /// No description provided for @languageSeparateNote.
  ///
  /// In en, this message translates to:
  /// **'Changing language never resets your theme or abacus colors.'**
  String get languageSeparateNote;

  /// No description provided for @beadVolumeLabel.
  ///
  /// In en, this message translates to:
  /// **'Bead Sound Volume'**
  String get beadVolumeLabel;

  /// No description provided for @flashVolumeLabel.
  ///
  /// In en, this message translates to:
  /// **'Flash Sound Volume'**
  String get flashVolumeLabel;

  /// No description provided for @hapticIntensityLabel.
  ///
  /// In en, this message translates to:
  /// **'Vibration Intensity'**
  String get hapticIntensityLabel;

  /// No description provided for @hapticsUnsupportedNote.
  ///
  /// In en, this message translates to:
  /// **'Vibration motor not available on this device.'**
  String get hapticsUnsupportedNote;

  /// No description provided for @hapticsDurationFallbackNote.
  ///
  /// In en, this message translates to:
  /// **'This device supports step-duration haptics (no amplitude control).'**
  String get hapticsDurationFallbackNote;

  /// No description provided for @previewAction.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get previewAction;

  /// No description provided for @exitDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Exit Abacus Mind?'**
  String get exitDialogTitle;

  /// No description provided for @exitDialogBody.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to close the app?'**
  String get exitDialogBody;

  /// No description provided for @exitAppAction.
  ///
  /// In en, this message translates to:
  /// **'Exit'**
  String get exitAppAction;

  /// No description provided for @controlMaintenanceTitle.
  ///
  /// In en, this message translates to:
  /// **'Maintenance in Progress'**
  String get controlMaintenanceTitle;

  /// No description provided for @controlForceUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Update Required'**
  String get controlForceUpdateTitle;

  /// No description provided for @controlOptionalUpdateTitle.
  ///
  /// In en, this message translates to:
  /// **'Update Available'**
  String get controlOptionalUpdateTitle;

  /// No description provided for @controlOfflineTitle.
  ///
  /// In en, this message translates to:
  /// **'Internet Check Required'**
  String get controlOfflineTitle;

  /// No description provided for @controlOfflineBody.
  ///
  /// In en, this message translates to:
  /// **'To keep your version and security settings verified, please connect to the internet at least once every {days} days, then tap Retry.'**
  String controlOfflineBody(int days);

  /// No description provided for @controlTamperTitle.
  ///
  /// In en, this message translates to:
  /// **'Unverified App Copy'**
  String get controlTamperTitle;

  /// No description provided for @controlTamperBody.
  ///
  /// In en, this message translates to:
  /// **'This copy\'s digital signature has been modified. Please install only the official release.'**
  String get controlTamperBody;

  /// No description provided for @controlUpdateNow.
  ///
  /// In en, this message translates to:
  /// **'Update Now'**
  String get controlUpdateNow;

  /// No description provided for @controlLater.
  ///
  /// In en, this message translates to:
  /// **'Later'**
  String get controlLater;

  /// No description provided for @controlRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get controlRetry;

  /// No description provided for @controlChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking...'**
  String get controlChecking;

  /// No description provided for @controlOfficialDownload.
  ///
  /// In en, this message translates to:
  /// **'Get Official Release'**
  String get controlOfficialDownload;

  /// No description provided for @flashColorRed.
  ///
  /// In en, this message translates to:
  /// **'Red'**
  String get flashColorRed;

  /// No description provided for @flashColorBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get flashColorBlue;

  /// No description provided for @flashColorGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get flashColorGreen;

  /// No description provided for @flashColorPurple.
  ///
  /// In en, this message translates to:
  /// **'Purple'**
  String get flashColorPurple;

  /// No description provided for @flashColorYellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get flashColorYellow;

  /// No description provided for @flashColorTurquoise.
  ///
  /// In en, this message translates to:
  /// **'Turquoise'**
  String get flashColorTurquoise;

  /// No description provided for @flashColorCharcoal.
  ///
  /// In en, this message translates to:
  /// **'Charcoal'**
  String get flashColorCharcoal;

  /// No description provided for @flashAnimationLabel.
  ///
  /// In en, this message translates to:
  /// **'Number Animation'**
  String get flashAnimationLabel;

  /// No description provided for @flashAnimFade.
  ///
  /// In en, this message translates to:
  /// **'Smooth Fade'**
  String get flashAnimFade;

  /// No description provided for @flashAnimFadeScale.
  ///
  /// In en, this message translates to:
  /// **'Fade + Scale'**
  String get flashAnimFadeScale;

  /// No description provided for @flashAnimFadeSlide.
  ///
  /// In en, this message translates to:
  /// **'Fade + Slide'**
  String get flashAnimFadeSlide;

  /// No description provided for @flashAnimInstant.
  ///
  /// In en, this message translates to:
  /// **'Instant (No Animation)'**
  String get flashAnimInstant;

  /// No description provided for @flashSoundProfileLabel.
  ///
  /// In en, this message translates to:
  /// **'Flash Sound Style'**
  String get flashSoundProfileLabel;

  /// No description provided for @flashSoundWood.
  ///
  /// In en, this message translates to:
  /// **'Classic Wood Tick'**
  String get flashSoundWood;

  /// No description provided for @flashSoundBeep.
  ///
  /// In en, this message translates to:
  /// **'Digital Beep'**
  String get flashSoundBeep;

  /// No description provided for @flashSoundClick.
  ///
  /// In en, this message translates to:
  /// **'Metronome Click'**
  String get flashSoundClick;

  /// No description provided for @flashSoundMarimba.
  ///
  /// In en, this message translates to:
  /// **'Zen Marimba Bell'**
  String get flashSoundMarimba;

  /// No description provided for @flashSoundSilent.
  ///
  /// In en, this message translates to:
  /// **'Silent'**
  String get flashSoundSilent;

  /// No description provided for @flashCueSoundsTitle.
  ///
  /// In en, this message translates to:
  /// **'Start & Finish Cues'**
  String get flashCueSoundsTitle;

  /// No description provided for @flashCueSoundsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Play a short cue when numbers begin and end.'**
  String get flashCueSoundsSubtitle;

  /// No description provided for @studioBeamDot.
  ///
  /// In en, this message translates to:
  /// **'Beam Dots'**
  String get studioBeamDot;

  /// No description provided for @studioNumberText.
  ///
  /// In en, this message translates to:
  /// **'Board Numbers'**
  String get studioNumberText;

  /// No description provided for @studioZeroDigit.
  ///
  /// In en, this message translates to:
  /// **'Zero Digits'**
  String get studioZeroDigit;

  /// No description provided for @studioPlaceLabel.
  ///
  /// In en, this message translates to:
  /// **'Place Labels'**
  String get studioPlaceLabel;

  /// No description provided for @studioUnitLabel.
  ///
  /// In en, this message translates to:
  /// **'Ones Label'**
  String get studioUnitLabel;

  /// No description provided for @studioBoardSurface.
  ///
  /// In en, this message translates to:
  /// **'Board Surface'**
  String get studioBoardSurface;

  /// No description provided for @studioBoardSurfaceNote.
  ///
  /// In en, this message translates to:
  /// **'Changes only the abacus backdrop, not app theme.'**
  String get studioBoardSurfaceNote;

  /// No description provided for @studioUnsavedTitle.
  ///
  /// In en, this message translates to:
  /// **'Discard unsaved edits?'**
  String get studioUnsavedTitle;

  /// No description provided for @studioUnsavedBody.
  ///
  /// In en, this message translates to:
  /// **'Your Studio changes have not been saved yet.'**
  String get studioUnsavedBody;

  /// No description provided for @studioDiscardAction.
  ///
  /// In en, this message translates to:
  /// **'Discard'**
  String get studioDiscardAction;

  /// No description provided for @stickerCatCartoonAnime.
  ///
  /// In en, this message translates to:
  /// **'Cartoon & Anime'**
  String get stickerCatCartoonAnime;

  /// No description provided for @stickerCatStudy.
  ///
  /// In en, this message translates to:
  /// **'Study & Math'**
  String get stickerCatStudy;

  /// No description provided for @onboardingWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Abacus Mind'**
  String get onboardingWelcomeTitle;

  /// No description provided for @onboardingStep1Subtitle.
  ///
  /// In en, this message translates to:
  /// **'Pick your language and favorite abacus look before you start.'**
  String get onboardingStep1Subtitle;

  /// No description provided for @onboardingChooseAbacus.
  ///
  /// In en, this message translates to:
  /// **'Choose Bead Shape & Abacus Colors'**
  String get onboardingChooseAbacus;

  /// No description provided for @onboardingNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get onboardingNext;

  /// No description provided for @onboardingStickersTitle.
  ///
  /// In en, this message translates to:
  /// **'Add Stickers to Your Abacus?'**
  String get onboardingStickersTitle;

  /// No description provided for @onboardingStickersBody.
  ///
  /// In en, this message translates to:
  /// **'Open the Studio to pick and place stickers behind the rods, or skip and start right away.'**
  String get onboardingStickersBody;

  /// No description provided for @onboardingOpenStudioStickers.
  ///
  /// In en, this message translates to:
  /// **'Add Stickers in Studio'**
  String get onboardingOpenStudioStickers;

  /// No description provided for @onboardingSkipAndStart.
  ///
  /// In en, this message translates to:
  /// **'Save & Start'**
  String get onboardingSkipAndStart;

  /// No description provided for @flashTabTraining.
  ///
  /// In en, this message translates to:
  /// **'Training'**
  String get flashTabTraining;

  /// No description provided for @flashTabChallenge.
  ///
  /// In en, this message translates to:
  /// **'Challenge'**
  String get flashTabChallenge;

  /// No description provided for @flashTrainingModeHint.
  ///
  /// In en, this message translates to:
  /// **'Mental flash: a ? appears after numbers. Tap to reveal the answer, then hold 2s for the next question.'**
  String get flashTrainingModeHint;

  /// No description provided for @flashChallengeModeHint.
  ///
  /// In en, this message translates to:
  /// **'Answer with the bottom keyboard or Soroban. Correct auto-advances; wrong offers step-by-step walkthrough.'**
  String get flashChallengeModeHint;

  /// No description provided for @startFlashTraining.
  ///
  /// In en, this message translates to:
  /// **'Start Mental Training'**
  String get startFlashTraining;

  /// No description provided for @flashTapToReveal.
  ///
  /// In en, this message translates to:
  /// **'Tap anywhere to reveal the answer'**
  String get flashTapToReveal;

  /// No description provided for @flashHoldTwoSecondsNext.
  ///
  /// In en, this message translates to:
  /// **'Hold for 2 seconds for next problem'**
  String get flashHoldTwoSecondsNext;

  /// No description provided for @watchWalkthrough.
  ///
  /// In en, this message translates to:
  /// **'Watch on Abacus'**
  String get watchWalkthrough;

  /// No description provided for @walkthroughSkipNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get walkthroughSkipNext;

  /// No description provided for @opGroupAddSubRules.
  ///
  /// In en, this message translates to:
  /// **'Add / Sub (Rules)'**
  String get opGroupAddSubRules;

  /// No description provided for @opGroupMultiply.
  ///
  /// In en, this message translates to:
  /// **'Multiply'**
  String get opGroupMultiply;

  /// No description provided for @opGroupDivide.
  ///
  /// In en, this message translates to:
  /// **'Divide'**
  String get opGroupDivide;

  /// No description provided for @multFirstDigitsLabel.
  ///
  /// In en, this message translates to:
  /// **'First number digits'**
  String get multFirstDigitsLabel;

  /// No description provided for @multSecondDigitsLabel.
  ///
  /// In en, this message translates to:
  /// **'Second number digits'**
  String get multSecondDigitsLabel;

  /// No description provided for @divDividendDigitsLabel.
  ///
  /// In en, this message translates to:
  /// **'Dividend digits'**
  String get divDividendDigitsLabel;

  /// No description provided for @divDivisorDigitsLabel.
  ///
  /// In en, this message translates to:
  /// **'Divisor digits'**
  String get divDivisorDigitsLabel;

  /// No description provided for @divAllowDecimalsTitle.
  ///
  /// In en, this message translates to:
  /// **'Allow Decimals'**
  String get divAllowDecimalsTitle;

  /// No description provided for @divAllowDecimalsSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Clean terminating decimals (1–2 places) with decimal dot marker on the abacus.'**
  String get divAllowDecimalsSubtitle;

  /// No description provided for @examStudioTitle.
  ///
  /// In en, this message translates to:
  /// **'Exam Sheet Studio'**
  String get examStudioTitle;

  /// No description provided for @examStudioSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Design custom printable PDF exams & answer keys'**
  String get examStudioSubtitle;

  /// No description provided for @examNewBlank.
  ///
  /// In en, this message translates to:
  /// **'New Exam Sheet'**
  String get examNewBlank;

  /// No description provided for @examTemplatesSection.
  ///
  /// In en, this message translates to:
  /// **'Ready-Made Templates'**
  String get examTemplatesSection;

  /// No description provided for @examSavedSection.
  ///
  /// In en, this message translates to:
  /// **'Saved Exams'**
  String get examSavedSection;

  /// No description provided for @examEmptySaved.
  ///
  /// In en, this message translates to:
  /// **'No saved exams yet. Start from a template or create a new sheet.'**
  String get examEmptySaved;

  /// No description provided for @examDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Duplicate'**
  String get examDuplicate;

  /// No description provided for @examReopen.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get examReopen;

  /// No description provided for @examDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get examDelete;

  /// No description provided for @examSave.
  ///
  /// In en, this message translates to:
  /// **'Save Exam'**
  String get examSave;

  /// No description provided for @examSavedDone.
  ///
  /// In en, this message translates to:
  /// **'Exam saved to library'**
  String get examSavedDone;

  /// No description provided for @examStepBasic.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get examStepBasic;

  /// No description provided for @examStepSections.
  ///
  /// In en, this message translates to:
  /// **'Sections'**
  String get examStepSections;

  /// No description provided for @examStepOrder.
  ///
  /// In en, this message translates to:
  /// **'Order'**
  String get examStepOrder;

  /// No description provided for @examStepLayout.
  ///
  /// In en, this message translates to:
  /// **'Layout'**
  String get examStepLayout;

  /// No description provided for @examStepPreview.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get examStepPreview;

  /// No description provided for @examTitleField.
  ///
  /// In en, this message translates to:
  /// **'Exam Title'**
  String get examTitleField;

  /// No description provided for @examShowStudentLine.
  ///
  /// In en, this message translates to:
  /// **'Show Student Name Field'**
  String get examShowStudentLine;

  /// No description provided for @examStudentName.
  ///
  /// In en, this message translates to:
  /// **'Student Name (optional)'**
  String get examStudentName;

  /// No description provided for @examTrainerName.
  ///
  /// In en, this message translates to:
  /// **'Trainer / Teacher Name'**
  String get examTrainerName;

  /// No description provided for @examDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get examDate;

  /// No description provided for @examShowDate.
  ///
  /// In en, this message translates to:
  /// **'Show Date Field'**
  String get examShowDate;

  /// No description provided for @examClassGroup.
  ///
  /// In en, this message translates to:
  /// **'Class / Group'**
  String get examClassGroup;

  /// No description provided for @examGradeLevel.
  ///
  /// In en, this message translates to:
  /// **'Grade / Level'**
  String get examGradeLevel;

  /// No description provided for @examDuration.
  ///
  /// In en, this message translates to:
  /// **'Duration (minutes)'**
  String get examDuration;

  /// No description provided for @examInstructions.
  ///
  /// In en, this message translates to:
  /// **'Instructions'**
  String get examInstructions;

  /// No description provided for @examSchoolName.
  ///
  /// In en, this message translates to:
  /// **'School / Academy Name'**
  String get examSchoolName;

  /// No description provided for @examTotalModeAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto Total'**
  String get examTotalModeAuto;

  /// No description provided for @examTotalModeQuota.
  ///
  /// In en, this message translates to:
  /// **'Fixed Quota'**
  String get examTotalModeQuota;

  /// No description provided for @examTargetTotal.
  ///
  /// In en, this message translates to:
  /// **'Target Questions'**
  String get examTargetTotal;

  /// No description provided for @examAllocated.
  ///
  /// In en, this message translates to:
  /// **'Allocated'**
  String get examAllocated;

  /// No description provided for @examRemaining.
  ///
  /// In en, this message translates to:
  /// **'Remaining'**
  String get examRemaining;

  /// No description provided for @examDistributeRemaining.
  ///
  /// In en, this message translates to:
  /// **'Distribute Remaining'**
  String get examDistributeRemaining;

  /// No description provided for @examSyncTotal.
  ///
  /// In en, this message translates to:
  /// **'Sync Total'**
  String get examSyncTotal;

  /// No description provided for @examAddSection.
  ///
  /// In en, this message translates to:
  /// **'Add Section'**
  String get examAddSection;

  /// No description provided for @examSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'Section Title'**
  String get examSectionTitle;

  /// No description provided for @examSectionInstructions.
  ///
  /// In en, this message translates to:
  /// **'Section Instructions'**
  String get examSectionInstructions;

  /// No description provided for @examCatAddition.
  ///
  /// In en, this message translates to:
  /// **'Mental Arithmetic (+/−)'**
  String get examCatAddition;

  /// No description provided for @examCatSubtraction.
  ///
  /// In en, this message translates to:
  /// **'Subtraction'**
  String get examCatSubtraction;

  /// No description provided for @examCatMultiplication.
  ///
  /// In en, this message translates to:
  /// **'Multiplication'**
  String get examCatMultiplication;

  /// No description provided for @examCatDivision.
  ///
  /// In en, this message translates to:
  /// **'Division'**
  String get examCatDivision;

  /// No description provided for @examCatMixed.
  ///
  /// In en, this message translates to:
  /// **'Mixed'**
  String get examCatMixed;

  /// No description provided for @examDisplayInherit.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get examDisplayInherit;

  /// No description provided for @examDisplayVertical.
  ///
  /// In en, this message translates to:
  /// **'Vertical'**
  String get examDisplayVertical;

  /// No description provided for @examDisplayHorizontal.
  ///
  /// In en, this message translates to:
  /// **'Horizontal'**
  String get examDisplayHorizontal;

  /// No description provided for @examPlacementAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto Flow'**
  String get examPlacementAuto;

  /// No description provided for @examPlacementNewCol.
  ///
  /// In en, this message translates to:
  /// **'New Column'**
  String get examPlacementNewCol;

  /// No description provided for @examPlacementFullWidth.
  ///
  /// In en, this message translates to:
  /// **'Full Width'**
  String get examPlacementFullWidth;

  /// No description provided for @examPlacementNewPage.
  ///
  /// In en, this message translates to:
  /// **'New Page'**
  String get examPlacementNewPage;

  /// No description provided for @examSectionOrderTab.
  ///
  /// In en, this message translates to:
  /// **'Section Order'**
  String get examSectionOrderTab;

  /// No description provided for @examIndividualOrderTab.
  ///
  /// In en, this message translates to:
  /// **'Questions'**
  String get examIndividualOrderTab;

  /// No description provided for @examRegenerateAll.
  ///
  /// In en, this message translates to:
  /// **'Regenerate All'**
  String get examRegenerateAll;

  /// No description provided for @examNumberingContinuous.
  ///
  /// In en, this message translates to:
  /// **'Continuous (1..N)'**
  String get examNumberingContinuous;

  /// No description provided for @examNumberingPerSection.
  ///
  /// In en, this message translates to:
  /// **'Restart Per Section'**
  String get examNumberingPerSection;

  /// No description provided for @examLayoutTab.
  ///
  /// In en, this message translates to:
  /// **'Page Layout'**
  String get examLayoutTab;

  /// No description provided for @examDesignTab.
  ///
  /// In en, this message translates to:
  /// **'Design & Brand'**
  String get examDesignTab;

  /// No description provided for @examPaperSize.
  ///
  /// In en, this message translates to:
  /// **'Paper Size'**
  String get examPaperSize;

  /// No description provided for @examOrientation.
  ///
  /// In en, this message translates to:
  /// **'Orientation'**
  String get examOrientation;

  /// No description provided for @examPortrait.
  ///
  /// In en, this message translates to:
  /// **'Portrait'**
  String get examPortrait;

  /// No description provided for @examLandscape.
  ///
  /// In en, this message translates to:
  /// **'Landscape'**
  String get examLandscape;

  /// No description provided for @examLayoutStyle.
  ///
  /// In en, this message translates to:
  /// **'Layout Style'**
  String get examLayoutStyle;

  /// No description provided for @examLayoutSingle.
  ///
  /// In en, this message translates to:
  /// **'1 Column'**
  String get examLayoutSingle;

  /// No description provided for @examLayoutTwo.
  ///
  /// In en, this message translates to:
  /// **'2 Columns'**
  String get examLayoutTwo;

  /// No description provided for @examLayoutThree.
  ///
  /// In en, this message translates to:
  /// **'3 Columns'**
  String get examLayoutThree;

  /// No description provided for @examLayoutGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid'**
  String get examLayoutGrid;

  /// No description provided for @examLayoutMental.
  ///
  /// In en, this message translates to:
  /// **'Mental Columns'**
  String get examLayoutMental;

  /// No description provided for @examLayoutMixed.
  ///
  /// In en, this message translates to:
  /// **'Mixed'**
  String get examLayoutMixed;

  /// No description provided for @examMargins.
  ///
  /// In en, this message translates to:
  /// **'Margins (mm)'**
  String get examMargins;

  /// No description provided for @examColumnGap.
  ///
  /// In en, this message translates to:
  /// **'Column Gap (mm)'**
  String get examColumnGap;

  /// No description provided for @examQuestionGap.
  ///
  /// In en, this message translates to:
  /// **'Question Gap (mm)'**
  String get examQuestionGap;

  /// No description provided for @examFontSize.
  ///
  /// In en, this message translates to:
  /// **'Font Size (pt)'**
  String get examFontSize;

  /// No description provided for @examGridColumns.
  ///
  /// In en, this message translates to:
  /// **'Grid Columns'**
  String get examGridColumns;

  /// No description provided for @examAnswerBoxStyle.
  ///
  /// In en, this message translates to:
  /// **'Answer Style'**
  String get examAnswerBoxStyle;

  /// No description provided for @examShowPageNumbers.
  ///
  /// In en, this message translates to:
  /// **'Show Page Numbers'**
  String get examShowPageNumbers;

  /// No description provided for @examShowBorders.
  ///
  /// In en, this message translates to:
  /// **'Show Question Borders'**
  String get examShowBorders;

  /// No description provided for @examShowSeparators.
  ///
  /// In en, this message translates to:
  /// **'Section Spacing'**
  String get examShowSeparators;

  /// No description provided for @examShowScoreBox.
  ///
  /// In en, this message translates to:
  /// **'Show Score Box'**
  String get examShowScoreBox;

  /// No description provided for @examTemplateMinimal.
  ///
  /// In en, this message translates to:
  /// **'Minimal Educational'**
  String get examTemplateMinimal;

  /// No description provided for @examTemplateProfessional.
  ///
  /// In en, this message translates to:
  /// **'Professional Exam'**
  String get examTemplateProfessional;

  /// No description provided for @examTemplateChildFriendly.
  ///
  /// In en, this message translates to:
  /// **'Child-Friendly'**
  String get examTemplateChildFriendly;

  /// No description provided for @examTemplateMental.
  ///
  /// In en, this message translates to:
  /// **'Mental Arithmetic'**
  String get examTemplateMental;

  /// No description provided for @examTemplateCompetition.
  ///
  /// In en, this message translates to:
  /// **'Competition Exam'**
  String get examTemplateCompetition;

  /// No description provided for @examLogoPlacement.
  ///
  /// In en, this message translates to:
  /// **'Logo Placement'**
  String get examLogoPlacement;

  /// No description provided for @examPickCustomLogo.
  ///
  /// In en, this message translates to:
  /// **'Pick Logo Image'**
  String get examPickCustomLogo;

  /// No description provided for @examUseAppLogo.
  ///
  /// In en, this message translates to:
  /// **'Use App Logo'**
  String get examUseAppLogo;

  /// No description provided for @examFooterText.
  ///
  /// In en, this message translates to:
  /// **'Footer Text'**
  String get examFooterText;

  /// No description provided for @examExportQuestionsOnly.
  ///
  /// In en, this message translates to:
  /// **'Questions Only'**
  String get examExportQuestionsOnly;

  /// No description provided for @examExportWithAnswers.
  ///
  /// In en, this message translates to:
  /// **'With Answers'**
  String get examExportWithAnswers;

  /// No description provided for @examExportAnswerKey.
  ///
  /// In en, this message translates to:
  /// **'Answer Key'**
  String get examExportAnswerKey;

  /// No description provided for @examExportBoth.
  ///
  /// In en, this message translates to:
  /// **'Exam + Key'**
  String get examExportBoth;

  /// No description provided for @examPrint.
  ///
  /// In en, this message translates to:
  /// **'Print'**
  String get examPrint;

  /// No description provided for @examSharePdf.
  ///
  /// In en, this message translates to:
  /// **'Share / Save PDF'**
  String get examSharePdf;

  /// No description provided for @examTestSample.
  ///
  /// In en, this message translates to:
  /// **'Preview 3 Samples'**
  String get examTestSample;

  /// No description provided for @examUseAbacusRules.
  ///
  /// In en, this message translates to:
  /// **'Use Abacus (Soroban) Rules'**
  String get examUseAbacusRules;

  /// No description provided for @examUseCustomRange.
  ///
  /// In en, this message translates to:
  /// **'Custom Min / Max Range'**
  String get examUseCustomRange;

  /// No description provided for @examOperandCount.
  ///
  /// In en, this message translates to:
  /// **'Operands / Rows'**
  String get examOperandCount;

  /// No description provided for @examCarryMode.
  ///
  /// In en, this message translates to:
  /// **'Carry Constraint'**
  String get examCarryMode;

  /// No description provided for @examBorrowMode.
  ///
  /// In en, this message translates to:
  /// **'Borrow Constraint'**
  String get examBorrowMode;

  /// No description provided for @examConstraintAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get examConstraintAny;

  /// No description provided for @examConstraintNone.
  ///
  /// In en, this message translates to:
  /// **'No Carry/Borrow'**
  String get examConstraintNone;

  /// No description provided for @examConstraintRequire.
  ///
  /// In en, this message translates to:
  /// **'Require'**
  String get examConstraintRequire;

  /// No description provided for @examDivisionMode.
  ///
  /// In en, this message translates to:
  /// **'Division Type'**
  String get examDivisionMode;

  /// No description provided for @examDivExact.
  ///
  /// In en, this message translates to:
  /// **'Exact'**
  String get examDivExact;

  /// No description provided for @examDivDecimal.
  ///
  /// In en, this message translates to:
  /// **'Decimals'**
  String get examDivDecimal;

  /// No description provided for @examDivRemainder.
  ///
  /// In en, this message translates to:
  /// **'Remainder'**
  String get examDivRemainder;

  /// No description provided for @examAllowNegInter.
  ///
  /// In en, this message translates to:
  /// **'Allow negative intermediate'**
  String get examAllowNegInter;

  /// No description provided for @examAllowNegResult.
  ///
  /// In en, this message translates to:
  /// **'Allow negative result'**
  String get examAllowNegResult;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ar', 'de', 'en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'de':
      return AppLocalizationsDe();
    case 'en':
      return AppLocalizationsEn();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
