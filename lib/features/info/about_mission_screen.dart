import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/constants/app_links.dart';
import '../../core/theme/brand_palette.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/soroban_logo.dart';

/// 100% offline **Educational Mission & About the Developer** screen.
class AboutMissionScreen extends StatelessWidget {
  const AboutMissionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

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
        key: const Key('about_mission_screen'),
        appBar: AppBar(
          backgroundColor: kBrandNavy,
          title: Text(
            isAr ? 'الرسالة التعليمية وعن المطور' : 'Mission & Developer',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
        ),
        body: AdaptivePageContainer(
          maxWidth: 720,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              // Brand header card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [kBrandNavyLight, kBrandNavy],
                  ),
                  border: Border.all(
                    color: kBrandGold.withValues(alpha: 0.40),
                  ),
                ),
                child: Column(
                  children: [
                    const AbacusMindLogo(size: 76),
                    const SizedBox(height: 12),
                    const Text(
                      AppLinks.appName,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        _AttributionChip(
                          icon: LucideIcons.userCheck,
                          label: isAr
                              ? AppLinks.developerLabelAr
                              : AppLinks.developerLabelEn,
                        ),
                        _AttributionChip(
                          icon: LucideIcons.mapPin,
                          label: isAr
                              ? AppLinks.countryLabelAr
                              : AppLinks.countryLabelEn,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: kBrandTeal.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: kBrandTeal.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          'v${AppLinks.appVersion}  •  100% Free & Offline',
                          style: const TextStyle(
                            color: kBrandTeal,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // Educational message card
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: kBrandNavySurface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: kBrandNavyOutline),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          LucideIcons.heartHandshake,
                          color: kBrandGold,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isAr
                                ? 'رسالة إلى كل طفل وولي أمر'
                                : 'A Note to Parents & Young Learners',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      isAr
                          ? 'صنعتُ تطبيق Abacus Mind كمشروع شخصي مستقل نابع من قناعة بسيطة: الحساب الذهني ليس سباقاً مع آلة حاسبة، ولا مجرد حفظ جامد لجداول الأرقام. هو تدريب هادئ يبني لدى الطفل التركيز، والقدرة على التخيل، والثقة في قدرته على الفهم وحل المشكلات بنفسه.\n\nكل تفصيلة في هذا التطبيق — من صوت وحركة خرزات السوروبان الياباني، إلى شرح القسمة المطوّلة خطوة بخطوة بطريقة التجربة والتحقق المباشر دون تقريب مربك، وحتى الـ 200 ملصق أصلي داخل ألبوم الجوائز — صُمّمت لتجعل وقت التعلم ممتعاً وهادئاً وخالياً تماماً من الإعلانات والمشتتات.\n\nإلى كل طفل يتدرب اليوم: الخطأ جزء طبيعي من التعلم. خذ وقتك، جرّب بهدوء، وتذكّر أن خمس دقائق من التركيز الصادق يومياً تصنع فرقاً حقيقياً مع الوقت.'
                          : 'I built Abacus Mind as an independent personal project rooted in a simple belief: mental arithmetic is not a race against a calculator, nor rote memorization. It is calm daily practice that builds focus, visualization, and genuine confidence.\n\nEvery detail — from the tactile Japanese Soroban beads and step-by-step non-rounding trial-and-check division engine, to the 200 original reward stickers — is crafted to offer a peaceful, distraction-free, 100% ad-free space for children and families.\n\nTo every learner: mistakes are part of growing. Take your time, enjoy the rhythm of the beads, and watch your confidence rise day by day.',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.86),
                        fontSize: 14,
                        height: 1.75,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // Official website CTA
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: kBrandNavySurface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: kBrandTeal.withValues(alpha: 0.35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isAr ? 'الموقع الرسمي والمشاركة' : 'Official Website',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        AppLinks.baseUrl,
                        style: const TextStyle(
                          color: kBrandTeal,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(
                              backgroundColor: kBrandGold,
                              foregroundColor: kBrandNavy,
                            ),
                            onPressed: () => AppLinks.openOfficialUrl(
                              context,
                              AppLinks.aboutUrl,
                              titleAr: 'صفحة عن التطبيق والمطور',
                            ),
                            icon: const Icon(LucideIcons.globe, size: 16),
                            label: Text(
                              isAr ? 'فتح الموقع' : 'Open Site',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              side: const BorderSide(color: kBrandNavyOutline),
                            ),
                            onPressed: () =>
                                AppLinks.shareOfficialAppLink(context),
                            icon: const Icon(LucideIcons.share2, size: 16),
                            label: Text(
                              isAr ? 'مشاركة الرابط' : 'Share Link',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AttributionChip extends StatelessWidget {
  const _AttributionChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
      decoration: BoxDecoration(
        color: kBrandGold.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: kBrandGold.withValues(alpha: 0.42)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: kBrandGold, size: 13.5),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: kBrandGold,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}
