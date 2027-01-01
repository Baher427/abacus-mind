// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appTitle => 'Abacus Mind';

  @override
  String get appSubtitle => 'Boulier japonais hors ligne';

  @override
  String get noAdsBadge => 'Sans pub';

  @override
  String get playAndLearn => 'Jouer et apprendre';

  @override
  String get customizeAndProgress => 'Thèmes et progrès';

  @override
  String statSolved(int count) {
    return '$count résolus';
  }

  @override
  String statLessons(int done, int total) {
    return '$done/$total leçons';
  }

  @override
  String statBadges(int done, int total) {
    return '$done/$total badges';
  }

  @override
  String get freeMode => 'Mode libre';

  @override
  String get freeModeSubtitle =>
      'Boulier 13 tiges en paysage et solveur pas à pas';

  @override
  String get tutorial => 'Tutoriel';

  @override
  String tutorialSubtitle(int done, int total) {
    return '7 modules interactifs ($done / $total terminés)';
  }

  @override
  String get challengeMode => 'Mode défi';

  @override
  String get challengeModeSubtitle =>
      'Colonnes verticales (jusqu\'à 15 lignes) chronométrées';

  @override
  String get relaxMode => 'Mode détente';

  @override
  String get relaxModeSubtitle => 'Exercices calmes sans chrono avec indices';

  @override
  String get themes => 'Thèmes et perles';

  @override
  String get badges => 'Badges';

  @override
  String badgesUnlocked(int done, int total) {
    return '$done / $total débloqués';
  }

  @override
  String get settings => 'Paramètres';

  @override
  String get guideAndInfo => 'Guide et infos';

  @override
  String get guideSubtitle => 'Compléments et aide';

  @override
  String get done => 'Terminé';

  @override
  String get active => 'Actif';

  @override
  String get apply => 'Appliquer';

  @override
  String get cancel => 'Annuler';

  @override
  String get reset => 'Réinitialiser';

  @override
  String get clear => 'Effacer';

  @override
  String get zero => '0';

  @override
  String get skip => 'Passer';

  @override
  String get hint => 'Indice';

  @override
  String get showHint => 'Afficher l\'indice';

  @override
  String get hideHint => 'Masquer l\'indice';

  @override
  String get nextStep => 'Étape suivante';

  @override
  String get prev => 'Préc.';

  @override
  String get finishModule => 'Terminer le module';

  @override
  String get correctWellDone => 'Exact ! Bravo.';

  @override
  String get target => 'Cible';

  @override
  String get exitTarget => 'Quitter';

  @override
  String get currentValue => 'VALEUR ACTUELLE';

  @override
  String get targetValue => 'VALEUR CIBLE';

  @override
  String yourBoard(String value) {
    return 'Boulier : $value';
  }

  @override
  String rodsLabel(int count) {
    return '$count tiges';
  }

  @override
  String get chooseRods => 'Nombre de tiges';

  @override
  String get solver => 'Solveur';

  @override
  String get solverTitle => 'Solveur Soroban pas à pas';

  @override
  String get solverSubtitle =>
      'Apprenez les mouvements de gauche à droite avec les compléments à 5 et à 10.';

  @override
  String get addPlus => 'Addition (+)';

  @override
  String get subtractMinus => 'Soustraction (−)';

  @override
  String get firstNumber => 'Premier nombre';

  @override
  String get secondNumber => 'Deuxième nombre';

  @override
  String get startWalkthrough => 'Démarrer';

  @override
  String get flipSide => 'Inverser le côté';

  @override
  String get rowHighlight => 'Surligner';

  @override
  String get rowCountLabel => 'Lignes';

  @override
  String rowsShort(int count) {
    return '$count lignes';
  }

  @override
  String questionProgress(int current, int total) {
    return 'Q $current/$total';
  }

  @override
  String solvedCount(int count) {
    return 'Résolus : $count';
  }

  @override
  String streakCount(int count) {
    return 'Série $count';
  }

  @override
  String get standardTab => 'Standard (10 Q)';

  @override
  String get customTab => 'Personnalisé';

  @override
  String get operations => 'Opérations';

  @override
  String get difficulty => 'Difficulté';

  @override
  String get easy => 'Facile';

  @override
  String get medium => 'Moyen';

  @override
  String get hard => 'Difficile';

  @override
  String get numQuestions => 'Nombre de questions';

  @override
  String get verticalRows => 'Lignes de la colonne verticale';

  @override
  String get startCustomChallenge => 'Lancer le défi';

  @override
  String get challengeComplete => 'Défi terminé';

  @override
  String get newBestRecord => 'Nouveau record !';

  @override
  String get score => 'Score';

  @override
  String get accuracy => 'Précision';

  @override
  String get skipped => 'Passées';

  @override
  String get time => 'Temps';

  @override
  String get playAgain => 'Rejouer';

  @override
  String get bestNone => 'Record : —';

  @override
  String get beadShape => 'Forme des perles';

  @override
  String get shapeBiconical => 'Bois classique';

  @override
  String get shapeRoundedWood => 'Bois arrondi';

  @override
  String get shapeKidsMontessori => 'Enfants coloré';

  @override
  String get shapeModernCeramic => 'Céramique moderne';

  @override
  String get shapeGlassCrystal => 'Verre cristal';

  @override
  String get sectionWood => 'Bois (7)';

  @override
  String get sectionGlass => 'Verre (7)';

  @override
  String get sectionCeramic => 'Céramique (7)';

  @override
  String get language => 'Langue';

  @override
  String get questionSideTitle => 'Côté de la question';

  @override
  String get questionSideRight => 'Droite';

  @override
  String get questionSideLeft => 'Gauche';

  @override
  String get rowHighlightTitle => 'Suivi de ligne';

  @override
  String get rowHighlightSubtitle =>
      'Surligne la ligne active dans les longues colonnes';

  @override
  String get soundTitle => 'Son de clic en bois';

  @override
  String get soundSubtitle => 'Son naturel faible latence pour chaque perle';

  @override
  String get hapticsTitle => 'Retour haptique';

  @override
  String get hapticsSubtitle => 'Vibration légère au déplacement des perles';

  @override
  String get readoutTitle => 'Afficher les valeurs';

  @override
  String get readoutSubtitle => 'Affiche les chiffres et le total en direct';

  @override
  String get placeValuesTitle => 'Afficher les rangs';

  @override
  String get placeValuesSubtitle =>
      'Affiche 1, 10, 100, 1K au-dessus des tiges';

  @override
  String get defaultRodsTitle => 'Tiges par défaut (Mode libre)';

  @override
  String get defaultRodsSubtitle => 'Choisissez jusqu\'à 13 tiges.';

  @override
  String get resetProgressTitle => 'Réinitialiser la progression';

  @override
  String get resetProgressSubtitle =>
      'Efface leçons, records, badges et statistiques';

  @override
  String get resetDialogBody =>
      'Efface les leçons, records, badges et statistiques. Votre thème et votre langue restent conservés.';

  @override
  String get progressResetDone => 'Progression réinitialisée.';

  @override
  String get opAddition => 'Addition';

  @override
  String get opSubtraction => 'Soustraction';

  @override
  String get opVerticalChain => 'Colonne verticale';

  @override
  String get opMult1 => 'Mult. 1 chiffre';

  @override
  String get opMult2 => 'Mult. 2 chiffres';

  @override
  String get opDivision => 'Division';

  @override
  String get opMixed => 'Mixte';

  @override
  String badgeUnlockedBanner(String title) {
    return 'Badge débloqué : $title';
  }

  @override
  String get allTab => 'Tous';

  @override
  String get learningTab => 'Apprentissage';

  @override
  String get practiceTab => 'Pratique';

  @override
  String get masteryTab => 'Maîtrise';

  @override
  String get collectionTab => 'Collection';

  @override
  String get yourLearningProgress => 'Votre progression';

  @override
  String stepsProgress(int done, int total) {
    return '$done / $total étapes';
  }

  @override
  String get guideAboutTitle => 'À propos du Soroban japonais';

  @override
  String get guideAboutBody =>
      'Le soroban moderne utilise 1 perle supérieure (valeur 5) et 4 perles inférieures (valeur 1) par tige. Les points blancs indiquent les unités, milliers, millions et milliards.';

  @override
  String get guideSmallFriends => 'Petits amis (compléments à 5)';

  @override
  String get guideBigFriends => 'Grands amis (compléments à 10)';

  @override
  String get guideOfflineTitle => '100 % hors ligne et privé';

  @override
  String get guideOfflineBody =>
      'Sans publicité, sans pistage, sans accès internet. Tout reste sur votre appareil.';

  @override
  String get boardControlsHint =>
      'Touchez ou glissez les perles • Bouton 0 si > 0';

  @override
  String goalChip(String value) {
    return 'Objectif : $value';
  }

  @override
  String stepHeader(int current, int total) {
    return 'ÉTAPE $current SUR $total';
  }

  @override
  String get checkAnswer => 'Vérifier';

  @override
  String get tryAgain => 'Vérifiez vos billes';

  @override
  String get confirmAnswerTitle => 'Bouton de validation ✓';

  @override
  String get confirmAnswerSubtitle =>
      'Appuyez sur ✓ pour valider sans saut accidentel';

  @override
  String get livePreviewHint => 'Glissez les billes ici pour tester';

  @override
  String get navHome => 'Accueil';

  @override
  String get navFlash => 'Flash';

  @override
  String get navExams => 'Examens';

  @override
  String get navBadges => 'Badges';

  @override
  String get navSettings => 'Réglages';

  @override
  String get settingsSectionAppearance => 'Apparence';

  @override
  String get settingsSectionPractice => 'Pratique et Soroban';

  @override
  String get settingsSectionAudio => 'Audio et haptique';

  @override
  String get settingsSectionGuide => 'Guide et données';

  @override
  String get uiFontSizeTitle => 'Taille du texte';

  @override
  String get uiFontSizeSubtitle => 'Adapter la taille des menus et libellés';

  @override
  String get fontSmall => 'Petit';

  @override
  String get fontNormal => 'Normal';

  @override
  String get fontLarge => 'Grand';

  @override
  String get fontXLarge => 'Très grand';

  @override
  String get themesSubtitle => 'Bois, verre, céramique + formes des billes';

  @override
  String get progressSummaryTitle => 'Résumé de progression';

  @override
  String get bestFlashStreakLabel => 'Meilleur Flash';

  @override
  String get lessonsShortLabel => 'Leçons';

  @override
  String get solvedShortLabel => 'Résolus';

  @override
  String get flashTitle => 'Flash Anzan';

  @override
  String get flashSubtitle => 'Séries mentales rapides avec chronomètre exact';

  @override
  String get flashPresets => 'Préréglages';

  @override
  String get presetBeginner => 'Débutant';

  @override
  String get presetIntermediate => 'Intermédiaire';

  @override
  String get presetPro => 'Pro';

  @override
  String get presetMaster => 'Maître';

  @override
  String get digitsLabel => 'Chiffres';

  @override
  String get digitsFixed => 'Fixe';

  @override
  String get digitsMixed => 'Mixte jusqu\'à';

  @override
  String get placeOnes => 'Unités (1)';

  @override
  String get placeTens => 'Dizaines (2)';

  @override
  String get placeHundreds => 'Centaines (3)';

  @override
  String get placeThousands => 'Milliers (4)';

  @override
  String get placeTenThousands => '10K (5)';

  @override
  String get placeHundredThousands => '100K (6)';

  @override
  String get ruleModeLabel => 'Règle de calcul';

  @override
  String get ruleDirectOnly => 'Direct seul';

  @override
  String get ruleSmallFriends => 'Petits amis (5)';

  @override
  String get ruleBigFriends => 'Grands amis (10)';

  @override
  String get ruleAllRules => 'Toutes règles';

  @override
  String get selectFriends => 'Choisir les amis';

  @override
  String get combo510Label => 'Inclure combo 5+10';

  @override
  String get opAddOnly => 'Addition (+)';

  @override
  String get opAddSub => 'Add. & Soust. (+/−)';

  @override
  String get flashCountLabel => 'Nombres par flash';

  @override
  String get flashSpeedLabel => 'Vitesse';

  @override
  String flashSpeedValue(String seconds) {
    return '$seconds s';
  }

  @override
  String get sessionTypeLabel => 'Session';

  @override
  String get sessionEndless => 'Infinie';

  @override
  String get sessionFixed => 'Série fixe';

  @override
  String get flashInputLabel => 'Mode de réponse';

  @override
  String get inputKeypad => 'Clavier';

  @override
  String get inputSoroban => 'Boulier';

  @override
  String get flashColorLabel => 'Couleur';

  @override
  String get colorNeonGreen => 'Vert néon';

  @override
  String get colorCrispWhite => 'Blanc';

  @override
  String get colorWarmGold => 'Or';

  @override
  String get antiConfusionTitle => 'Pause anti-confusion';

  @override
  String get antiConfusionSubtitle => 'Écran vide et pulsation sur répétition';

  @override
  String get flashTickTitle => 'Son de tic en bois';

  @override
  String get flashTickSubtitle => 'Tic synchronisé à chaque nombre';

  @override
  String get startFlash => 'Lancer Flash Anzan';

  @override
  String get enterYourAnswer => 'Entrez votre réponse';

  @override
  String get sequenceReview => 'Revoir la série';

  @override
  String get replaySlower => 'Rejouer plus lentement';

  @override
  String get nextFlash => 'Flash suivant';

  @override
  String correctAnswerIs(String value) {
    return 'Réponse : $value';
  }

  @override
  String yourAnswerIs(String value) {
    return 'Votre réponse : $value';
  }

  @override
  String get flashSessionSummary => 'Session terminée';

  @override
  String get timerModeLabel => 'Minuteur';

  @override
  String get timerOpen => 'Chrono libre';

  @override
  String get timerPerQuestion => 'Par question';

  @override
  String secondsShort(int sec) {
    return '$sec s';
  }

  @override
  String get relaxConfigTitle => 'Paramètres Détente';

  @override
  String get configRulesLabel => 'Règles & chiffres';

  @override
  String get timeUp => 'Temps écoulé !';

  @override
  String flashRunningTotal(String value) {
    return 'Total : $value';
  }

  @override
  String get startReady => 'Prêt...';

  @override
  String get placeMillions => 'Millions (7)';

  @override
  String get placeTenMillions => 'Dizaines de millions (8)';

  @override
  String get placeHundredMillions => 'Centaines de millions (9)';

  @override
  String get addFriendsLabel => 'Plus (+)';

  @override
  String get subFriendsLabel => 'Moins (−)';

  @override
  String get selectAll => 'Tout';

  @override
  String get sectionWood10 => 'Bois (10)';

  @override
  String get sectionGlass10 => 'Verre (10)';

  @override
  String get sectionCeramic10 => 'Céramique (10)';

  @override
  String get sectionStickers => 'Stickers (450)';

  @override
  String get sectionStudio => 'Studio';

  @override
  String get stickerNone => 'Aucun';

  @override
  String get stickerPlacement => 'Position du sticker';

  @override
  String get placementCenter => 'Centre';

  @override
  String get placementCorners => 'Coins';

  @override
  String get placementAccent => 'Badge coin';

  @override
  String get placementHidden => 'Masqué';

  @override
  String get stickerOpacity => 'Opacité';

  @override
  String get stickerCatAnimals => 'Animaux';

  @override
  String get stickerCatNature => 'Nature';

  @override
  String get stickerCatSpace => 'Espace';

  @override
  String get stickerCatSweets => 'Desserts & Fruits';

  @override
  String get stickerCatJapanese => 'Japon';

  @override
  String get stickerCatAwards => 'Trophées';

  @override
  String get studioTitle => 'Studio de création';

  @override
  String get studioDesignName => 'Nom du design';

  @override
  String get studioMaterialBase => 'Matériau';

  @override
  String get studioSaveDesign => 'Enregistrer & appliquer';

  @override
  String get studioSavedDesigns => 'Designs enregistrés';

  @override
  String get studioNoDesigns => 'Aucun design enregistré.';

  @override
  String get studioNewDesign => 'Nouveau';

  @override
  String get studioFrameOuter => 'Cadre ext.';

  @override
  String get studioFrameInner => 'Cadre int.';

  @override
  String get studioBackingTop => 'Fond haut';

  @override
  String get studioBackingBottom => 'Fond bas';

  @override
  String get studioBeam => 'Barre';

  @override
  String get studioRods => 'Tiges';

  @override
  String get studioHeavenInactive => 'Ciel (5) repos';

  @override
  String get studioEarthInactive => 'Terre (1) repos';

  @override
  String get studioHeavenActive => 'Ciel (5) actif';

  @override
  String get studioEarthActive => 'Terre (1) actif';

  @override
  String get studioTouchHighlight => 'Couleur touche';

  @override
  String get studioDarkMode => 'Mode sombre';

  @override
  String get studioSavedToast => 'Design enregistré !';

  @override
  String get lessonLocked => 'Terminez la leçon précédente';

  @override
  String get lessonStageDemo => 'Démo animée';

  @override
  String get lessonStagePractice => 'Pratique';

  @override
  String lessonStartPractice(int count) {
    return 'Commencer ($count Q)';
  }

  @override
  String get lessonQuestionsPerDrill => 'Questions par leçon';

  @override
  String get lessonPlay => 'Lire';

  @override
  String get lessonPause => 'Pause';

  @override
  String get lessonReplay => 'Rejouer';

  @override
  String get lessonSlowMode => 'Lent 0,5×';

  @override
  String get lessonCompleteTitle => 'Leçon terminée !';

  @override
  String get lessonNextUnlocked => 'Leçon suivante débloquée';

  @override
  String lessonResumeNote(int done, int total) {
    return 'Reprendre ($done/$total)';
  }

  @override
  String get lessonFormulaLabel => 'Règle';

  @override
  String get curriculumTitle => '110 leçons interactives';

  @override
  String get curriculumChapters => '12 chapitres • Progression';

  @override
  String tutorialSubtitle110(int done, int total) {
    return '12 chapitres • 110 leçons ($done/$total)';
  }

  @override
  String get stickerCatAll => 'Tout / Mix';

  @override
  String get stickerCatHeroes => 'Héros';

  @override
  String get stickerCatCartoon => 'Cartoon';

  @override
  String get stickerCatMathBrain => 'Maths & Cerveau';

  @override
  String get studioLayers => 'Calques';

  @override
  String get studioColorWheel => 'Roue chromatique';

  @override
  String get studioRgbHex => 'RGB / HEX';

  @override
  String get studioPalette => 'Palette';

  @override
  String get studioUndo => 'Annuler';

  @override
  String get studioRedo => 'Rétablir';

  @override
  String get studioTransform => 'Transformer';

  @override
  String get stickerCatHeroesCartoon => 'Héros & Cartoon';

  @override
  String get stickerCatMotivation => 'Motivation';

  @override
  String get studioToggleOrientation => 'Basculer Portrait / Paysage';

  @override
  String get directAddOnlyCeilingNote =>
      'Le mode direct sans soustraction accepte au maximum 5 lignes fixes par tige. Activez la soustraction ou choisissez 5 lignes.';

  @override
  String get enableSubtractionAction => 'Activer soustraction';

  @override
  String get clampToFiveRowsAction => '5 lignes';

  @override
  String get appThemeModeTitle => 'Thème de l’application';

  @override
  String get themeModeLight => 'Clair';

  @override
  String get themeModeDark => 'Sombre';

  @override
  String get themeModeSystem => 'Système';

  @override
  String get appAccentColorTitle => 'Couleur d’accentuation';

  @override
  String get settingsSectionLanguage => 'Langue';

  @override
  String get languageSeparateNote =>
      'Changer la langue ne réinitialise pas le thème.';

  @override
  String get beadVolumeLabel => 'Volume des perles';

  @override
  String get flashVolumeLabel => 'Volume Flash';

  @override
  String get hapticIntensityLabel => 'Intensité de vibration';

  @override
  String get hapticsUnsupportedNote =>
      'Vibreur non disponible sur cet appareil.';

  @override
  String get hapticsDurationFallbackNote =>
      'Vibration par durée uniquement (pas d’amplitude).';

  @override
  String get previewAction => 'Tester';

  @override
  String get exitDialogTitle => 'Quitter Abacus Mind ?';

  @override
  String get exitDialogBody => 'Voulez-vous vraiment fermer l’application ?';

  @override
  String get exitAppAction => 'Quitter';

  @override
  String get controlMaintenanceTitle => 'Maintenance en cours';

  @override
  String get controlForceUpdateTitle => 'Mise à jour requise';

  @override
  String get controlOptionalUpdateTitle => 'Mise à jour disponible';

  @override
  String get controlOfflineTitle => 'Vérification en ligne requise';

  @override
  String controlOfflineBody(int days) {
    return 'Veuillez vous connecter à Internet au moins une fois tous les $days jours pour vérifier votre version, puis appuyez sur Réessayer.';
  }

  @override
  String get controlTamperTitle => 'Copie non vérifiée';

  @override
  String get controlTamperBody =>
      'La signature numérique de cette application a été modifiée. Veuillez installer uniquement la version officielle.';

  @override
  String get controlUpdateNow => 'Mettre à jour';

  @override
  String get controlLater => 'Plus tard';

  @override
  String get controlRetry => 'Réessayer';

  @override
  String get controlChecking => 'Vérification...';

  @override
  String get controlOfficialDownload => 'Version officielle';

  @override
  String get flashColorRed => 'Rouge';

  @override
  String get flashColorBlue => 'Bleu';

  @override
  String get flashColorGreen => 'Vert';

  @override
  String get flashColorPurple => 'Violet';

  @override
  String get flashColorYellow => 'Jaune';

  @override
  String get flashColorTurquoise => 'Turquoise';

  @override
  String get flashColorCharcoal => 'Charbon';

  @override
  String get flashAnimationLabel => 'Animation des nombres';

  @override
  String get flashAnimFade => 'Fondu fluide';

  @override
  String get flashAnimFadeScale => 'Fondu + Zoom';

  @override
  String get flashAnimFadeSlide => 'Fondu + Glissement';

  @override
  String get flashAnimInstant => 'Instantané';

  @override
  String get flashSoundProfileLabel => 'Style sonore Flash';

  @override
  String get flashSoundWood => 'Tic bois classique';

  @override
  String get flashSoundBeep => 'Bip numérique';

  @override
  String get flashSoundClick => 'Clic métronome';

  @override
  String get flashSoundMarimba => 'Cloche marimba zen';

  @override
  String get flashSoundSilent => 'Silencieux';

  @override
  String get flashCueSoundsTitle => 'Signaux début et fin';

  @override
  String get flashCueSoundsSubtitle =>
      'Joue un bref signal au début et à la fin.';

  @override
  String get studioBeamDot => 'Points de barre';

  @override
  String get studioNumberText => 'Chiffres du boulier';

  @override
  String get studioZeroDigit => 'Chiffres zéro';

  @override
  String get studioPlaceLabel => 'Étiquettes de rang';

  @override
  String get studioUnitLabel => 'Étiquette unités';

  @override
  String get studioBoardSurface => 'Fond du boulier';

  @override
  String get studioBoardSurfaceNote => 'Modifie seulement le fond du boulier.';

  @override
  String get studioUnsavedTitle => 'Ignorer les modifications ?';

  @override
  String get studioUnsavedBody =>
      'Vos changements du Studio ne sont pas enregistrés.';

  @override
  String get studioDiscardAction => 'Ignorer';

  @override
  String get stickerCatCartoonAnime => 'Cartoon & Anime';

  @override
  String get stickerCatStudy => 'Études & Maths';

  @override
  String get onboardingWelcomeTitle => 'Bienvenue dans Abacus Mind';

  @override
  String get onboardingStep1Subtitle =>
      'Choisissez votre langue et le style de votre boulier.';

  @override
  String get onboardingChooseAbacus => 'Forme des perles et couleurs';

  @override
  String get onboardingNext => 'Suivant';

  @override
  String get onboardingStickersTitle => 'Ajouter des stickers sur le boulier ?';

  @override
  String get onboardingStickersBody =>
      'Ouvrez le Studio pour placer des stickers derrière les tiges, ou passez pour commencer.';

  @override
  String get onboardingOpenStudioStickers => 'Ajouter dans le Studio';

  @override
  String get onboardingSkipAndStart => 'Enregistrer et commencer';

  @override
  String get flashTabTraining => 'Entraînement';

  @override
  String get flashTabChallenge => 'Défi';

  @override
  String get flashTrainingModeHint =>
      'Calcul mental : un ? s’affiche. Touchez pour voir la réponse, maintenez 2s pour la suite.';

  @override
  String get flashChallengeModeHint =>
      'Répondez au clavier ou boulier. Correct passe automatiquement ; faux affiche la démo étape par étape.';

  @override
  String get startFlashTraining => 'Lancer l’entraînement';

  @override
  String get flashTapToReveal => 'Touchez pour révéler la réponse';

  @override
  String get flashHoldTwoSecondsNext => 'Maintenez 2 secondes pour suivant';

  @override
  String get watchWalkthrough => 'Voir sur le boulier';

  @override
  String get walkthroughSkipNext => 'Suivant';

  @override
  String get opGroupAddSubRules => 'Add / Sous (Règles)';

  @override
  String get opGroupMultiply => 'Multiplication';

  @override
  String get opGroupDivide => 'Division';

  @override
  String get multFirstDigitsLabel => 'Chiffres 1er nombre';

  @override
  String get multSecondDigitsLabel => 'Chiffres 2e nombre';

  @override
  String get divDividendDigitsLabel => 'Chiffres dividende';

  @override
  String get divDivisorDigitsLabel => 'Chiffres diviseur';

  @override
  String get divAllowDecimalsTitle => 'Autoriser les décimales';

  @override
  String get divAllowDecimalsSubtitle =>
      'Décimales exactes (1–2 chiffres) avec marqueur de virgule sur le boulier.';

  @override
  String get examStudioTitle => 'Studio d’examens';

  @override
  String get examStudioSubtitle =>
      'Créez des feuilles d’examen PDF imprimables et corrigés';

  @override
  String get examNewBlank => 'Nouvel examen';

  @override
  String get examTemplatesSection => 'Modèles prêts';

  @override
  String get examSavedSection => 'Examens enregistrés';

  @override
  String get examEmptySaved =>
      'Aucun examen enregistré. Commencez par un modèle ou créez une feuille.';

  @override
  String get examDuplicate => 'Dupliquer';

  @override
  String get examReopen => 'Modifier';

  @override
  String get examDelete => 'Supprimer';

  @override
  String get examSave => 'Enregistrer';

  @override
  String get examSavedDone => 'Examen enregistré';

  @override
  String get examStepBasic => 'Infos';

  @override
  String get examStepSections => 'Sections';

  @override
  String get examStepOrder => 'Ordre';

  @override
  String get examStepLayout => 'Mise en page';

  @override
  String get examStepPreview => 'Exporter';

  @override
  String get examTitleField => 'Titre de l’examen';

  @override
  String get examShowStudentLine => 'Afficher le champ élève';

  @override
  String get examStudentName => 'Nom de l’élève (optionnel)';

  @override
  String get examTrainerName => 'Formateur / Enseignant';

  @override
  String get examDate => 'Date';

  @override
  String get examShowDate => 'Afficher la date';

  @override
  String get examClassGroup => 'Classe / Groupe';

  @override
  String get examGradeLevel => 'Niveau';

  @override
  String get examDuration => 'Durée (minutes)';

  @override
  String get examInstructions => 'Instructions';

  @override
  String get examSchoolName => 'École / Académie';

  @override
  String get examTotalModeAuto => 'Total auto';

  @override
  String get examTotalModeQuota => 'Quota fixe';

  @override
  String get examTargetTotal => 'Questions cibles';

  @override
  String get examAllocated => 'Allouées';

  @override
  String get examRemaining => 'Restantes';

  @override
  String get examDistributeRemaining => 'Répartir le reste';

  @override
  String get examSyncTotal => 'Synchroniser';

  @override
  String get examAddSection => 'Ajouter section';

  @override
  String get examSectionTitle => 'Titre de section';

  @override
  String get examSectionInstructions => 'Consignes de section';

  @override
  String get examCatAddition => 'Calcul mental (+/−)';

  @override
  String get examCatSubtraction => 'Soustraction';

  @override
  String get examCatMultiplication => 'Multiplication';

  @override
  String get examCatDivision => 'Division';

  @override
  String get examCatMixed => 'Mixte';

  @override
  String get examDisplayInherit => 'Auto';

  @override
  String get examDisplayVertical => 'Vertical';

  @override
  String get examDisplayHorizontal => 'Horizontal';

  @override
  String get examPlacementAuto => 'Auto';

  @override
  String get examPlacementNewCol => 'Nouv. colonne';

  @override
  String get examPlacementFullWidth => 'Pleine largeur';

  @override
  String get examPlacementNewPage => 'Nouv. page';

  @override
  String get examSectionOrderTab => 'Sections';

  @override
  String get examIndividualOrderTab => 'Questions';

  @override
  String get examRegenerateAll => 'Tout régénérer';

  @override
  String get examNumberingContinuous => 'Continu (1..N)';

  @override
  String get examNumberingPerSection => 'Par section';

  @override
  String get examLayoutTab => 'Mise en page';

  @override
  String get examDesignTab => 'Design & Logo';

  @override
  String get examPaperSize => 'Format papier';

  @override
  String get examOrientation => 'Orientation';

  @override
  String get examPortrait => 'Portrait';

  @override
  String get examLandscape => 'Paysage';

  @override
  String get examLayoutStyle => 'Disposition';

  @override
  String get examLayoutSingle => '1 colonne';

  @override
  String get examLayoutTwo => '2 colonnes';

  @override
  String get examLayoutThree => '3 colonnes';

  @override
  String get examLayoutGrid => 'Grille';

  @override
  String get examLayoutMental => 'Colonnes mentales';

  @override
  String get examLayoutMixed => 'Mixte';

  @override
  String get examMargins => 'Marges (mm)';

  @override
  String get examColumnGap => 'Espace colonnes (mm)';

  @override
  String get examQuestionGap => 'Espace questions (mm)';

  @override
  String get examFontSize => 'Taille police (pt)';

  @override
  String get examGridColumns => 'Colonnes grille';

  @override
  String get examAnswerBoxStyle => 'Zone réponse';

  @override
  String get examShowPageNumbers => 'Numéros de page';

  @override
  String get examShowBorders => 'Bordures questions';

  @override
  String get examShowSeparators => 'Séparateurs sections';

  @override
  String get examShowScoreBox => 'Case de note';

  @override
  String get examTemplateMinimal => 'Éducatif minimal';

  @override
  String get examTemplateProfessional => 'Examen pro';

  @override
  String get examTemplateChildFriendly => 'Enfants';

  @override
  String get examTemplateMental => 'Calcul mental';

  @override
  String get examTemplateCompetition => 'Compétition';

  @override
  String get examLogoPlacement => 'Position du logo';

  @override
  String get examPickCustomLogo => 'Choisir un logo';

  @override
  String get examUseAppLogo => 'Logo de l’app';

  @override
  String get examFooterText => 'Pied de page';

  @override
  String get examExportQuestionsOnly => 'Questions';

  @override
  String get examExportWithAnswers => 'Avec réponses';

  @override
  String get examExportAnswerKey => 'Corrigé';

  @override
  String get examExportBoth => 'Examen + Corrigé';

  @override
  String get examPrint => 'Imprimer';

  @override
  String get examSharePdf => 'Partager / PDF';

  @override
  String get examTestSample => 'Tester 3 exemples';

  @override
  String get examUseAbacusRules => 'Règles Soroban';

  @override
  String get examUseCustomRange => 'Plage personnalisée';

  @override
  String get examOperandCount => 'Nombres / Lignes';

  @override
  String get examCarryMode => 'Retenue (addition)';

  @override
  String get examBorrowMode => 'Emprunt (soustraction)';

  @override
  String get examConstraintAny => 'Tous';

  @override
  String get examConstraintNone => 'Sans';

  @override
  String get examConstraintRequire => 'Requis';

  @override
  String get examDivisionMode => 'Type division';

  @override
  String get examDivExact => 'Exacte';

  @override
  String get examDivDecimal => 'Décimale';

  @override
  String get examDivRemainder => 'Reste';

  @override
  String get examAllowNegInter => 'Intermédiaires négatifs';

  @override
  String get examAllowNegResult => 'Résultat négatif';
}
