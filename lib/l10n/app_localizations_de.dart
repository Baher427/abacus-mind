// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for German (`de`).
class AppLocalizationsDe extends AppLocalizations {
  AppLocalizationsDe([String locale = 'de']) : super(locale);

  @override
  String get appTitle => 'Abacus Mind';

  @override
  String get appSubtitle => 'Japanischer Abakus • Offline';

  @override
  String get noAdsBadge => 'Werbefrei';

  @override
  String get playAndLearn => 'Spielen & Lernen';

  @override
  String get customizeAndProgress => 'Designs & Fortschritt';

  @override
  String statSolved(int count) {
    return '$count gelöst';
  }

  @override
  String statLessons(int done, int total) {
    return '$done/$total Lektionen';
  }

  @override
  String statBadges(int done, int total) {
    return '$done/$total Abzeichen';
  }

  @override
  String get freeMode => 'Freier Modus';

  @override
  String get freeModeSubtitle =>
      'Querformat mit 13 Stangen & Schritt-für-Schritt-Löser';

  @override
  String get tutorial => 'Lernen';

  @override
  String tutorialSubtitle(int done, int total) {
    return '7 interaktive Module ($done / $total fertig)';
  }

  @override
  String get challengeMode => 'Challenge';

  @override
  String get challengeModeSubtitle =>
      'Vertikale Kolonnen (bis 15 Zeilen) auf Zeit';

  @override
  String get relaxMode => 'Entspannt';

  @override
  String get relaxModeSubtitle => 'Ruhiges Üben ohne Zeitdruck mit Hinweisen';

  @override
  String get themes => 'Designs & Perlen';

  @override
  String get badges => 'Abzeichen';

  @override
  String badgesUnlocked(int done, int total) {
    return '$done / $total erreicht';
  }

  @override
  String get settings => 'Einstellungen';

  @override
  String get guideAndInfo => 'Anleitung & Info';

  @override
  String get guideSubtitle => 'Komplemente & Hilfe';

  @override
  String get done => 'Fertig';

  @override
  String get active => 'Aktiv';

  @override
  String get apply => 'Wählen';

  @override
  String get cancel => 'Abbrechen';

  @override
  String get reset => 'Zurücksetzen';

  @override
  String get clear => 'Leeren';

  @override
  String get zero => '0';

  @override
  String get skip => 'Weiter';

  @override
  String get hint => 'Hinweis';

  @override
  String get showHint => 'Hinweis zeigen';

  @override
  String get hideHint => 'Hinweis ausblenden';

  @override
  String get nextStep => 'Nächster Schritt';

  @override
  String get prev => 'Zurück';

  @override
  String get finishModule => 'Modul beenden';

  @override
  String get correctWellDone => 'Richtig! Sehr gut.';

  @override
  String get target => 'Ziel';

  @override
  String get exitTarget => 'Beenden';

  @override
  String get currentValue => 'AKTUELLER WERT';

  @override
  String get targetValue => 'ZIELWERT';

  @override
  String yourBoard(String value) {
    return 'Abakus: $value';
  }

  @override
  String rodsLabel(int count) {
    return '$count Stangen';
  }

  @override
  String get chooseRods => 'Anzahl der Stangen';

  @override
  String get solver => 'Löser';

  @override
  String get solverTitle => 'Schritt-für-Schritt Soroban-Löser';

  @override
  String get solverSubtitle =>
      'Bewegungen von links nach rechts mit 5er- und 10er-Komplementen.';

  @override
  String get addPlus => 'Plus (+)';

  @override
  String get subtractMinus => 'Minus (−)';

  @override
  String get firstNumber => 'Erste Zahl';

  @override
  String get secondNumber => 'Zweite Zahl';

  @override
  String get startWalkthrough => 'Starten';

  @override
  String get flipSide => 'Aufgabenseite wechseln';

  @override
  String get rowHighlight => 'Zeile markieren';

  @override
  String get rowCountLabel => 'Zeilen';

  @override
  String rowsShort(int count) {
    return '$count Zeilen';
  }

  @override
  String questionProgress(int current, int total) {
    return 'F $current/$total';
  }

  @override
  String solvedCount(int count) {
    return 'Gelöst: $count';
  }

  @override
  String streakCount(int count) {
    return 'Serie $count';
  }

  @override
  String get standardTab => 'Standard (10 F)';

  @override
  String get customTab => 'Eigene';

  @override
  String get operations => 'Rechenarten';

  @override
  String get difficulty => 'Schwierigkeit';

  @override
  String get easy => 'Leicht';

  @override
  String get medium => 'Mittel';

  @override
  String get hard => 'Schwer';

  @override
  String get numQuestions => 'Anzahl Aufgaben';

  @override
  String get verticalRows => 'Zeilen der vertikalen Spalte';

  @override
  String get startCustomChallenge => 'Challenge starten';

  @override
  String get challengeComplete => 'Challenge beendet';

  @override
  String get newBestRecord => 'Neuer Rekord!';

  @override
  String get score => 'Punkte';

  @override
  String get accuracy => 'Genauigkeit';

  @override
  String get skipped => 'Übersprungen';

  @override
  String get time => 'Zeit';

  @override
  String get playAgain => 'Nochmal';

  @override
  String get bestNone => 'Best: —';

  @override
  String get beadShape => 'Perlenform';

  @override
  String get shapeBiconical => 'Klassisches Holz';

  @override
  String get shapeRoundedWood => 'Glatt rund';

  @override
  String get shapeKidsMontessori => 'Bunt für Kinder';

  @override
  String get shapeModernCeramic => 'Moderne Keramik';

  @override
  String get shapeGlassCrystal => 'Kristallglas';

  @override
  String get sectionWood => 'Holz (7)';

  @override
  String get sectionGlass => 'Glas (7)';

  @override
  String get sectionCeramic => 'Keramik (7)';

  @override
  String get language => 'Sprache';

  @override
  String get questionSideTitle => 'Position der Aufgabenspalte';

  @override
  String get questionSideRight => 'Rechts';

  @override
  String get questionSideLeft => 'Links';

  @override
  String get rowHighlightTitle => 'Zeilen-Hervorhebung';

  @override
  String get rowHighlightSubtitle =>
      'Markiert die aktive Zeile bei langen Spalten';

  @override
  String get soundTitle => 'Holzperlen-Klickton';

  @override
  String get soundSubtitle => 'Verzögerungsfreier Holz-Klick beim Bewegen';

  @override
  String get hapticsTitle => 'Vibration';

  @override
  String get hapticsSubtitle => 'Sanftes Feedback beim Verschieben';

  @override
  String get readoutTitle => 'Zahlenwerte anzeigen';

  @override
  String get readoutSubtitle => 'Zeigt Ziffern und Gesamtwert live an';

  @override
  String get placeValuesTitle => 'Stellenwerte anzeigen';

  @override
  String get placeValuesSubtitle => 'Zeigt 1, 10, 100, 1K über den Stangen';

  @override
  String get defaultRodsTitle => 'Standard-Stangen (Freier Modus)';

  @override
  String get defaultRodsSubtitle => 'Wähle bis zu 13 Stangen.';

  @override
  String get resetProgressTitle => 'Fortschritt zurücksetzen';

  @override
  String get resetProgressSubtitle =>
      'Löscht Lektionen, Rekorde, Abzeichen und Statistiken';

  @override
  String get resetDialogBody =>
      'Löscht Lektionen, Rekorde, Abzeichen und Statistiken. Design und Sprache bleiben erhalten.';

  @override
  String get progressResetDone => 'Fortschritt zurückgesetzt.';

  @override
  String get opAddition => 'Addition';

  @override
  String get opSubtraction => 'Subtraktion';

  @override
  String get opVerticalChain => 'Vertikale Spalte';

  @override
  String get opMult1 => '1-stellige Mult.';

  @override
  String get opMult2 => '2-stellige Mult.';

  @override
  String get opDivision => 'Division';

  @override
  String get opMixed => 'Gemischt';

  @override
  String badgeUnlockedBanner(String title) {
    return 'Abzeichen erreicht: $title';
  }

  @override
  String get allTab => 'Alle';

  @override
  String get learningTab => 'Lernen';

  @override
  String get practiceTab => 'Üben';

  @override
  String get masteryTab => 'Meister';

  @override
  String get collectionTab => 'Sammlung';

  @override
  String get yourLearningProgress => 'Dein Lernfortschritt';

  @override
  String stepsProgress(int done, int total) {
    return '$done / $total Schritte';
  }

  @override
  String get guideAboutTitle => 'Über den japanischen Soroban';

  @override
  String get guideAboutBody =>
      'Ein moderner Soroban besitzt pro Stange 1 obere Perle (Wert 5) und 4 untere Perlen (Wert 1). Weiße Punkte markieren Einer, Tausender, Millionen und Milliarden.';

  @override
  String get guideSmallFriends => 'Kleine Freunde (5er-Komplemente)';

  @override
  String get guideBigFriends => 'Große Freunde (10er-Komplemente)';

  @override
  String get guideOfflineTitle => '100 % Offline & Privat';

  @override
  String get guideOfflineBody =>
      'Keine Werbung, kein Tracking, kein Internetzugriff nötig. Alle Daten bleiben lokal auf deinem Gerät.';

  @override
  String get boardControlsHint =>
      'Tippen oder wischen • Taste 0 erscheint ab > 0';

  @override
  String goalChip(String value) {
    return 'Ziel: $value';
  }

  @override
  String stepHeader(int current, int total) {
    return 'SCHRITT $current VON $total';
  }

  @override
  String get checkAnswer => 'Prüfen';

  @override
  String get tryAgain => 'Prüfe die Perlen';

  @override
  String get confirmAnswerTitle => 'Antwort-Button ✓';

  @override
  String get confirmAnswerSubtitle =>
      'Tippe ✓ zum Prüfen ohne versehentliches Überspringen';

  @override
  String get livePreviewHint => 'Perlen hier schieben zum Testen';

  @override
  String get navHome => 'Start';

  @override
  String get navFlash => 'Flash';

  @override
  String get navExams => 'Prüfungen';

  @override
  String get navBadges => 'Abzeichen';

  @override
  String get navSettings => 'Optionen';

  @override
  String get settingsSectionAppearance => 'Erscheinungsbild';

  @override
  String get settingsSectionPractice => 'Training & Soroban';

  @override
  String get settingsSectionAudio => 'Audio & Haptik';

  @override
  String get settingsSectionGuide => 'Hilfe & Daten';

  @override
  String get uiFontSizeTitle => 'Schriftgröße';

  @override
  String get uiFontSizeSubtitle => 'Menüs und Beschriftungen bequem skalieren';

  @override
  String get fontSmall => 'Klein';

  @override
  String get fontNormal => 'Normal';

  @override
  String get fontLarge => 'Groß';

  @override
  String get fontXLarge => 'XL';

  @override
  String get themesSubtitle => 'Holz, Glas, Keramik & Perlenformen';

  @override
  String get progressSummaryTitle => 'Fortschritt';

  @override
  String get bestFlashStreakLabel => 'Bester Flash';

  @override
  String get lessonsShortLabel => 'Lektionen';

  @override
  String get solvedShortLabel => 'Gelöst';

  @override
  String get flashTitle => 'Flash Anzan';

  @override
  String get flashSubtitle => 'Schnelles Kopfrechnen mit präzisem Takt';

  @override
  String get flashPresets => 'Vorlagen';

  @override
  String get presetBeginner => 'Anfänger';

  @override
  String get presetIntermediate => 'Mittel';

  @override
  String get presetPro => 'Profi';

  @override
  String get presetMaster => 'Meister';

  @override
  String get digitsLabel => 'Stellen';

  @override
  String get digitsFixed => 'Fest';

  @override
  String get digitsMixed => 'Gemischt bis';

  @override
  String get placeOnes => 'Einer (1)';

  @override
  String get placeTens => 'Zehner (2)';

  @override
  String get placeHundreds => 'Hunderter (3)';

  @override
  String get placeThousands => 'Tausender (4)';

  @override
  String get placeTenThousands => '10T (5)';

  @override
  String get placeHundredThousands => '100T (6)';

  @override
  String get ruleModeLabel => 'Rechenregel';

  @override
  String get ruleDirectOnly => 'Nur Direkt';

  @override
  String get ruleSmallFriends => 'Kleine Freunde (5)';

  @override
  String get ruleBigFriends => 'Große Freunde (10)';

  @override
  String get ruleAllRules => 'Alle Regeln';

  @override
  String get selectFriends => 'Freunde wählen';

  @override
  String get combo510Label => '5+10 Kombi einbeziehen';

  @override
  String get opAddOnly => 'Plus (+)';

  @override
  String get opAddSub => 'Plus & Minus (+/−)';

  @override
  String get flashCountLabel => 'Zahlen pro Flash';

  @override
  String get flashSpeedLabel => 'Tempo';

  @override
  String flashSpeedValue(String seconds) {
    return '$seconds s';
  }

  @override
  String get sessionTypeLabel => 'Sitzung';

  @override
  String get sessionEndless => 'Endlos';

  @override
  String get sessionFixed => 'Feste Serie';

  @override
  String get flashInputLabel => 'Eingabe';

  @override
  String get inputKeypad => 'Tastenfeld';

  @override
  String get inputSoroban => 'Soroban';

  @override
  String get flashColorLabel => 'Zahlenfarbe';

  @override
  String get colorNeonGreen => 'Neongrün';

  @override
  String get colorCrispWhite => 'Weiß';

  @override
  String get colorWarmGold => 'Gold';

  @override
  String get antiConfusionTitle => 'Anti-Verwechslungs-Pause';

  @override
  String get antiConfusionSubtitle => 'Leerer Takt & Puls bei gleichen Zahlen';

  @override
  String get flashTickTitle => 'Holz-Tickton';

  @override
  String get flashTickSubtitle => 'Synchroner Tick bei jeder Zahl';

  @override
  String get startFlash => 'Flash starten';

  @override
  String get enterYourAnswer => 'Antwort eingeben';

  @override
  String get sequenceReview => 'Verlauf ansehen';

  @override
  String get replaySlower => 'Langsamer zeigen';

  @override
  String get nextFlash => 'Nächster Flash';

  @override
  String correctAnswerIs(String value) {
    return 'Lösung: $value';
  }

  @override
  String yourAnswerIs(String value) {
    return 'Deine Eingabe: $value';
  }

  @override
  String get flashSessionSummary => 'Sitzung beendet';

  @override
  String get timerModeLabel => 'Timer';

  @override
  String get timerOpen => 'Offene Zeit';

  @override
  String get timerPerQuestion => 'Pro Aufgabe';

  @override
  String secondsShort(int sec) {
    return '$sec s';
  }

  @override
  String get relaxConfigTitle => 'Entspannt-Optionen';

  @override
  String get configRulesLabel => 'Regeln & Stellen';

  @override
  String get timeUp => 'Zeit um!';

  @override
  String flashRunningTotal(String value) {
    return 'Summe: $value';
  }

  @override
  String get startReady => 'Bereit...';

  @override
  String get placeMillions => 'Millionen (7)';

  @override
  String get placeTenMillions => 'Zehnmillionen (8)';

  @override
  String get placeHundredMillions => 'Hundertmillionen (9)';

  @override
  String get addFriendsLabel => 'Plus (+)';

  @override
  String get subFriendsLabel => 'Minus (−)';

  @override
  String get selectAll => 'Alle';

  @override
  String get sectionWood10 => 'Holz (10)';

  @override
  String get sectionGlass10 => 'Glas (10)';

  @override
  String get sectionCeramic10 => 'Keramik (10)';

  @override
  String get sectionStickers => 'Sticker (450)';

  @override
  String get sectionStudio => 'Studio';

  @override
  String get stickerNone => 'Keine';

  @override
  String get stickerPlacement => 'Sticker-Position';

  @override
  String get placementCenter => 'Mitte';

  @override
  String get placementCorners => 'Ecken';

  @override
  String get placementAccent => 'Eck-Abzeichen';

  @override
  String get placementHidden => 'Aus';

  @override
  String get stickerOpacity => 'Deckkraft';

  @override
  String get stickerCatAnimals => 'Tiere';

  @override
  String get stickerCatNature => 'Natur';

  @override
  String get stickerCatSpace => 'Weltraum';

  @override
  String get stickerCatSweets => 'Süßes & Obst';

  @override
  String get stickerCatJapanese => 'Japan';

  @override
  String get stickerCatAwards => 'Preise';

  @override
  String get studioTitle => 'Eigenes Design-Studio';

  @override
  String get studioDesignName => 'Design-Name';

  @override
  String get studioMaterialBase => 'Material';

  @override
  String get studioSaveDesign => 'Speichern & nutzen';

  @override
  String get studioSavedDesigns => 'Gespeicherte Designs';

  @override
  String get studioNoDesigns => 'Noch keine eigenen Designs.';

  @override
  String get studioNewDesign => 'Neu';

  @override
  String get studioFrameOuter => 'Rahmen außen';

  @override
  String get studioFrameInner => 'Rahmen innen';

  @override
  String get studioBackingTop => 'Hintergrund oben';

  @override
  String get studioBackingBottom => 'Hintergrund unten';

  @override
  String get studioBeam => 'Balken';

  @override
  String get studioRods => 'Stangen';

  @override
  String get studioHeavenInactive => 'Himmel (5) aus';

  @override
  String get studioEarthInactive => 'Erde (1) aus';

  @override
  String get studioHeavenActive => 'Himmel (5) an';

  @override
  String get studioEarthActive => 'Erde (1) an';

  @override
  String get studioTouchHighlight => 'Berührung';

  @override
  String get studioDarkMode => 'Dunkler Stil';

  @override
  String get studioSavedToast => 'Design gespeichert!';

  @override
  String get lessonLocked => 'Vorherige Lektion abschließen';

  @override
  String get lessonStageDemo => 'Demo ansehen';

  @override
  String get lessonStagePractice => 'Üben';

  @override
  String lessonStartPractice(int count) {
    return 'Übung starten ($count F)';
  }

  @override
  String get lessonQuestionsPerDrill => 'Aufgaben pro Lektion';

  @override
  String get lessonPlay => 'Start';

  @override
  String get lessonPause => 'Pause';

  @override
  String get lessonReplay => 'Nochmal';

  @override
  String get lessonSlowMode => 'Langsam 0,5×';

  @override
  String get lessonCompleteTitle => 'Lektion fertig!';

  @override
  String get lessonNextUnlocked => 'Nächste Lektion frei';

  @override
  String lessonResumeNote(int done, int total) {
    return 'Fortsetzen ($done/$total)';
  }

  @override
  String get lessonFormulaLabel => 'Regel';

  @override
  String get curriculumTitle => '110 interaktive Lektionen';

  @override
  String get curriculumChapters => '12 Kapitel • Schrittweise';

  @override
  String tutorialSubtitle110(int done, int total) {
    return '12 Kapitel • 110 Lektionen ($done/$total)';
  }

  @override
  String get stickerCatAll => 'Alle / Mix';

  @override
  String get stickerCatHeroes => 'Helden';

  @override
  String get stickerCatCartoon => 'Cartoon';

  @override
  String get stickerCatMathBrain => 'Mathe & Geist';

  @override
  String get studioLayers => 'Ebenen';

  @override
  String get studioColorWheel => 'Farbrad';

  @override
  String get studioRgbHex => 'RGB / HEX';

  @override
  String get studioPalette => 'Palette';

  @override
  String get studioUndo => 'Zurück';

  @override
  String get studioRedo => 'Vor';

  @override
  String get studioTransform => 'Transformieren';

  @override
  String get stickerCatHeroesCartoon => 'Helden & Cartoon';

  @override
  String get stickerCatMotivation => 'Motivation';

  @override
  String get studioToggleOrientation => 'Hoch- / Querformat wechseln';

  @override
  String get directAddOnlyCeilingNote =>
      'Direkt ohne Subtraktion erlaubt maximal 5 feste Zeilen pro Stab. Aktivieren Sie Subtraktion oder wählen Sie 5 Zeilen.';

  @override
  String get enableSubtractionAction => 'Subtraktion aktivieren';

  @override
  String get clampToFiveRowsAction => '5 Zeilen';

  @override
  String get appThemeModeTitle => 'App-Designmodus';

  @override
  String get themeModeLight => 'Hell';

  @override
  String get themeModeDark => 'Dunkel';

  @override
  String get themeModeSystem => 'System';

  @override
  String get appAccentColorTitle => 'App-Akzentfarbe';

  @override
  String get settingsSectionLanguage => 'Sprache';

  @override
  String get languageSeparateNote =>
      'Ein Sprachwechsel setzt das Design nicht zurück.';

  @override
  String get beadVolumeLabel => 'Perlen-Lautstärke';

  @override
  String get flashVolumeLabel => 'Flash-Lautstärke';

  @override
  String get hapticIntensityLabel => 'Vibrationsstärke';

  @override
  String get hapticsUnsupportedNote => 'Kein Vibrationsmotor auf diesem Gerät.';

  @override
  String get hapticsDurationFallbackNote =>
      'Nur abgestufte Dauer möglich (keine Amplitudensteuerung).';

  @override
  String get previewAction => 'Testen';

  @override
  String get exitDialogTitle => 'Abacus Mind beenden?';

  @override
  String get exitDialogBody => 'Möchten Sie die App wirklich schließen?';

  @override
  String get exitAppAction => 'Beenden';

  @override
  String get controlMaintenanceTitle => 'Wartung läuft';

  @override
  String get controlForceUpdateTitle => 'Update erforderlich';

  @override
  String get controlOptionalUpdateTitle => 'Update verfügbar';

  @override
  String get controlOfflineTitle => 'Internetprüfung erforderlich';

  @override
  String controlOfflineBody(int days) {
    return 'Bitte verbinden Sie sich mindestens alle $days Tage einmal mit dem Internet, um Ihre Version zu prüfen, und tippen Sie dann auf Erneut versuchen.';
  }

  @override
  String get controlTamperTitle => 'Nicht verifizierte Kopie';

  @override
  String get controlTamperBody =>
      'Die digitale Signatur dieser App wurde verändert. Bitte installieren Sie nur die offizielle Version.';

  @override
  String get controlUpdateNow => 'Jetzt aktualisieren';

  @override
  String get controlLater => 'Später';

  @override
  String get controlRetry => 'Erneut versuchen';

  @override
  String get controlChecking => 'Wird geprüft...';

  @override
  String get controlOfficialDownload => 'Offizielle Version laden';

  @override
  String get flashColorRed => 'Rot';

  @override
  String get flashColorBlue => 'Blau';

  @override
  String get flashColorGreen => 'Grün';

  @override
  String get flashColorPurple => 'Lila';

  @override
  String get flashColorYellow => 'Gelb';

  @override
  String get flashColorTurquoise => 'Türkis';

  @override
  String get flashColorCharcoal => 'Anthrazit';

  @override
  String get flashAnimationLabel => 'Zahlenanimation';

  @override
  String get flashAnimFade => 'Sanftes Ausblenden';

  @override
  String get flashAnimFadeScale => 'Fade + Skalierung';

  @override
  String get flashAnimFadeSlide => 'Fade + Verschieben';

  @override
  String get flashAnimInstant => 'Sofort (Keine Animation)';

  @override
  String get flashSoundProfileLabel => 'Flash-Klangprofil';

  @override
  String get flashSoundWood => 'Klassischer Holz-Tick';

  @override
  String get flashSoundBeep => 'Digitaler Piepton';

  @override
  String get flashSoundClick => 'Metronom-Klick';

  @override
  String get flashSoundMarimba => 'Zen-Marimba';

  @override
  String get flashSoundSilent => 'Stumm';

  @override
  String get flashCueSoundsTitle => 'Start- & Endsignal';

  @override
  String get flashCueSoundsSubtitle =>
      'Kurzer Ton zu Beginn und Ende der Sequenz.';

  @override
  String get studioBeamDot => 'Balkenpunkte';

  @override
  String get studioNumberText => 'Abakus-Zahlen';

  @override
  String get studioZeroDigit => 'Nullziffern';

  @override
  String get studioPlaceLabel => 'Stellenlabels';

  @override
  String get studioUnitLabel => 'Einer-Label';

  @override
  String get studioBoardSurface => 'Abakus-Hintergrund';

  @override
  String get studioBoardSurfaceNote => 'Ändert nur den Hintergrund des Abakus.';

  @override
  String get studioUnsavedTitle => 'Ungespeicherte Änderungen verwerfen?';

  @override
  String get studioUnsavedBody =>
      'Ihre Studio-Änderungen wurden noch nicht gespeichert.';

  @override
  String get studioDiscardAction => 'Verwerfen';

  @override
  String get stickerCatCartoonAnime => 'Cartoon & Anime';

  @override
  String get stickerCatStudy => 'Lernen & Mathe';

  @override
  String get onboardingWelcomeTitle => 'Willkommen bei Abacus Mind';

  @override
  String get onboardingStep1Subtitle =>
      'Wähle Sprache und Abakus-Design vor dem Start.';

  @override
  String get onboardingChooseAbacus => 'Perlenform & Farben wählen';

  @override
  String get onboardingNext => 'Weiter';

  @override
  String get onboardingStickersTitle => 'Sticker zum Abakus hinzufügen?';

  @override
  String get onboardingStickersBody =>
      'Öffne das Studio, um Sticker hinter den Stäben zu platzieren, oder überspringe diesen Schritt.';

  @override
  String get onboardingOpenStudioStickers => 'Sticker im Studio wählen';

  @override
  String get onboardingSkipAndStart => 'Speichern & Starten';

  @override
  String get flashTabTraining => 'Training';

  @override
  String get flashTabChallenge => 'Challenge';

  @override
  String get flashTrainingModeHint =>
      'Kopfrechnen: Nach den Zahlen erscheint ein ?. Tippen zum Anzeigen, 2s halten für nächste Aufgabe.';

  @override
  String get flashChallengeModeHint =>
      'Antwort per Tastatur oder Abakus. Richtig geht automatisch weiter; falsch zeigt Schritt-für-Schritt.';

  @override
  String get startFlashTraining => 'Training starten';

  @override
  String get flashTapToReveal => 'Tippen, um die Antwort zu zeigen';

  @override
  String get flashHoldTwoSecondsNext => '2 Sekunden gedrückt halten für Weiter';

  @override
  String get watchWalkthrough => 'Auf Abakus zeigen';

  @override
  String get walkthroughSkipNext => 'Weiter';

  @override
  String get opGroupAddSubRules => 'Add / Sub (Regeln)';

  @override
  String get opGroupMultiply => 'Multiplikation';

  @override
  String get opGroupDivide => 'Division';

  @override
  String get multFirstDigitsLabel => 'Stellen 1. Zahl';

  @override
  String get multSecondDigitsLabel => 'Stellen 2. Zahl';

  @override
  String get divDividendDigitsLabel => 'Stellen Dividend';

  @override
  String get divDivisorDigitsLabel => 'Stellen Divisor';

  @override
  String get divAllowDecimalsTitle => 'Dezimalstellen erlauben';

  @override
  String get divAllowDecimalsSubtitle =>
      'Saubere abbrechende Dezimalzahlen (1–2 Stellen) mit Kommamarkierung.';

  @override
  String get examStudioTitle => 'Prüfungsbogen-Studio';

  @override
  String get examStudioSubtitle =>
      'Druckfertige PDF-Prüfungen & Lösungsschlüssel erstellen';

  @override
  String get examNewBlank => 'Neuer Prüfungsbogen';

  @override
  String get examTemplatesSection => 'Vorlagen';

  @override
  String get examSavedSection => 'Gespeicherte Prüfungen';

  @override
  String get examEmptySaved =>
      'Noch keine Prüfungen gespeichert. Starte mit einer Vorlage.';

  @override
  String get examDuplicate => 'Duplizieren';

  @override
  String get examReopen => 'Bearbeiten';

  @override
  String get examDelete => 'Löschen';

  @override
  String get examSave => 'Speichern';

  @override
  String get examSavedDone => 'Prüfung gespeichert';

  @override
  String get examStepBasic => 'Daten';

  @override
  String get examStepSections => 'Abschnitte';

  @override
  String get examStepOrder => 'Reihenfolge';

  @override
  String get examStepLayout => 'Layout';

  @override
  String get examStepPreview => 'Export';

  @override
  String get examTitleField => 'Prüfungstitel';

  @override
  String get examShowStudentLine => 'Schülerfeld anzeigen';

  @override
  String get examStudentName => 'Name (optional)';

  @override
  String get examTrainerName => 'Trainer / Lehrer';

  @override
  String get examDate => 'Datum';

  @override
  String get examShowDate => 'Datum anzeigen';

  @override
  String get examClassGroup => 'Klasse / Gruppe';

  @override
  String get examGradeLevel => 'Stufe / Niveau';

  @override
  String get examDuration => 'Dauer (Minuten)';

  @override
  String get examInstructions => 'Anweisungen';

  @override
  String get examSchoolName => 'Schule / Akademie';

  @override
  String get examTotalModeAuto => 'Auto-Gesamt';

  @override
  String get examTotalModeQuota => 'Festes Limit';

  @override
  String get examTargetTotal => 'Zielanzahl';

  @override
  String get examAllocated => 'Verteilt';

  @override
  String get examRemaining => 'Übrig';

  @override
  String get examDistributeRemaining => 'Rest verteilen';

  @override
  String get examSyncTotal => 'Synchronisieren';

  @override
  String get examAddSection => 'Abschnitt hinzufügen';

  @override
  String get examSectionTitle => 'Abschnittstitel';

  @override
  String get examSectionInstructions => 'Abschnittshinweise';

  @override
  String get examCatAddition => 'Kopfrechnen (+/−)';

  @override
  String get examCatSubtraction => 'Subtraktion';

  @override
  String get examCatMultiplication => 'Multiplikation';

  @override
  String get examCatDivision => 'Division';

  @override
  String get examCatMixed => 'Gemischt';

  @override
  String get examDisplayInherit => 'Auto';

  @override
  String get examDisplayVertical => 'Vertikal';

  @override
  String get examDisplayHorizontal => 'Horizontal';

  @override
  String get examPlacementAuto => 'Auto';

  @override
  String get examPlacementNewCol => 'Neue Spalte';

  @override
  String get examPlacementFullWidth => 'Volle Breite';

  @override
  String get examPlacementNewPage => 'Neue Seite';

  @override
  String get examSectionOrderTab => 'Abschnitte';

  @override
  String get examIndividualOrderTab => 'Aufgaben';

  @override
  String get examRegenerateAll => 'Alle neu erzeugen';

  @override
  String get examNumberingContinuous => 'Fortlaufend (1..N)';

  @override
  String get examNumberingPerSection => 'Pro Abschnitt';

  @override
  String get examLayoutTab => 'Seitenlayout';

  @override
  String get examDesignTab => 'Design & Logo';

  @override
  String get examPaperSize => 'Papierformat';

  @override
  String get examOrientation => 'Ausrichtung';

  @override
  String get examPortrait => 'Hochformat';

  @override
  String get examLandscape => 'Querformat';

  @override
  String get examLayoutStyle => 'Anordnung';

  @override
  String get examLayoutSingle => '1 Spalte';

  @override
  String get examLayoutTwo => '2 Spalten';

  @override
  String get examLayoutThree => '3 Spalten';

  @override
  String get examLayoutGrid => 'Raster';

  @override
  String get examLayoutMental => 'Kopf-Spalten';

  @override
  String get examLayoutMixed => 'Gemischt';

  @override
  String get examMargins => 'Ränder (mm)';

  @override
  String get examColumnGap => 'Spaltenabstand (mm)';

  @override
  String get examQuestionGap => 'Aufgabenabstand (mm)';

  @override
  String get examFontSize => 'Schriftgröße (pt)';

  @override
  String get examGridColumns => 'Rasterspalten';

  @override
  String get examAnswerBoxStyle => 'Antwortfeld';

  @override
  String get examShowPageNumbers => 'Seitenzahlen';

  @override
  String get examShowBorders => 'Aufgabenrahmen';

  @override
  String get examShowSeparators => 'Abschnittstrenner';

  @override
  String get examShowScoreBox => 'Punktefeld';

  @override
  String get examTemplateMinimal => 'Schlicht';

  @override
  String get examTemplateProfessional => 'Professionell';

  @override
  String get examTemplateChildFriendly => 'Kinderfreundlich';

  @override
  String get examTemplateMental => 'Kopfrechnen';

  @override
  String get examTemplateCompetition => 'Wettbewerb';

  @override
  String get examLogoPlacement => 'Logo-Position';

  @override
  String get examPickCustomLogo => 'Eigenes Logo';

  @override
  String get examUseAppLogo => 'App-Logo nutzen';

  @override
  String get examFooterText => 'Fußzeile';

  @override
  String get examExportQuestionsOnly => 'Nur Aufgaben';

  @override
  String get examExportWithAnswers => 'Mit Lösungen';

  @override
  String get examExportAnswerKey => 'Lösungsschlüssel';

  @override
  String get examExportBoth => 'Prüfung + Schlüssel';

  @override
  String get examPrint => 'Drucken';

  @override
  String get examSharePdf => 'Teilen / PDF';

  @override
  String get examTestSample => '3 Beispiele testen';

  @override
  String get examUseAbacusRules => 'Soroban-Regeln';

  @override
  String get examUseCustomRange => 'Eigener Bereich';

  @override
  String get examOperandCount => 'Operanden / Zeilen';

  @override
  String get examCarryMode => 'Übertrag (Addition)';

  @override
  String get examBorrowMode => 'Entbündeln (Subtr.)';

  @override
  String get examConstraintAny => 'Beliebig';

  @override
  String get examConstraintNone => 'Ohne';

  @override
  String get examConstraintRequire => 'Erforderlich';

  @override
  String get examDivisionMode => 'Divisionsart';

  @override
  String get examDivExact => 'Exakt';

  @override
  String get examDivDecimal => 'Dezimal';

  @override
  String get examDivRemainder => 'Mit Rest';

  @override
  String get examAllowNegInter => 'Negative Zwischenwerte';

  @override
  String get examAllowNegResult => 'Negatives Ergebnis';
}
