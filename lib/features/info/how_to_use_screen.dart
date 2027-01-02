import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/theme/brand_palette.dart';
import '../../shared/widgets/responsive.dart';

/// 100% offline **Quick Usage Guide** covering every Abacus Mind mode.
class HowToUseScreen extends StatelessWidget {
  const HowToUseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final guides = isAr
        ? const [
            (
              LucideIcons.grid3x3,
              kBrandGold,
              'الوضع الحر (Free Abacus)',
              'معداد ياباني حقيقي حتى 13 عموداً بتجاوب فوري مع اللمس والسحب وصوت خرزات متزامن. على الأجهزة اللوحية وهواتف أندرويد يدعم فتحه في نافذة منبثقة أفقية مريحة مع زر تدوير سريع، وتصفير فوري للمعداد بلمسة واحدة.',
            ),
            (
              LucideIcons.sparkles,
              kBrandTeal,
              'اشرح أي مسألة (القسمة بدون تقريب)',
              'اكتب أي مسألة جمع أو طرح حتى 15 صفاً ومئات الملايين، أو ضرباً، أو قسمة مطوّلة. يعرض التطبيق خطوات الحل كلمة بكلمة بالتزامن مع حركة كل خرزة والأسهم. في القسمة يعتمد محركنا على التجربة والتحقق المباشر للرقم الأول دون أي تقريب يربك الطالب، مع التعامل التلقائي مع حفظ الصفر والكسور العشرية.',
            ),
            (
              LucideIcons.graduationCap,
              Color(0xFF60A5FA),
              'الدروس التفاعلية (110 درساً)',
              'منهج متدرّج في 12 فصلاً يبدأ من تمثيل الخرزات البسيطة ثم الأصدقاء الصغار (5) والأصدقاء الكبار (10) وصولاً للضرب والقسمة. كل درس يتكون من عرض متحرك هادئ ثم تدريب تفاعلي بتلميحات ثلاثية المستويات.',
            ),
            (
              LucideIcons.timer,
              Color(0xFFF59E0B),
              'وضع التحدي والوضع الهادئ والفلاش',
              '• وضع التحدي: جولات موقوتة مع أرقام واضحة في عمود واحد يتمركز تلقائياً بهدوء دون تشتيت.\n• الوضع الهادئ: تدريب بدون ضغط وقت مع مؤشر هدية كل 5 مسائل صحيحة.\n• الفلاش (Flash Anzan): تدريب الذاكرة البصرية وسرعة الحساب الذهني مع وضع للتحدي وآخر للمراجعة بالكشف عند اللمس.',
            ),
            (
              LucideIcons.trophy,
              Color(0xFF34D399),
              'ألبوم الجوائز والـ 200 ملصق أصلي',
              'ابدأ بـ 10 ملصقات مجانية (ملصق من كل قسم) لتزيين المعداد مباشرة. افتح ملصقات جديدة عند إكمال أي درس جديد، أو تحقيق دقة 75% فأكثر في التحدي والفلاش، أو حل كل 5 مسائل صحيحة في الوضع الهادئ، واحصل على مكافأة ملصقين معاً عند التدريب 3 أيام متتالية.',
            ),
          ]
        : const [
            (
              LucideIcons.grid3x3,
              kBrandGold,
              'Free Abacus (Up to 13 Rods)',
              'A responsive Japanese Soroban up to 13 rods with crisp synchronized bead sound and haptics. Automatically adapts to landscape pop-up / multi-window mode on supported Android devices and tablets.',
            ),
            (
              LucideIcons.sparkles,
              kBrandTeal,
              'Solve Any Problem (No-Rounding Division)',
              'Enter up to 15 vertical rows, multiplication, or long division. Watch each bead glide with word-by-word explanation arrows. Division uses direct leading-digit estimation and verification without confusing rounding, plus zero-placeholder and automatic decimal continuation.',
            ),
            (
              LucideIcons.graduationCap,
              Color(0xFF60A5FA),
              'Interactive Lessons (110 Lessons)',
              'Twelve progressive chapters covering bead basics, Small Friends (5), Big Friends (10), multiplication, and division — each with a calm animated walkthrough followed by interactive drills and 3-tier hints.',
            ),
            (
              LucideIcons.timer,
              Color(0xFFF59E0B),
              'Challenge, Zen & Flash Anzan',
              '• Challenge Mode: timed rounds with large single-column silent auto-centering rows.\n• Zen Mode: untimed calm practice awarding a sticker gift every 5 correct answers.\n• Flash Anzan: visual speed training with both Challenge input and tap-to-reveal Training modes.',
            ),
            (
              LucideIcons.trophy,
              Color(0xFF34D399),
              'Rewards Album & 200 Original Stickers',
              'Start with 10 free starter stickers (1 per category) to decorate your Soroban right away. Earn new stickers from lessons, ≥75% Challenge/Flash accuracy, every 5 Zen solutions, and a 2-sticker bonus for 3-day streaks.',
            ),
          ];

    return Theme(
      data: ThemeData.dark(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: const Color(0xFF0E1524),
        colorScheme: const ColorScheme.dark(
          primary: kBrandGold,
          secondary: kBrandTeal,
          surface: kBrandNavySurface,
          onSurface: kBrandCream,
        ),
      ),
      child: Scaffold(
        key: const Key('how_to_use_screen'),
        appBar: AppBar(
          backgroundColor: kBrandNavy,
          title: Text(
            isAr ? 'دليل الاستخدام السريع' : 'Quick Usage Guide',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
        ),
        body: AdaptivePageContainer(
          maxWidth: 720,
          child: ListView.separated(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            itemCount: guides.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (context, index) {
              final (icon, accent, title, body) = guides[index];
              return Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: kBrandNavySurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: accent.withValues(alpha: 0.30)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(icon, color: accent, size: 19),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      body,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.84),
                        fontSize: 13.5,
                        height: 1.7,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
