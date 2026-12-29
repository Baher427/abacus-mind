import 'soroban_board.dart';
import 'soroban_rule_engine.dart';

/// One animated demonstration frame inside Stage 1 of an interactive lesson.
class LessonDemoFrame {
  const LessonDemoFrame({
    required this.boardValue,
    required this.captionEn,
    required this.captionAr,
    this.highlightRods = const {},
  });

  final int boardValue;
  final String captionEn;
  final String captionAr;
  final Set<int> highlightRods;
}

/// One sequential lesson inside the **110-lesson** Japanese Soroban curriculum.
class SorobanLesson {
  const SorobanLesson({
    required this.id,
    required this.orderIndex,
    required this.chapterIndex,
    required this.titleEn,
    required this.titleAr,
    required this.formula,
    required this.rodCount,
    required this.demoFrames,
    required this.ruleConfig,
    this.isDirectValueMatch = false,
    this.defaultQuestionCount = 15,
    this.lessonOperation = SorobanOperation.verticalChain,
  });

  final String id;
  final int orderIndex; // 0..109
  final int chapterIndex; // 0..11
  final String titleEn;
  final String titleAr;
  final String formula;
  final int rodCount;
  final List<LessonDemoFrame> demoFrames;
  final SorobanRuleConfig ruleConfig;
  final bool isDirectValueMatch;
  final int defaultQuestionCount;
  final SorobanOperation lessonOperation;

  String titleFor(String localeCode) => localeCode == 'ar' ? titleAr : titleEn;
}

/// One chapter grouping sequential [SorobanLesson] items.
class SorobanChapter {
  const SorobanChapter({
    required this.index,
    required this.titleEn,
    required this.titleAr,
    required this.subtitleEn,
    required this.subtitleAr,
    required this.lessons,
  });

  final int index;
  final String titleEn;
  final String titleAr;
  final String subtitleEn;
  final String subtitleAr;
  final List<SorobanLesson> lessons;

  String titleFor(String localeCode) => localeCode == 'ar' ? titleAr : titleEn;
  String subtitleFor(String localeCode) =>
      localeCode == 'ar' ? subtitleAr : subtitleEn;
}

List<SorobanChapter> _buildCurriculum110() {
  final chapters = <SorobanChapter>[];
  var order = 0;

  SorobanLesson mk({
    required String id,
    required int ch,
    required String en,
    required String ar,
    required String formula,
    required int rodCount,
    required List<LessonDemoFrame> frames,
    required SorobanRuleConfig rule,
    bool directMatch = false,
    SorobanOperation op = SorobanOperation.verticalChain,
  }) {
    final qCount = ch == 0
        ? 10
        : (ch <= 4 ? 15 : (ch <= 8 ? 18 : 15));
    final lesson = SorobanLesson(
      id: id,
      orderIndex: order++,
      chapterIndex: ch,
      titleEn: en,
      titleAr: ar,
      formula: formula,
      rodCount: rodCount,
      demoFrames: frames,
      ruleConfig: rule,
      isDirectValueMatch: directMatch,
      defaultQuestionCount: qCount,
      lessonOperation: op,
    );
    return lesson;
  }

  List<LessonDemoFrame> simpleFrames(
    int start,
    int mid,
    int end,
    String stepEn,
    String stepAr, {
    int rod = 4,
  }) =>
      [
        LessonDemoFrame(
          boardValue: start,
          captionEn: 'Start at $start on the soroban.',
          captionAr: 'ابدأ عند الرقم $start على المعداد.',
          highlightRods: {rod},
        ),
        LessonDemoFrame(
          boardValue: mid,
          captionEn: stepEn,
          captionAr: stepAr,
          highlightRods: {rod},
        ),
        LessonDemoFrame(
          boardValue: end,
          captionEn: 'Result reads $end. Ready to practice!',
          captionAr: 'النتيجة هي $end. جاهز للتدريب!',
          highlightRods: {rod},
        ),
      ];

  // Chapter 1: Soroban Basics & Reading 1–9 (8 lessons)
  final ch1 = <SorobanLesson>[
    for (var i = 1; i <= 8; i++)
      mk(
        id: 'c1_l$i',
        ch: 0,
        en: switch (i) {
          1 => 'Meet the Earth Beads (1–4)',
          2 => 'Meet the Heaven Bead (5)',
          3 => 'Combine 5 + 1 = 6',
          4 => 'Combine 5 + 2 = 7',
          5 => 'Combine 5 + 3 = 8',
          6 => 'Full Rod: 5 + 4 = 9',
          7 => 'Reading Tens (10–90)',
          _ => 'Reading Hundreds (100–999)',
        },
        ar: switch (i) {
          1 => 'تعرّف على خرزات الأرض (1–4)',
          2 => 'تعرّف على خرزة السماء (5)',
          3 => 'تكوين الرقم 6 (5 + 1)',
          4 => 'تكوين الرقم 7 (5 + 2)',
          5 => 'تكوين الرقم 8 (5 + 3)',
          6 => 'العمود الكامل: 9 (5 + 4)',
          7 => 'قراءة العشرات (10–90)',
          _ => 'قراءة المئات (100–999)',
        },
        formula: i <= 6 ? '0 → ${i <= 2 ? (i == 1 ? 4 : 5) : i + 3}' : 'Place Value',
        rodCount: 5,
        directMatch: true,
        frames: simpleFrames(
          0,
          i == 2 ? 5 : (i <= 6 ? (i == 1 ? 2 : 5) : (i == 7 ? 10 : 100)),
          i == 1 ? 4 : (i == 2 ? 5 : (i <= 6 ? i + 3 : (i == 7 ? 45 : 326))),
          'Slide beads toward the beam to register value.',
          'حرّك الخرزات نحو العارضة لقراءة القيمة.',
          rod: i >= 7 ? 3 : 4,
        ),
        rule: SorobanRuleConfig(
          digits: i <= 6 ? 1 : (i == 7 ? 2 : 3),
          ruleMode: SorobanRuleMode.directOnly,
          allowSubtraction: false,
          rowCount: 2,
          questionCount: 25,
        ),
      ),
  ];
  chapters.add(SorobanChapter(
    index: 0,
    titleEn: 'Soroban Basics & Reading',
    titleAr: 'أساسيات المعداد والقراءة',
    subtitleEn: '8 lessons • Earth, heaven & place values',
    subtitleAr: '8 دروس • الخرزات والخانات الأساسية',
    lessons: ch1,
  ));

  // Chapter 2: Direct Addition & Subtraction 1D (10 lessons)
  final ch2 = <SorobanLesson>[
    for (var i = 1; i <= 10; i++)
      mk(
        id: 'c2_l$i',
        ch: 1,
        en: 'Direct 1-Digit Drill #$i (${i.isEven ? "+/−" : "+"})',
        ar: 'تدريب مباشر خانة واحدة #$i (${i.isEven ? "جمع وطرح" : "جمع"})',
        formula: 'Direct Move',
        rodCount: 5,
        frames: simpleFrames(
          i <= 5 ? 1 : 7,
          i <= 5 ? 3 : 5,
          i <= 5 ? 4 : 2,
          'Move beads directly without exchanging 5 or 10.',
          'حرّك الخرزات مباشرة بدون استخدام أصدقاء 5 أو 10.',
        ),
        rule: SorobanRuleConfig(
          digits: 1,
          ruleMode: SorobanRuleMode.directOnly,
          allowSubtraction: i.isEven,
          rowCount: (i <= 3 ? 3 : (i <= 7 ? 4 : 5)),
          questionCount: 25,
        ),
      ),
  ];
  chapters.add(SorobanChapter(
    index: 1,
    titleEn: 'Direct Add & Subtract (1D)',
    titleAr: 'الجمع والطرح المباشر (آحاد)',
    subtitleEn: '10 lessons • Zero complements',
    subtitleAr: '10 دروس • حركات مباشرة بلا قواعد',
    lessons: ch2,
  ));

  // Chapter 3: Direct Multi-Digit 2D–3D (8 lessons)
  final ch3 = <SorobanLesson>[
    for (var i = 1; i <= 8; i++)
      mk(
        id: 'c3_l$i',
        ch: 2,
        en: 'Direct ${i <= 4 ? "2-Digit" : "3-Digit"} Flow #$i',
        ar: 'مباشر ${i <= 4 ? "عشرات" : "مئات"} #$i',
        formula: 'Left → Right',
        rodCount: 7,
        frames: simpleFrames(
          i <= 4 ? 12 : 123,
          i <= 4 ? 32 : 323,
          i <= 4 ? 34 : 344,
          'Work from the highest place value rod to ones.',
          'اعمل من أكبر خانة جهة اليسار حتى الآحاد.',
          rod: 5,
        ),
        rule: SorobanRuleConfig(
          digits: i <= 4 ? 2 : 3,
          mixedDigits: i.isEven,
          ruleMode: SorobanRuleMode.directOnly,
          allowSubtraction: true,
          rowCount: i <= 4 ? 3 : 4,
          questionCount: 25,
        ),
      ),
  ];
  chapters.add(SorobanChapter(
    index: 2,
    titleEn: 'Direct Multi-Digit (2D–3D)',
    titleAr: 'المباشر (عشرات ومئات)',
    subtitleEn: '8 lessons • Left-to-right fluency',
    subtitleAr: '8 دروس • سرعة من اليسار لليمين',
    lessons: ch3,
  ));

  // Chapter 4: Small Friends Addition (+1..+4) (10 lessons)
  const sfAddData = [
    (4, '+4 = +5 − 1', 1, 6, 5),
    (4, '+4 Practice (Mixed)', 2, 7, 6),
    (3, '+3 = +5 − 2', 2, 7, 5),
    (3, '+3 Practice (Mixed)', 3, 8, 6),
    (2, '+2 = +5 − 3', 3, 8, 5),
    (2, '+2 Practice (Mixed)', 4, 9, 6),
    (1, '+1 = +5 − 4', 4, 9, 5),
    (1, '+1 Practice (Mixed)', 4, 9, 5),
    (0, 'Small Friends +3 & +4', 2, 7, 5),
    (0, 'All Small Friends Add (+1..+4)', 3, 8, 6),
  ];
  final ch4 = <SorobanLesson>[
    for (var i = 0; i < sfAddData.length; i++)
      mk(
        id: 'c4_l${i + 1}',
        ch: 3,
        en: sfAddData[i].$1 == 0
            ? sfAddData[i].$2
            : 'Small Friend ${sfAddData[i].$2}',
        ar: sfAddData[i].$1 == 0
            ? 'أصدقاء 5: ${sfAddData[i].$2}'
            : 'الصديق الصغير ${sfAddData[i].$2}',
        formula: sfAddData[i].$1 == 0 ? '+5 − partner' : sfAddData[i].$2,
        rodCount: 5,
        frames: [
          LessonDemoFrame(
            boardValue: sfAddData[i].$3,
            captionEn: 'Start at ${sfAddData[i].$3}. Watch the heaven bead (5) glide down first.',
            captionAr: 'ابدأ عند الرقم ${sfAddData[i].$3}. شاهد نزول خرزة السماء (5) بهدوء أولاً.',
            highlightRods: const {4},
          ),
          LessonDemoFrame(
            boardValue: sfAddData[i].$3 + 5,
            captionEn: 'Step 1: +5 → beam reads ${sfAddData[i].$3 + 5}.',
            captionAr: 'الخطوة 1: نضيف 5 ← يصبح الرقم ${sfAddData[i].$3 + 5}.',
            highlightRods: const {4},
          ),
          LessonDemoFrame(
            boardValue: sfAddData[i].$5,
            captionEn: 'Step 2: remove small friend → final value ${sfAddData[i].$5}!',
            captionAr: 'الخطوة 2: نُبعد الصديق الصغير ← النتيجة ${sfAddData[i].$5}!',
            highlightRods: const {4},
          ),
        ],
        rule: SorobanRuleConfig(
          digits: 1,
          ruleMode: SorobanRuleMode.smallFriends5,
          smallFriendsAdd: sfAddData[i].$1 == 0
              ? (i == 8 ? {3, 4} : {1, 2, 3, 4})
              : {sfAddData[i].$1},
          smallFriendsSub: const {},
          requiredSmallAdd: sfAddData[i].$1 == 0
              ? (i == 8 ? {3, 4} : {1, 2, 3, 4})
              : {sfAddData[i].$1},
          allowSubtraction: false,
          rowCount: i < 8 ? 3 : 4,
          questionCount: 25,
        ),
      ),
  ];
  chapters.add(SorobanChapter(
    index: 3,
    titleEn: 'Small Friends Addition (+5)',
    titleAr: 'الأصدقاء الصغار — الجمع (+5)',
    subtitleEn: '10 lessons • +4, +3, +2, +1 mastery',
    subtitleAr: '10 دروس • إتقان +4 و+3 و+2 و+1',
    lessons: ch4,
  ));

  // Chapter 5: Small Friends Subtraction (−1..−4) (10 lessons)
  const sfSubData = [
    (4, '−4 = −5 + 1', 5, 0, 1),
    (4, '−4 Practice', 6, 1, 2),
    (3, '−3 = −5 + 2', 5, 0, 2),
    (3, '−3 Practice', 7, 2, 4),
    (2, '−2 = −5 + 3', 5, 0, 3),
    (2, '−2 Practice', 6, 1, 4),
    (1, '−1 = −5 + 4', 5, 0, 4),
    (1, '−1 Practice', 5, 0, 4),
    (0, 'Small Friends −3 & −4', 5, 0, 1),
    (0, 'All Small Friends Sub (−1..−4)', 6, 1, 2),
  ];
  final ch5 = <SorobanLesson>[
    for (var i = 0; i < sfSubData.length; i++)
      mk(
        id: 'c5_l${i + 1}',
        ch: 4,
        en: sfSubData[i].$1 == 0
            ? sfSubData[i].$2
            : 'Small Friend ${sfSubData[i].$2}',
        ar: sfSubData[i].$1 == 0
            ? 'أصدقاء 5: ${sfSubData[i].$2}'
            : 'الصديق الصغير ${sfSubData[i].$2}',
        formula: sfSubData[i].$1 == 0 ? '−5 + partner' : sfSubData[i].$2,
        rodCount: 5,
        frames: [
          LessonDemoFrame(
            boardValue: sfSubData[i].$3,
            captionEn: 'Start at ${sfSubData[i].$3}. Watch the heaven bead (5) lift up.',
            captionAr: 'ابدأ عند الرقم ${sfSubData[i].$3}. شاهد صعود خرزة السماء (5) بهدوء.',
            highlightRods: const {4},
          ),
          LessonDemoFrame(
            boardValue: sfSubData[i].$3 - 5,
            captionEn: 'Step 1: −5 → beam reads ${sfSubData[i].$3 - 5}.',
            captionAr: 'الخطوة 1: نطرح 5 ← يصبح الرقم ${sfSubData[i].$3 - 5}.',
            highlightRods: const {4},
          ),
          LessonDemoFrame(
            boardValue: sfSubData[i].$5,
            captionEn: 'Step 2: push small friend up → final value ${sfSubData[i].$5}!',
            captionAr: 'الخطوة 2: نرفع الصديق الصغير ← النتيجة ${sfSubData[i].$5}!',
            highlightRods: const {4},
          ),
        ],
        rule: SorobanRuleConfig(
          digits: 1,
          ruleMode: SorobanRuleMode.smallFriends5,
          smallFriendsAdd: const {1, 2, 3, 4},
          smallFriendsSub: sfSubData[i].$1 == 0
              ? (i == 8 ? {3, 4} : {1, 2, 3, 4})
              : {sfSubData[i].$1},
          requiredSmallSub: sfSubData[i].$1 == 0
              ? (i == 8 ? {3, 4} : {1, 2, 3, 4})
              : {sfSubData[i].$1},
          allowSubtraction: true,
          rowCount: i < 8 ? 4 : 5,
          questionCount: 25,
        ),
      ),
  ];
  chapters.add(SorobanChapter(
    index: 4,
    titleEn: 'Small Friends Subtraction (−5)',
    titleAr: 'الأصدقاء الصغار — الطرح (−5)',
    subtitleEn: '10 lessons • −4, −3, −2, −1 mastery',
    subtitleAr: '10 دروس • إتقان −4 و−3 و−2 و−1',
    lessons: ch5,
  ));

  // Chapter 6: Small Friends Mixed & 2-Digit (8 lessons)
  final ch6 = <SorobanLesson>[
    for (var i = 1; i <= 8; i++)
      mk(
        id: 'c6_l$i',
        ch: 5,
        en: 'Small Friends ${i <= 4 ? "1D Sprint" : "2D Mastery"} #$i',
        ar: 'الأصدقاء الصغار ${i <= 4 ? "آحاد" : "عشرات"} #$i',
        formula: '±5 Complements',
        rodCount: 7,
        frames: simpleFrames(24, 54, 44, 'Apply 5-complements smoothly on both rods.', 'طبّق مكملات 5 بسلاسة على العمودين.', rod: 5),
        rule: SorobanRuleConfig(
          digits: i <= 4 ? 1 : 2,
          mixedDigits: i.isEven,
          ruleMode: SorobanRuleMode.smallFriends5,
          allowSubtraction: true,
          rowCount: 4 + (i % 3),
          questionCount: 25,
        ),
      ),
  ];
  chapters.add(SorobanChapter(
    index: 5,
    titleEn: 'Small Friends Mixed & 2D',
    titleAr: 'مراجعة الأصدقاء الصغار وعشرات',
    subtitleEn: '8 lessons • Combining +/− 5 rules',
    subtitleAr: '8 دروس • دمج الجمع والطرح لقاعدة 5',
    lessons: ch6,
  ));

  // Chapter 7: Big Friends Addition (+1..+9) (12 lessons)
  const bfAddOrder = [9, 8, 7, 6, 5, 4, 3, 2, 1, 0, 0, 0];
  final ch7 = <SorobanLesson>[
    for (var i = 0; i < 12; i++)
      mk(
        id: 'c7_l${i + 1}',
        ch: 6,
        en: bfAddOrder[i] > 0
            ? 'Big Friend +${bfAddOrder[i]} = +10 − ${10 - bfAddOrder[i]}'
            : 'Big Friends Add Review #${i - 8}',
        ar: bfAddOrder[i] > 0
            ? 'الصديق الكبير +${bfAddOrder[i]} = +10 − ${10 - bfAddOrder[i]}'
            : 'مراجعة جمع أصدقاء 10 #${i - 8}',
        formula: bfAddOrder[i] > 0
            ? '+${bfAddOrder[i]} = +10 − ${10 - bfAddOrder[i]}'
            : '+10 − complement',
        rodCount: 7,
        frames: [
          LessonDemoFrame(
            boardValue: bfAddOrder[i] > 0 ? 10 - bfAddOrder[i] : 7,
            captionEn: 'Start at ${bfAddOrder[i] > 0 ? 10 - bfAddOrder[i] : 7}. Subtract the 10-complement first.',
            captionAr: 'ابدأ عند الرقم ${bfAddOrder[i] > 0 ? 10 - bfAddOrder[i] : 7}. نطرح الصديق الكبير أولاً.',
            highlightRods: const {6},
          ),
          LessonDemoFrame(
            boardValue: bfAddOrder[i] > 0 ? 0 : 5,
            captionEn: 'Step 1: clear the complement on the ones rod.',
            captionAr: 'الخطوة 1: نُبعد المكمل من عمود الآحاد.',
            highlightRods: const {6},
          ),
          LessonDemoFrame(
            boardValue: bfAddOrder[i] > 0 ? 10 : 15,
            captionEn: 'Step 2: carry +1 onto the tens rod → ${bfAddOrder[i] > 0 ? 10 : 15}!',
            captionAr: 'الخطوة 2: نضيف +1 في عمود العشرات ← ${bfAddOrder[i] > 0 ? 10 : 15}!',
            highlightRods: const {5, 6},
          ),
        ],
        rule: SorobanRuleConfig(
          digits: i >= 10 ? 2 : 1,
          ruleMode: SorobanRuleMode.bigFriends10,
          bigFriendsAdd: bfAddOrder[i] > 0
              ? {bfAddOrder[i]}
              : const {1, 2, 3, 4, 5, 6, 7, 8, 9},
          bigFriendsSub: const {},
          requiredBigAdd: bfAddOrder[i] > 0
              ? {bfAddOrder[i]}
              : const {1, 2, 3, 4, 5, 6, 7, 8, 9},
          includeCombo510: false,
          allowSubtraction: false,
          rowCount: i < 9 ? 3 : 5,
          questionCount: 25,
        ),
      ),
  ];
  chapters.add(SorobanChapter(
    index: 6,
    titleEn: 'Big Friends Addition (+10)',
    titleAr: 'الأصدقاء الكبار — الجمع (+10)',
    subtitleEn: '12 lessons • Carrying +9 down to +1',
    subtitleAr: '12 درساً • الحمل من +9 إلى +1',
    lessons: ch7,
  ));

  // Chapter 8: Big Friends Subtraction (−1..−9) (12 lessons)
  const bfSubOrder = [9, 8, 7, 6, 5, 4, 3, 2, 1, 0, 0, 0];
  final ch8 = <SorobanLesson>[
    for (var i = 0; i < 12; i++)
      mk(
        id: 'c8_l${i + 1}',
        ch: 7,
        en: bfSubOrder[i] > 0
            ? 'Big Friend −${bfSubOrder[i]} = −10 + ${10 - bfSubOrder[i]}'
            : 'Big Friends Sub Review #${i - 8}',
        ar: bfSubOrder[i] > 0
            ? 'الصديق الكبير −${bfSubOrder[i]} = −10 + ${10 - bfSubOrder[i]}'
            : 'مراجعة طرح أصدقاء 10 #${i - 8}',
        formula: bfSubOrder[i] > 0
            ? '−${bfSubOrder[i]} = −10 + ${10 - bfSubOrder[i]}'
            : '−10 + complement',
        rodCount: 7,
        frames: [
          LessonDemoFrame(
            boardValue: 10,
            captionEn: 'Start at 10. Borrow −1 from the tens rod first.',
            captionAr: 'ابدأ عند الرقم 10. نستلف −1 من عمود العشرات أولاً.',
            highlightRods: const {5},
          ),
          LessonDemoFrame(
            boardValue: 0,
            captionEn: 'Step 1: tens drops to 0.',
            captionAr: 'الخطوة 1: ينخفض عمود العشرات إلى 0.',
            highlightRods: const {5, 6},
          ),
          LessonDemoFrame(
            boardValue: bfSubOrder[i] > 0 ? 10 - bfSubOrder[i] : 4,
            captionEn: 'Step 2: add the 10-friend on ones → ${bfSubOrder[i] > 0 ? 10 - bfSubOrder[i] : 4}!',
            captionAr: 'الخطوة 2: نضيف الصديق الكبير في الآحاد ← ${bfSubOrder[i] > 0 ? 10 - bfSubOrder[i] : 4}!',
            highlightRods: const {6},
          ),
        ],
        rule: SorobanRuleConfig(
          digits: i >= 10 ? 2 : 1,
          ruleMode: SorobanRuleMode.bigFriends10,
          bigFriendsAdd: const {1, 2, 3, 4, 5, 6, 7, 8, 9},
          bigFriendsSub: bfSubOrder[i] > 0
              ? {bfSubOrder[i]}
              : const {1, 2, 3, 4, 5, 6, 7, 8, 9},
          requiredBigSub: bfSubOrder[i] > 0
              ? {bfSubOrder[i]}
              : const {1, 2, 3, 4, 5, 6, 7, 8, 9},
          includeCombo510: false,
          allowSubtraction: true,
          rowCount: i < 9 ? 4 : 5,
          questionCount: 25,
        ),
      ),
  ];
  chapters.add(SorobanChapter(
    index: 7,
    titleEn: 'Big Friends Subtraction (−10)',
    titleAr: 'الأصدقاء الكبار — الطرح (−10)',
    subtitleEn: '12 lessons • Borrowing −9 down to −1',
    subtitleAr: '12 درساً • الاستلاف من −9 إلى −1',
    lessons: ch8,
  ));

  // Chapter 9: Combo 5+10 Friends (+6..+9 & −6..−9) (10 lessons)
  // (isAdd, digit, formula, demoStart, demoMid, demoEnd)
  const comboDefs = [
    (true, 6, '+6 = +10 − 5 + 1', 6, 16, 12),
    (true, 7, '+7 = +10 − 5 + 2', 6, 16, 13),
    (true, 8, '+8 = +10 − 5 + 3', 5, 15, 13),
    (true, 9, '+9 = +10 − 5 + 4', 5, 15, 14),
    (false, 6, '−6 = −10 + 5 − 1', 13, 3, 7),
    (false, 7, '−7 = −10 + 5 − 2', 13, 3, 6),
    (false, 8, '−8 = −10 + 5 − 3', 13, 3, 5),
    (false, 9, '−9 = −10 + 5 − 4', 14, 4, 5),
    (true, 0, 'Combo Friends Mixed 1D', 6, 16, 12),
    (true, 0, 'Combo Friends Mixed 2D', 6, 16, 12),
  ];
  final ch9 = <SorobanLesson>[
    for (var i = 0; i < comboDefs.length; i++)
      mk(
        id: 'c9_l${i + 1}',
        ch: 8,
        en: 'Combo 5+10: ${comboDefs[i].$3}',
        ar: 'مركب 5+10: ${comboDefs[i].$3}',
        formula: comboDefs[i].$2 == 0 ? '±10 ∓ 5 ± k' : comboDefs[i].$3,
        rodCount: 7,
        frames: simpleFrames(
          comboDefs[i].$4,
          comboDefs[i].$5,
          comboDefs[i].$6,
          'Combine a 5-friend twist with a 10 carry/borrow (${comboDefs[i].$3}).',
          'ادمج حركة الصديق 5 مع الحمل أو الاستلاف 10 (${comboDefs[i].$3}).',
          rod: 6,
        ),
        rule: SorobanRuleConfig(
          digits: i == 9 ? 2 : 1,
          ruleMode: SorobanRuleMode.bigFriends10,
          bigFriendsAdd: comboDefs[i].$2 == 0
              ? const {6, 7, 8, 9}
              : (comboDefs[i].$1 ? {comboDefs[i].$2} : const {1, 2, 3, 4, 5, 6, 7, 8, 9}),
          bigFriendsSub: comboDefs[i].$2 == 0
              ? const {6, 7, 8, 9}
              : (!comboDefs[i].$1 ? {comboDefs[i].$2} : const {1, 2, 3, 4, 5, 6, 7, 8, 9}),
          requiredComboAdd: comboDefs[i].$2 == 0
              ? const {6, 7, 8, 9}
              : (comboDefs[i].$1 ? {comboDefs[i].$2} : const {}),
          requiredComboSub: comboDefs[i].$2 == 0
              ? const {6, 7, 8, 9}
              : (!comboDefs[i].$1 ? {comboDefs[i].$2} : const {}),
          includeCombo510: true,
          requireCombo510Hit: true,
          allowSubtraction: true,
          rowCount: 4,
          questionCount: 25,
        ),
      ),
  ];
  chapters.add(SorobanChapter(
    index: 8,
    titleEn: 'Combo 5+10 Friends',
    titleAr: 'الأصدقاء المركبون (5+10)',
    subtitleEn: '10 lessons • Advanced +6..+9 & −6..−9',
    subtitleAr: '10 دروس • حركات مركبة متقدمة',
    lessons: ch9,
  ));

  // Chapter 10: Multi-Digit Carries & Borrows 2D–4D (8 lessons)
  final ch10 = <SorobanLesson>[
    for (var i = 1; i <= 8; i++)
      mk(
        id: 'c10_l$i',
        ch: 9,
        en: 'Multi-Digit Fluency ${i <= 3 ? "2D" : (i <= 6 ? "3D" : "4D")} #$i',
        ar: 'طلاقة متعددة الخانات ${i <= 3 ? "عشرات" : (i <= 6 ? "مئات" : "ألوف")} #$i',
        formula: 'All Rules',
        rodCount: 9,
        frames: simpleFrames(99, 100, 105, 'Ripple carry across adjacent rods cleanly.', 'انقل الحمل المتتالي عبر الأعمدة المجاورة.', rod: 6),
        rule: SorobanRuleConfig(
          digits: i <= 3 ? 2 : (i <= 6 ? 3 : 4),
          mixedDigits: i.isEven,
          ruleMode: SorobanRuleMode.allRules,
          allowSubtraction: true,
          rowCount: 5 + (i % 3),
          questionCount: 25,
        ),
      ),
  ];
  chapters.add(SorobanChapter(
    index: 9,
    titleEn: 'Multi-Digit Carries (2D–4D)',
    titleAr: 'الحمل والاستلاف (2–4 خانات)',
    subtitleEn: '8 lessons • Ripple carries & borrows',
    subtitleAr: '8 دروس • الحمل المتتالي بدقة',
    lessons: ch10,
  ));

  // Chapter 11: Soroban Multiplication (×) (8 lessons)
  const multDefs = [
    ('1D × 1D Warmup', 'ضرب رقم × رقم', 'a × b', SorobanOperation.multiplication1Digit, 12, 36, 36, 'Place 3 × 1 = 3 in tens, then 3 × 2 = 6.'),
    ('1D × 1D Fluency', 'إتقان ضرب خانة × خانة', 'a × b', SorobanOperation.multiplication1Digit, 7, 42, 56, 'Multiply 7 × 8 = 56 directly on adjacent rods.'),
    ('2D × 1D Basics', 'ضرب عشرات × آحاد (أساسي)', 'ab × c', SorobanOperation.multiplication1Digit, 20, 26, 26, 'Start with tens: 2×1=20, then ones: 3×2=6.'),
    ('2D × 1D Carries', 'ضرب عشرات × آحاد (مع حمل)', 'ab × c', SorobanOperation.multiplication1Digit, 120, 140, 148, 'Add partial products left-to-right cleanly.'),
    ('3D × 1D Basics', 'ضرب مئات × آحاد', 'abc × d', SorobanOperation.multiplication1Digit, 300, 360, 369, 'Shift one rod right for every next digit.'),
    ('3D × 1D Speed', 'سرعة ضرب المئات', 'abc × d', SorobanOperation.multiplication1Digit, 400, 520, 536, 'Keep tens/ones aligned for each partial product.'),
    ('2D × 2D Intro', 'مقدمة ضرب عشرات × عشرات', 'ab × cd', SorobanOperation.multiplication2Digit, 200, 260, 276, 'Add a×c, a×d, b×c, b×d by rod offset.'),
    ('2D × 2D Mastery', 'إتقان ضرب عشرات × عشرات', 'ab × cd', SorobanOperation.multiplication2Digit, 400, 680, 714, 'Use left-to-right mental carry smoothly.'),
  ];
  final ch11 = <SorobanLesson>[
    for (var i = 0; i < multDefs.length; i++)
      mk(
        id: 'c11_l${i + 1}',
        ch: 10,
        en: 'Multiply: ${multDefs[i].$1}',
        ar: 'الضرب: ${multDefs[i].$2}',
        formula: multDefs[i].$3,
        rodCount: 9,
        op: multDefs[i].$4,
        frames: simpleFrames(
          multDefs[i].$5,
          multDefs[i].$6,
          multDefs[i].$7,
          multDefs[i].$8,
          'اجمع النواتج الجزئية من اليسار لليمين بدقة.',
          rod: 7,
        ),
        rule: SorobanRuleConfig(
          digits: i < 2 ? 1 : (i < 6 ? 2 : 3),
          ruleMode: SorobanRuleMode.allRules,
          allowSubtraction: false,
          rowCount: 2,
          questionCount: 15,
        ),
      ),
  ];
  chapters.add(SorobanChapter(
    index: 10,
    titleEn: 'Soroban Multiplication (×)',
    titleAr: 'الضرب على السوروبان (×)',
    subtitleEn: '8 lessons • 1D×1D through 2D×2D',
    subtitleAr: '8 دروس • من خانة واحدة حتى خانتين × خانتين',
    lessons: ch11,
  ));

  // Chapter 12: Soroban Division (÷) & Grand Master (6 lessons)
  const divDefs = [
    ('2D ÷ 1D Exact', 'قسمة عشرات ÷ آحاد', 'ab ÷ c', SorobanOperation.division, 24, 12, 8, 'Subtract 3×8 = 24 from the dividend rod.'),
    ('3D ÷ 1D Exact', 'قسمة مئات ÷ آحاد', 'abc ÷ d', SorobanOperation.division, 126, 26, 21, 'Divide 12÷6=2, then 6÷6=1 → 21.'),
    ('4D ÷ 1D Exact', 'قسمة ألوف ÷ آحاد', 'abcd ÷ e', SorobanOperation.division, 480, 160, 120, 'Work left-to-right digit by digit cleanly.'),
    ('3D ÷ 2D Exact', 'قسمة مئات ÷ عشرات', 'abc ÷ de', SorobanOperation.division, 144, 24, 12, 'Estimate leading quotient, subtract partial product.'),
  ];
  final ch12 = <SorobanLesson>[
    for (var i = 0; i < divDefs.length; i++)
      mk(
        id: 'c12_l${i + 1}',
        ch: 11,
        en: 'Divide: ${divDefs[i].$1}',
        ar: 'القسمة: ${divDefs[i].$2}',
        formula: divDefs[i].$3,
        rodCount: 11,
        op: divDefs[i].$4,
        frames: simpleFrames(
          divDefs[i].$5,
          divDefs[i].$6,
          divDefs[i].$7,
          divDefs[i].$8,
          'اطرح حاصل الضرب الجزئي من المقسوم خطوة بخطوة.',
          rod: 8,
        ),
        rule: SorobanRuleConfig(
          digits: i < 2 ? 2 : 3,
          ruleMode: SorobanRuleMode.allRules,
          allowSubtraction: true,
          rowCount: 2,
          questionCount: 15,
        ),
      ),
    for (var i = 5; i <= 6; i++)
      mk(
        id: 'c12_l$i',
        ch: 11,
        en: 'Grand Master Drill #${i - 4} (${i == 5 ? "6D" : "Millions"})',
        ar: 'تحدي الأستاذ الأكبر #${i - 4} (${i == 5 ? "100K" : "ملايين"})',
        formula: 'Soroban Master',
        rodCount: 11,
        frames: simpleFrames(1000, 5000, 12500, 'Visualize beads effortlessly across all rods.', 'تخيّل الخرزات بوضوح على جميع الأعمدة.', rod: 6),
        rule: SorobanRuleConfig(
          digits: i == 5 ? 6 : 7,
          mixedDigits: true,
          ruleMode: SorobanRuleMode.allRules,
          allowSubtraction: true,
          rowCount: i == 5 ? 6 : 8,
          questionCount: 15,
        ),
      ),
  ];
  chapters.add(SorobanChapter(
    index: 11,
    titleEn: 'Division (÷) & Grand Master',
    titleAr: 'القسمة (÷) وتحدي الأستاذ',
    subtitleEn: '6 lessons • Exact division & Millions graduation',
    subtitleAr: '6 دروس • القسمة الدقيقة وتخرج الأستاذ',
    lessons: ch12,
  ));

  return chapters;
}

/// Complete **12-chapter, 110-lesson** interactive Soroban curriculum.
final List<SorobanChapter> kSorobanChapters110 = _buildCurriculum110();

/// Flat ordered list of all **110** lessons (`orderIndex 0..109`).
final List<SorobanLesson> kAllSorobanLessons = [
  for (final ch in kSorobanChapters110) ...ch.lessons,
];

const int kTotalSorobanLessons110 = 110;

/// Mandatory sequential unlock check: lesson `0` is always unlocked;
/// lesson `i` unlocks strictly once lesson `i - 1` is completed.
bool isLessonUnlocked(int orderIndex, Set<String> completedIds) {
  if (orderIndex <= 0) return true;
  if (orderIndex >= kAllSorobanLessons.length) return false;
  return completedIds.contains(kAllSorobanLessons[orderIndex - 1].id);
}
