// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'Abacus Mind';

  @override
  String get appSubtitle => 'معداد ياباني احترافي بدون إنترنت';

  @override
  String get noAdsBadge => 'بدون إعلانات';

  @override
  String get playAndLearn => 'تعلّم وتدرّب';

  @override
  String get customizeAndProgress => 'التخصيص والتقدم';

  @override
  String statSolved(int count) {
    return '$count مسألة';
  }

  @override
  String statLessons(int done, int total) {
    return '$done/$total درس';
  }

  @override
  String statBadges(int done, int total) {
    return '$done/$total شارة';
  }

  @override
  String get freeMode => 'الوضع الحر';

  @override
  String get freeModeSubtitle => 'معداد أفقي حتى 13 عموداً وحلّال خطوة بخطوة';

  @override
  String get tutorial => 'الدروس التفاعلية';

  @override
  String tutorialSubtitle(int done, int total) {
    return '7 وحدات تفاعلية ($done / $total مكتمل)';
  }

  @override
  String get challengeMode => 'وضع التحدي';

  @override
  String get challengeModeSubtitle => 'مسائل عمودية حتى 15 صفاً وتحديات موقوتة';

  @override
  String get relaxMode => 'الوضع الهادئ';

  @override
  String get relaxModeSubtitle => 'تدريب بدون وقت مع تلميحات لطيفة للخطوات';

  @override
  String get themes => 'الثيمات والخرزات';

  @override
  String get badges => 'الشارات';

  @override
  String badgesUnlocked(int done, int total) {
    return '$done / $total مفتوحة';
  }

  @override
  String get settings => 'الإعدادات';

  @override
  String get guideAndInfo => 'الدليل والمعلومات';

  @override
  String get guideSubtitle => 'قواعد المكملات والمساعدة';

  @override
  String get done => 'تم';

  @override
  String get active => 'نشط';

  @override
  String get apply => 'تطبيق';

  @override
  String get cancel => 'إلغاء';

  @override
  String get reset => 'إعادة ضبط';

  @override
  String get clear => 'مسح';

  @override
  String get zero => '0';

  @override
  String get skip => 'تخطي';

  @override
  String get hint => 'تلميح';

  @override
  String get showHint => 'إظهار التلميح';

  @override
  String get hideHint => 'إخفاء التلميح';

  @override
  String get nextStep => 'الخطوة التالية';

  @override
  String get prev => 'السابق';

  @override
  String get finishModule => 'إنهاء الوحدة';

  @override
  String get correctWellDone => 'إجابة صحيحة! أحسنت.';

  @override
  String get target => 'هدف';

  @override
  String get exitTarget => 'إنهاء';

  @override
  String get currentValue => 'القيمة الحالية';

  @override
  String get targetValue => 'القيمة المطلوبة';

  @override
  String yourBoard(String value) {
    return 'المعداد: $value';
  }

  @override
  String rodsLabel(int count) {
    return '$count أعمدة';
  }

  @override
  String get chooseRods => 'اختر عدد الأعمدة';

  @override
  String get solver => 'الحلّال';

  @override
  String get solverTitle => 'حلّال السوروبان خطوة بخطوة';

  @override
  String get solverSubtitle =>
      'تعلّم تحريك الخرزات من اليسار لليمين بقواعد المكمل 5 والمكمل 10.';

  @override
  String get addPlus => 'جمع (+)';

  @override
  String get subtractMinus => 'طرح (−)';

  @override
  String get firstNumber => 'الرقم الأول';

  @override
  String get secondNumber => 'الرقم الثاني';

  @override
  String get startWalkthrough => 'بدء الشرح';

  @override
  String get flipSide => 'تبديل جهة المسألة';

  @override
  String get rowHighlight => 'تظليل الصف';

  @override
  String get rowCountLabel => 'الصفوف';

  @override
  String rowsShort(int count) {
    return '$count صف';
  }

  @override
  String questionProgress(int current, int total) {
    return 'س $current/$total';
  }

  @override
  String solvedCount(int count) {
    return 'محلول: $count';
  }

  @override
  String streakCount(int count) {
    return 'سلسلة $count';
  }

  @override
  String get standardTab => 'قياسي (10 أسئلة)';

  @override
  String get customTab => 'مخصص';

  @override
  String get operations => 'العمليات';

  @override
  String get difficulty => 'الصعوبة';

  @override
  String get easy => 'سهل';

  @override
  String get medium => 'متوسط';

  @override
  String get hard => 'صعب';

  @override
  String get numQuestions => 'عدد الأسئلة';

  @override
  String get verticalRows => 'عدد صفوف المسألة العمودية';

  @override
  String get startCustomChallenge => 'ابدأ التحدي المخصص';

  @override
  String get challengeComplete => 'انتهى التحدي';

  @override
  String get newBestRecord => 'رقم قياسي جديد!';

  @override
  String get score => 'النتيجة';

  @override
  String get accuracy => 'الدقة';

  @override
  String get skipped => 'تم تخطيه';

  @override
  String get time => 'الوقت';

  @override
  String get playAgain => 'العب مجدداً';

  @override
  String get bestNone => 'الأفضل: —';

  @override
  String get beadShape => 'شكل الخرزات';

  @override
  String get shapeBiconical => 'خشب كلاسيكي';

  @override
  String get shapeRoundedWood => 'خشب دائري ناعم';

  @override
  String get shapeKidsMontessori => 'ملون للأطفال';

  @override
  String get shapeModernCeramic => 'سيراميك عصري';

  @override
  String get shapeGlassCrystal => 'زجاج كريستال';

  @override
  String get sectionWood => 'الخشب (7)';

  @override
  String get sectionGlass => 'الزجاج (7)';

  @override
  String get sectionCeramic => 'السيراميك (7)';

  @override
  String get language => 'اللغة';

  @override
  String get questionSideTitle => 'موضع عمود المسألة';

  @override
  String get questionSideRight => 'اليمين';

  @override
  String get questionSideLeft => 'اليسار';

  @override
  String get rowHighlightTitle => 'مؤشر تظليل الصف';

  @override
  String get rowHighlightSubtitle =>
      'يظلل الصف الحالي لتسهيل قراءة المسائل الطويلة';

  @override
  String get soundTitle => 'صوت تكة الخرز الخشبي';

  @override
  String get soundSubtitle =>
      'صوت نقرة خشبية فورية عند الصعود والنزول والتصفير';

  @override
  String get hapticsTitle => 'الاهتزاز اللمسي';

  @override
  String get hapticsSubtitle => 'اهتزاز خفيف واقعي مع حركة الخرزات';

  @override
  String get readoutTitle => 'إظهار الأرقام الرقمية';

  @override
  String get readoutSubtitle => 'عرض قيمة كل عمود والقيمة الإجمالية';

  @override
  String get placeValuesTitle => 'إظهار أسماء الخانات';

  @override
  String get placeValuesSubtitle => 'عرض 1 و10 و100 و1K أعلى الأعمدة';

  @override
  String get defaultRodsTitle => 'عدد أعمدة الوضع الحر الافتراضي';

  @override
  String get defaultRodsSubtitle =>
      'اختر عدد الأعمدة عند الفتح (حتى 13 عموداً).';

  @override
  String get resetProgressTitle => 'إعادة ضبط كل التقدم';

  @override
  String get resetProgressSubtitle =>
      'يمسح الدروس والأرقام القياسية والشارات والإحصائيات';

  @override
  String get resetDialogBody =>
      'سيتم مسح الدروس المكتملة والأرقام القياسية والشارات والإحصائيات. سيبقى الثيم واللغة وإعداداتك كما هي.';

  @override
  String get progressResetDone => 'تمت إعادة ضبط التقدم بنجاح.';

  @override
  String get opAddition => 'جمع';

  @override
  String get opSubtraction => 'طرح';

  @override
  String get opVerticalChain => 'عمود رأسي';

  @override
  String get opMult1 => 'ضرب × رقم';

  @override
  String get opMult2 => 'ضرب × رقمين';

  @override
  String get opDivision => 'قسمة';

  @override
  String get opMixed => 'متنوع';

  @override
  String badgeUnlockedBanner(String title) {
    return 'تم فتح شارة: $title';
  }

  @override
  String get allTab => 'الكل';

  @override
  String get learningTab => 'التعلّم';

  @override
  String get practiceTab => 'التدريب';

  @override
  String get masteryTab => 'الإتقان';

  @override
  String get collectionTab => 'المجموعة';

  @override
  String get yourLearningProgress => 'تقدمك في التعلّم';

  @override
  String stepsProgress(int done, int total) {
    return '$done / $total خطوة';
  }

  @override
  String get guideAboutTitle => 'عن المعداد الياباني (السوروبان)';

  @override
  String get guideAboutBody =>
      'يتكون السوروبان الياباني الحديث من خرزة علوية واحدة قيمتها 5 وأربع خرزات سفلية قيمة كل منها 1 في كل عمود. تحدد النقاط البيضاء خانات الآحاد والآلاف والملايين والمليارات.';

  @override
  String get guideSmallFriends => 'الأصدقاء الصغار (مكملات 5)';

  @override
  String get guideBigFriends => 'الأصدقاء الكبار (مكملات 10)';

  @override
  String get guideOfflineTitle => '100% بدون إنترنت وخصوصية تامة';

  @override
  String get guideOfflineBody =>
      'لا إعلانات، لا تحليلات، ولا إذن إنترنت. جميع الدروس والسجلات والثيمات والشارات تُحفظ محلياً على جهازك.';

  @override
  String get boardControlsHint =>
      'انقر أو اسحب الخرزات • زر 0 يظهر عند وجود رقم';

  @override
  String goalChip(String value) {
    return 'الهدف: $value';
  }

  @override
  String stepHeader(int current, int total) {
    return 'خطوة $current من $total';
  }

  @override
  String get checkAnswer => 'تحقق';

  @override
  String get tryAgain => 'راجع الخرزات';

  @override
  String get confirmAnswerTitle => 'زر تأكيد الإجابة ✓';

  @override
  String get confirmAnswerSubtitle =>
      'اضغط ✓ لتأكيد الحل ومنع التخطي التلقائي بالصدفة';

  @override
  String get livePreviewHint => 'حرّك الخرزات هنا لتجربة الملمس والألوان';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navFlash => 'الفلاش';

  @override
  String get navExams => 'الامتحانات';

  @override
  String get navBadges => 'الشارات';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get settingsSectionAppearance => 'المظهر';

  @override
  String get settingsSectionPractice => 'التدريب والسوروبان';

  @override
  String get settingsSectionAudio => 'الصوت والاهتزاز';

  @override
  String get settingsSectionGuide => 'الدليل والبيانات';

  @override
  String get uiFontSizeTitle => 'حجم خط الواجهة';

  @override
  String get uiFontSizeSubtitle => 'تكبير أو تصغير القوائم والنصوص لراحة العين';

  @override
  String get fontSmall => 'صغير';

  @override
  String get fontNormal => 'عادي';

  @override
  String get fontLarge => 'كبير';

  @override
  String get fontXLarge => 'كبير جداً';

  @override
  String get themesSubtitle => 'الخشب والزجاج والسيراميك + أشكال الخرز';

  @override
  String get progressSummaryTitle => 'ملخص التقدم';

  @override
  String get bestFlashStreakLabel => 'أفضل فلاش';

  @override
  String get lessonsShortLabel => 'الدروس';

  @override
  String get solvedShortLabel => 'المحلولة';

  @override
  String get flashTitle => 'الفلاش أنزان';

  @override
  String get flashSubtitle => 'تدريب الحساب الذهني السريع بتوقيت دقيق';

  @override
  String get flashPresets => 'مستويات جاهزة';

  @override
  String get presetBeginner => 'مبتدئ';

  @override
  String get presetIntermediate => 'متوسط';

  @override
  String get presetPro => 'محترف';

  @override
  String get presetMaster => 'بطل';

  @override
  String get digitsLabel => 'عدد الخانات';

  @override
  String get digitsFixed => 'ثابت';

  @override
  String get digitsMixed => 'مختلط حتى';

  @override
  String get placeOnes => 'آحاد (1)';

  @override
  String get placeTens => 'عشرات (2)';

  @override
  String get placeHundreds => 'مئات (3)';

  @override
  String get placeThousands => 'ألوف (4)';

  @override
  String get placeTenThousands => 'عشرات الألوف (5)';

  @override
  String get placeHundredThousands => 'مئات الألوف (6)';

  @override
  String get ruleModeLabel => 'قاعدة الحساب';

  @override
  String get ruleDirectOnly => 'مباشر فقط';

  @override
  String get ruleSmallFriends => 'الأصدقاء الصغار (5)';

  @override
  String get ruleBigFriends => 'الأصدقاء الكبار (10)';

  @override
  String get ruleAllRules => 'كل القواعد';

  @override
  String get selectFriends => 'اختر الأصدقاء';

  @override
  String get combo510Label => 'تضمين مركب 5+10';

  @override
  String get opAddOnly => 'جمع (+)';

  @override
  String get opAddSub => 'جمع وطرح (+/−)';

  @override
  String get flashCountLabel => 'عدد الأرقام في الفلاش';

  @override
  String get flashSpeedLabel => 'سرعة العرض';

  @override
  String flashSpeedValue(String seconds) {
    return '$seconds ث';
  }

  @override
  String get sessionTypeLabel => 'نوع الجلسة';

  @override
  String get sessionEndless => 'مفتوحة';

  @override
  String get sessionFixed => 'مجموعة محددة';

  @override
  String get flashInputLabel => 'طريقة الإدخال';

  @override
  String get inputKeypad => 'لوحة أرقام';

  @override
  String get inputSoroban => 'المعداد';

  @override
  String get flashColorLabel => 'لون الأرقام';

  @override
  String get colorNeonGreen => 'أخضر نيون';

  @override
  String get colorCrispWhite => 'أبيض';

  @override
  String get colorWarmGold => 'ذهبي';

  @override
  String get antiConfusionTitle => 'فاصل منع اللبس';

  @override
  String get antiConfusionSubtitle => 'وميض وفراغ قصير عند تكرار نفس الرقم';

  @override
  String get flashTickTitle => 'صوت تكة خشبية';

  @override
  String get flashTickSubtitle => 'تكة سريعة متزامنة مع كل رقم';

  @override
  String get startFlash => 'ابدأ الفلاش';

  @override
  String get enterYourAnswer => 'أدخل الإجابة';

  @override
  String get sequenceReview => 'مراجعة التسلسل';

  @override
  String get replaySlower => 'إعادة أبطأ';

  @override
  String get nextFlash => 'الفلاش التالي';

  @override
  String correctAnswerIs(String value) {
    return 'الإجابة: $value';
  }

  @override
  String yourAnswerIs(String value) {
    return 'إجابتك: $value';
  }

  @override
  String get flashSessionSummary => 'انتهت جلسة الفلاش';

  @override
  String get timerModeLabel => 'وضع المؤقت';

  @override
  String get timerOpen => 'مؤقت مفتوح';

  @override
  String get timerPerQuestion => 'مؤقت لكل سؤال';

  @override
  String secondsShort(int sec) {
    return '$sec ث';
  }

  @override
  String get relaxConfigTitle => 'إعدادات الوضع الهادئ';

  @override
  String get configRulesLabel => 'القواعد والخانات';

  @override
  String get timeUp => 'انتهى الوقت!';

  @override
  String flashRunningTotal(String value) {
    return 'المجموع: $value';
  }

  @override
  String get startReady => 'استعد...';

  @override
  String get placeMillions => 'ملايين (7)';

  @override
  String get placeTenMillions => 'عشرات الملايين (8)';

  @override
  String get placeHundredMillions => 'مئات الملايين (9)';

  @override
  String get addFriendsLabel => 'جمع (+)';

  @override
  String get subFriendsLabel => 'طرح (−)';

  @override
  String get selectAll => 'الكل';

  @override
  String get sectionWood10 => 'الخشب (10)';

  @override
  String get sectionGlass10 => 'الزجاج (10)';

  @override
  String get sectionCeramic10 => 'السيراميك (10)';

  @override
  String get sectionStickers => 'الملصقات (450)';

  @override
  String get sectionStudio => 'استوديو التصميم';

  @override
  String get stickerNone => 'بدون';

  @override
  String get stickerPlacement => 'موضع الملصق';

  @override
  String get placementCenter => 'الوسط';

  @override
  String get placementCorners => 'الزوايا';

  @override
  String get placementAccent => 'شارة ركنية';

  @override
  String get placementHidden => 'إخفاء';

  @override
  String get stickerOpacity => 'شفافية الملصق';

  @override
  String get stickerCatAnimals => 'حيوانات لطيفة';

  @override
  String get stickerCatNature => 'طبيعة وزهور';

  @override
  String get stickerCatSpace => 'فضاء ومغامرة';

  @override
  String get stickerCatSweets => 'الحلويات والفواكه';

  @override
  String get stickerCatJapanese => 'فن ياباني';

  @override
  String get stickerCatAwards => 'تاج ورياضة';

  @override
  String get studioTitle => 'استوديو تصميم المعداد';

  @override
  String get studioDesignName => 'اسم التصميم';

  @override
  String get studioMaterialBase => 'نوع الخامة';

  @override
  String get studioSaveDesign => 'حفظ وتطبيق التصميم';

  @override
  String get studioSavedDesigns => 'التصاميم المحفوظة';

  @override
  String get studioNoDesigns => 'لا توجد تصاميم محفوظة بعد.';

  @override
  String get studioNewDesign => 'تصميم جديد';

  @override
  String get studioFrameOuter => 'الإطار الخارجي';

  @override
  String get studioFrameInner => 'الإطار الداخلي';

  @override
  String get studioBackingTop => 'أعلى الخلفية';

  @override
  String get studioBackingBottom => 'أسفل الخلفية';

  @override
  String get studioBeam => 'العارضة';

  @override
  String get studioRods => 'الأعمدة';

  @override
  String get studioHeavenInactive => 'خرزة 5 (خاملة)';

  @override
  String get studioEarthInactive => 'خرزات 1 (خاملة)';

  @override
  String get studioHeavenActive => 'خرزة 5 (نشطة)';

  @override
  String get studioEarthActive => 'خرزات 1 (نشطة)';

  @override
  String get studioTouchHighlight => 'لون اللمس';

  @override
  String get studioDarkMode => 'واجهة داكنة';

  @override
  String get studioSavedToast => 'تم حفظ التصميم وتطبيقه!';

  @override
  String get lessonLocked => 'أكمل الدرس السابق لفتح هذا الدرس';

  @override
  String get lessonStageDemo => 'شرح متحرك';

  @override
  String get lessonStagePractice => 'تدريب عملي';

  @override
  String lessonStartPractice(int count) {
    return 'ابدأ التدريب ($count سؤال)';
  }

  @override
  String get lessonQuestionsPerDrill => 'عدد الأسئلة لكل درس';

  @override
  String get lessonPlay => 'تشغيل';

  @override
  String get lessonPause => 'إيقاف مؤقت';

  @override
  String get lessonReplay => 'إعادة';

  @override
  String get lessonSlowMode => 'بطيء 0.5×';

  @override
  String get lessonCompleteTitle => 'أحسنت! اكتمل الدرس';

  @override
  String get lessonNextUnlocked => 'تم فتح الدرس التالي';

  @override
  String lessonResumeNote(int done, int total) {
    return 'متابعة ($done/$total)';
  }

  @override
  String get lessonFormulaLabel => 'القاعدة';

  @override
  String get curriculumTitle => '110 دروس تفاعلية';

  @override
  String get curriculumChapters => '12 فصلاً • مسار متسلسل';

  @override
  String tutorialSubtitle110(int done, int total) {
    return '12 فصلاً • 110 دروس متحركة ($done/$total)';
  }

  @override
  String get stickerCatAll => 'الكل / مختلط';

  @override
  String get stickerCatHeroes => 'الأبطال';

  @override
  String get stickerCatCartoon => 'الكرتون';

  @override
  String get stickerCatMathBrain => 'رياضيات وعقل';

  @override
  String get studioLayers => 'الطبقات';

  @override
  String get studioColorWheel => 'عجلة الألوان';

  @override
  String get studioRgbHex => 'RGB / HEX';

  @override
  String get studioPalette => 'لوحة الألوان';

  @override
  String get studioUndo => 'تراجع';

  @override
  String get studioRedo => 'إعادة';

  @override
  String get studioTransform => 'تحويل';

  @override
  String get stickerCatHeroesCartoon => 'الأبطال والكرتون';

  @override
  String get stickerCatMotivation => 'تشجيع ودراسة';

  @override
  String get studioToggleOrientation => 'تبديل طولي / عرضي';

  @override
  String get directAddOnlyCeilingNote =>
      'الوضع المباشر بدون طرح يدعم رياضياً 5 صفوف فقط لكل عمود بثبات الخانات. فعّل الطرح أو اختر 5 صفوف.';

  @override
  String get enableSubtractionAction => 'تفعيل الطرح';

  @override
  String get clampToFiveRowsAction => 'ضبط على 5 صفوف';

  @override
  String get appThemeModeTitle => 'مظهر التطبيق العام';

  @override
  String get themeModeLight => 'فاتح';

  @override
  String get themeModeDark => 'داكن';

  @override
  String get themeModeSystem => 'النظام';

  @override
  String get appAccentColorTitle => 'اللون الأساسي للتطبيق';

  @override
  String get settingsSectionLanguage => 'اللغة';

  @override
  String get languageSeparateNote =>
      'تغيير اللغة لا يؤثر على مظهر التطبيق أو ألوان المعداد.';

  @override
  String get beadVolumeLabel => 'مستوى صوت الخرزات';

  @override
  String get flashVolumeLabel => 'مستوى صوت الفلاش';

  @override
  String get hapticIntensityLabel => 'شدة الاهتزاز';

  @override
  String get hapticsUnsupportedNote => 'هذا الجهاز لا يحتوي على محرك اهتزاز.';

  @override
  String get hapticsDurationFallbackNote =>
      'يدعم جهازك اهتزازاً متدرج المدة فقط بدون تحكم بالشدة.';

  @override
  String get previewAction => 'معاينة';

  @override
  String get exitDialogTitle => 'الخروج من التطبيق؟';

  @override
  String get exitDialogBody => 'هل أنت متأكد أنك تريد إغلاق Abacus Mind؟';

  @override
  String get exitAppAction => 'خروج';

  @override
  String get controlMaintenanceTitle => 'التطبيق تحت الصيانة';

  @override
  String get controlForceUpdateTitle => 'تحديث إجباري مطلوب';

  @override
  String get controlOptionalUpdateTitle => 'يتوفر تحديث جديد';

  @override
  String get controlOfflineTitle => 'يلزم التحقق عبر الإنترنت';

  @override
  String controlOfflineBody(int days) {
    return 'لضمان حصولك على أحدث إصدار وإعدادات الأمان، يرجى الاتصال بالإنترنت مرة واحدة على الأقل كل $days أيام ثم الضغط على إعادة المحاولة.';
  }

  @override
  String get controlTamperTitle => 'نسخة غير أصلية';

  @override
  String get controlTamperBody =>
      'تم تعديل توقيع هذه النسخة من التطبيق. لحماية جهازك، يرجى تحميل النسخة الرسمية فقط.';

  @override
  String get controlUpdateNow => 'تحديث الآن';

  @override
  String get controlLater => 'لاحقاً';

  @override
  String get controlRetry => 'إعادة المحاولة';

  @override
  String get controlChecking => 'جارٍ التحقق...';

  @override
  String get controlOfficialDownload => 'تحميل النسخة الرسمية';

  @override
  String get flashColorRed => 'أحمر';

  @override
  String get flashColorBlue => 'أزرق';

  @override
  String get flashColorGreen => 'أخضر';

  @override
  String get flashColorPurple => 'بنفسجي';

  @override
  String get flashColorYellow => 'أصفر';

  @override
  String get flashColorTurquoise => 'تركواز';

  @override
  String get flashColorCharcoal => 'فحمي';

  @override
  String get flashAnimationLabel => 'حركة الأرقام';

  @override
  String get flashAnimFade => 'تلاشي ناعم';

  @override
  String get flashAnimFadeScale => 'تلاشي مع تكبير';

  @override
  String get flashAnimFadeSlide => 'تلاشي مع انزلاق';

  @override
  String get flashAnimInstant => 'فوري (بدون حركة)';

  @override
  String get flashSoundProfileLabel => 'نمط صوت الفلاش';

  @override
  String get flashSoundWood => 'نقرة خشب كلاسيكية';

  @override
  String get flashSoundBeep => 'نغمة رقمية سريعة';

  @override
  String get flashSoundClick => 'نقرة ميترونوم دقيقة';

  @override
  String get flashSoundMarimba => 'جرس ماريمبا هادئ';

  @override
  String get flashSoundSilent => 'صامت';

  @override
  String get flashCueSoundsTitle => 'نغمة البداية والنهاية';

  @override
  String get flashCueSoundsSubtitle =>
      'تشغيل صوت قصير عند بدء الأرقام وعند الانتهاء.';

  @override
  String get studioBeamDot => 'نقاط العارضة';

  @override
  String get studioNumberText => 'أرقام المعداد';

  @override
  String get studioZeroDigit => 'أرقام الصفر';

  @override
  String get studioPlaceLabel => 'أسماء الخانات';

  @override
  String get studioUnitLabel => 'خانة الآحاد';

  @override
  String get studioBoardSurface => 'خلفية المعداد';

  @override
  String get studioBoardSurfaceNote =>
      'تُغيّر خلفية المعداد فقط دون التأثير على التطبيق.';

  @override
  String get studioUnsavedTitle => 'تجاهل التعديلات غير المحفوظة؟';

  @override
  String get studioUnsavedBody => 'لم يتم حفظ تعديلاتك في الاستوديو بعد.';

  @override
  String get studioDiscardAction => 'تجاهل';

  @override
  String get stickerCatCartoonAnime => 'الكرتون والأنمي';

  @override
  String get stickerCatStudy => 'الدراسة والرياضيات';

  @override
  String get onboardingWelcomeTitle => 'مرحباً بك في Abacus Mind';

  @override
  String get onboardingStep1Subtitle =>
      'جهّز لغتك ومظهر المعداد المفضل قبل أن تبدأ.';

  @override
  String get onboardingChooseAbacus => 'اختر شكل الخرزات وألوان المعداد';

  @override
  String get onboardingNext => 'التالي';

  @override
  String get onboardingStickersTitle => 'هل تريد إضافة ملصقات على المعداد؟';

  @override
  String get onboardingStickersBody =>
      'يمكنك الدخول مباشرةً إلى الاستوديو واختيار ملصقاتك ووضعها خلف العواميد، أو التخطي والبدء فوراً.';

  @override
  String get onboardingOpenStudioStickers => 'إضافة ملصقات من الاستوديو';

  @override
  String get onboardingSkipAndStart => 'حفظ والبدء';

  @override
  String get flashTabTraining => 'تدريب';

  @override
  String get flashTabChallenge => 'تحدي';

  @override
  String get flashTrainingModeHint =>
      'احسب ذهنياً: تظهر علامة ؟ بعد الأرقام، المس الشاشة لإظهار الإجابة، ثم اضغط مطولاً ثانيتين للتالي.';

  @override
  String get flashChallengeModeHint =>
      'أجب باستخدام الكيبورد السفلي أو المعداد. الإجابة الصحيحة تنقلك تلقائياً، وعند الخطأ يظهر الشرح خطوة بخطوة.';

  @override
  String get startFlashTraining => 'ابدأ التدريب الذهني';

  @override
  String get flashTapToReveal => 'المس الشاشة لإظهار الإجابة';

  @override
  String get flashHoldTwoSecondsNext =>
      'اضغط مطولاً لمدة ثانيتين للمسألة التالية';

  @override
  String get watchWalkthrough => 'شاهد الحل على المعداد';

  @override
  String get walkthroughSkipNext => 'التالي';

  @override
  String get opGroupAddSubRules => 'جمع وطرح (قواعد)';

  @override
  String get opGroupMultiply => 'ضرب';

  @override
  String get opGroupDivide => 'قسمة';

  @override
  String get multFirstDigitsLabel => 'خانات الرقم الأول';

  @override
  String get multSecondDigitsLabel => 'خانات الرقم الثاني';

  @override
  String get divDividendDigitsLabel => 'خانات المقسوم';

  @override
  String get divDivisorDigitsLabel => 'خانات المقسوم عليه';

  @override
  String get divAllowDecimalsTitle => 'السماح بالعلامات العشرية';

  @override
  String get divAllowDecimalsSubtitle =>
      'مسائل بقسمة عشرية نظيفة (منزلة أو منزلتان) مع علامة الفاصلة على المعداد.';

  @override
  String get examStudioTitle => 'استوديو أوراق الامتحان';

  @override
  String get examStudioSubtitle =>
      'صمّم اختبارات PDF احترافية مع نموذج الإجابات';

  @override
  String get examNewBlank => 'ورقة امتحان جديدة';

  @override
  String get examTemplatesSection => 'القوالب الجاهزة';

  @override
  String get examSavedSection => 'الامتحانات المحفوظة';

  @override
  String get examEmptySaved =>
      'لا توجد امتحانات محفوظة بعد. ابدأ بقالب جاهز أو أنشئ ورقة جديدة.';

  @override
  String get examDuplicate => 'نسخ';

  @override
  String get examReopen => 'تعديل';

  @override
  String get examDelete => 'حذف';

  @override
  String get examSave => 'حفظ الامتحان';

  @override
  String get examSavedDone => 'تم حفظ الامتحان في المكتبة';

  @override
  String get examStepBasic => 'البيانات';

  @override
  String get examStepSections => 'الأقسام';

  @override
  String get examStepOrder => 'الترتيب';

  @override
  String get examStepLayout => 'التنسيق';

  @override
  String get examStepPreview => 'التصدير';

  @override
  String get examTitleField => 'عنوان الامتحان';

  @override
  String get examShowStudentLine => 'إظهار خانة اسم الطالب';

  @override
  String get examStudentName => 'اسم الطالب (اختياري)';

  @override
  String get examTrainerName => 'اسم المدرب / المعلم';

  @override
  String get examDate => 'التاريخ';

  @override
  String get examShowDate => 'إظهار خانة التاريخ';

  @override
  String get examClassGroup => 'الصف / المجموعة';

  @override
  String get examGradeLevel => 'المستوى / الدرجة';

  @override
  String get examDuration => 'الزمن (بالدقائق)';

  @override
  String get examInstructions => 'التعليمات';

  @override
  String get examSchoolName => 'اسم المدرسة / الأكاديمية';

  @override
  String get examTotalModeAuto => 'إجمالي تلقائي';

  @override
  String get examTotalModeQuota => 'عدد محدد';

  @override
  String get examTargetTotal => 'العدد المستهدف';

  @override
  String get examAllocated => 'الموزع';

  @override
  String get examRemaining => 'المتبقي';

  @override
  String get examDistributeRemaining => 'توزيع المتبقي';

  @override
  String get examSyncTotal => 'مطابقة الإجمالي';

  @override
  String get examAddSection => 'إضافة قسم';

  @override
  String get examSectionTitle => 'عنوان القسم';

  @override
  String get examSectionInstructions => 'تعليمات القسم';

  @override
  String get examCatAddition => 'الحساب الذهني (جمع وطرح)';

  @override
  String get examCatSubtraction => 'الطرح';

  @override
  String get examCatMultiplication => 'الضرب';

  @override
  String get examCatDivision => 'القسمة';

  @override
  String get examCatMixed => 'مختلط';

  @override
  String get examDisplayInherit => 'تلقائي';

  @override
  String get examDisplayVertical => 'عمودي';

  @override
  String get examDisplayHorizontal => 'أفقي';

  @override
  String get examPlacementAuto => 'تدفق تلقائي';

  @override
  String get examPlacementNewCol => 'عمود جديد';

  @override
  String get examPlacementFullWidth => 'عرض كامل';

  @override
  String get examPlacementNewPage => 'صفحة جديدة';

  @override
  String get examSectionOrderTab => 'ترتيب الأقسام';

  @override
  String get examIndividualOrderTab => 'الأسئلة';

  @override
  String get examRegenerateAll => 'إعادة توليد الكل';

  @override
  String get examNumberingContinuous => 'متواصل (1..N)';

  @override
  String get examNumberingPerSection => 'يبدأ لكل قسم';

  @override
  String get examLayoutTab => 'تخطيط الصفحة';

  @override
  String get examDesignTab => 'التصميم والشعار';

  @override
  String get examPaperSize => 'حجم الورق';

  @override
  String get examOrientation => 'اتجاه الصفحة';

  @override
  String get examPortrait => 'عمودي';

  @override
  String get examLandscape => 'أفقي';

  @override
  String get examLayoutStyle => 'نمط التوزيع';

  @override
  String get examLayoutSingle => 'عمود واحد';

  @override
  String get examLayoutTwo => 'عمودان';

  @override
  String get examLayoutThree => '3 أعمدة';

  @override
  String get examLayoutGrid => 'شبكة';

  @override
  String get examLayoutMental => 'أعمدة ذهنية';

  @override
  String get examLayoutMixed => 'مختلط';

  @override
  String get examMargins => 'الهوامش (مم)';

  @override
  String get examColumnGap => 'المسافة بين الأعمدة (مم)';

  @override
  String get examQuestionGap => 'المسافة بين الأسئلة (مم)';

  @override
  String get examFontSize => 'حجم الخط (نقطة)';

  @override
  String get examGridColumns => 'عدد الأعمدة بالشبكة';

  @override
  String get examAnswerBoxStyle => 'شكل خانة الإجابة';

  @override
  String get examShowPageNumbers => 'إظهار أرقام الصفحات';

  @override
  String get examShowBorders => 'إظهار حدود الأسئلة';

  @override
  String get examShowSeparators => 'فواصل الأقسام';

  @override
  String get examShowScoreBox => 'إظهار مربع الدرجة';

  @override
  String get examTemplateMinimal => 'تعليمي بسيط';

  @override
  String get examTemplateProfessional => 'امتحان احترافي';

  @override
  String get examTemplateChildFriendly => 'مناسب للأطفال';

  @override
  String get examTemplateMental => 'حساب ذهني (سوروبان)';

  @override
  String get examTemplateCompetition => 'مسابقة رسمية';

  @override
  String get examLogoPlacement => 'موضع الشعار';

  @override
  String get examPickCustomLogo => 'اختيار شعار مخصص';

  @override
  String get examUseAppLogo => 'استخدام شعار التطبيق';

  @override
  String get examFooterText => 'نص التذييل';

  @override
  String get examExportQuestionsOnly => 'أسئلة فقط';

  @override
  String get examExportWithAnswers => 'مع الإجابات';

  @override
  String get examExportAnswerKey => 'نموذج الإجابات';

  @override
  String get examExportBoth => 'الامتحان + النموذج';

  @override
  String get examPrint => 'طباعة';

  @override
  String get examSharePdf => 'مشاركة / حفظ PDF';

  @override
  String get examTestSample => 'معاينة 3 عينات';

  @override
  String get examUseAbacusRules => 'استخدام قواعد السوروبان';

  @override
  String get examUseCustomRange => 'نطاق مخصص (من / إلى)';

  @override
  String get examOperandCount => 'عدد الأرقام / الأسطر';

  @override
  String get examCarryMode => 'شرط الحمل بالجمع';

  @override
  String get examBorrowMode => 'شرط الاستلاف بالطرح';

  @override
  String get examConstraintAny => 'الكل';

  @override
  String get examConstraintNone => 'بدون';

  @override
  String get examConstraintRequire => 'إلزامي';

  @override
  String get examDivisionMode => 'نوع القسمة';

  @override
  String get examDivExact => 'دقيقة';

  @override
  String get examDivDecimal => 'عشرية';

  @override
  String get examDivRemainder => 'بباقي';

  @override
  String get examAllowNegInter => 'السماح بنتائج وسيطة سالبة';

  @override
  String get examAllowNegResult => 'السماح بناتج سالب';
}
