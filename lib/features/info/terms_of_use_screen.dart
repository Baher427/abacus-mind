import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/constants/app_links.dart';
import '../../core/theme/brand_palette.dart';
import '../../shared/widgets/responsive.dart';

/// 100% offline **Terms of Use** screen (Articles 1–7 matching `/terms`).
class TermsOfUseScreen extends StatelessWidget {
  const TermsOfUseScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final articles = isAr
        ? const [
            (
              'المادة 1: التعريف بالخدمة وقبول الشروط',
              'يُعد تطبيق Abacus Mind مشروعاً تعليمياً مستقلاً ومجانياً تماماً لتعليم الحساب الذهني والسوروبان الياباني.\nالمطور: باهر بطرس | الدولة: مصر.\nباستخدامك للتطبيق أو تنزيله فإنك تقر بموافقتك الكاملة على هذه الشروط.',
            ),
            (
              'المادة 2: الترخيص الشخصي المجاني',
              'يُمنح المستخدم ترخيصاً شخصياً مجانياً وغير حصري وغير قابل للتحويل لتثبيت واستخدام التطبيق لأغراض التعليم الفردي أو الأسري أو الصفي غير التجاري. لا يفرض التطبيق أي اشتراكات أو رسوم أو إعلانات.',
            ),
            (
              'المادة 3: حقوق الملكية الفكرية',
              'جميع حقوق الملكية الفكرية — بما تشمله من الشيفرة البرمجية، ومحرك الحساب والقسمة التعليمية، ومنهج الـ 110 درساً، وتصميمات الواجهة، والـ 200 ملصق أصلي داخل ألبوم الجوائز — مملوكة حصرياً.\nالمطور: باهر بطرس | الدولة: مصر.',
            ),
            (
              'المادة 4: الاستخدامات المحظورة',
              'يُحظر تعديل التطبيق أو إعادة حزمه أو فك تشفيره (Decompiling) أو إزالة نسبته للمطور، كما يُحظر إعادة توزيع ملف APK عبر قنوات غير رسمية أو استغلاله تجارياً أو بيعه تحت أي مسمى.',
            ),
            (
              'المادة 5: القنوات الرسمية والتحديثات',
              'القناة الرسمية الوحيدة لتنزيل التطبيق والتحقق من بصمته الرقمية (SHA-256) هي الموقع الرسمي https://abacus-mind.vercel.app وصفحة الإصدارات المرتبطة به على GitHub. لا يتحمل المطور أي مسؤولية عن نسخ مُنزَّلة من مصادر أخرى.',
            ),
            (
              'المادة 6: إخلاء المسؤولية',
              'يُقدَّم التطبيق «كما هو» بغرض الدعم التعليمي والتدريب الذاتي. يبذل المطور أقصى جهد لضمان دقة المسائل الحسابية وأداء التطبيق، دون تقديم ضمانات قانونية صريحة أو ضمنية تتجاوز الاستخدام التعليمي المشروع.',
            ),
            (
              'المادة 7: القانون الواجب التطبيق والنسخة المعتمدة',
              'تخضع هذه الشروط وتُفسَّر وفق قوانين جمهورية مصر العربية. وفي حال وجود أي اختلاف بين الترجمة الإنجليزية والنص العربي، يكون النص العربي هو المرجع القانوني المعتمد.',
            ),
          ]
        : const [
            (
              'Article 1: Acceptance of Terms',
              'Abacus Mind is an independent, 100% free educational app for Japanese Soroban and mental arithmetic.\nDeveloper: Baher Boutros | Country: Egypt.\nBy downloading or using the app, you agree to these terms.',
            ),
            (
              'Article 2: Free Personal Educational License',
              'You are granted a free, non-exclusive, non-transferable license to install and use Abacus Mind for personal, family, or non-commercial classroom learning. There are no ads, fees, or subscriptions.',
            ),
            (
              'Article 3: Intellectual Property',
              'All intellectual property — including source code, math & non-rounding division engines, 110 interactive lessons, UI designs, and all 200 original reward stickers — is exclusively owned by:\nDeveloper: Baher Boutros | Country: Egypt.',
            ),
            (
              'Article 4: Prohibited Conduct',
              'Tampering with, repackaging, decompiling, removing attribution, selling, or redistributing unofficial APK copies of Abacus Mind is strictly prohibited.',
            ),
            (
              'Article 5: Official Channels & Integrity',
              'The only official source for downloads and SHA-256 binary verification is https://abacus-mind.vercel.app and its linked official GitHub Releases repository.',
            ),
            (
              'Article 6: Disclaimer',
              'The app is provided "as is" for educational practice. Every effort is made to ensure mathematical accuracy and smooth performance, without warranties beyond fair educational use.',
            ),
            (
              'Article 7: Governing Law & Binding Text',
              'These terms are governed by the laws of the Arab Republic of Egypt. In the event of any discrepancy between English and Arabic translations, the Arabic text is legally binding.',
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
        key: const Key('terms_of_use_screen'),
        appBar: AppBar(
          backgroundColor: kBrandNavy,
          title: Text(
            isAr ? 'شروط الاستخدام' : 'Terms of Use',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
        ),
        body: AdaptivePageContainer(
          maxWidth: 720,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: kBrandGold.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: kBrandGold.withValues(alpha: 0.55),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      LucideIcons.scale,
                      color: kBrandGold,
                      size: 19,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        isAr
                            ? 'النص العربي هو النسخة القانونية المعتمدة والمُلزمة. جميع الحقوق محفوظة — المطور: باهر بطرس | الدولة: مصر.'
                            : 'The Arabic text is the legally binding version. All rights reserved — Developer: Baher Boutros | Country: Egypt.',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.8,
                          fontWeight: FontWeight.w700,
                          height: 1.55,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              for (final (heading, body) in articles) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: kBrandNavySurface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: kBrandNavyOutline),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        heading,
                        style: const TextStyle(
                          color: kBrandGold,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        body,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13.5,
                          height: 1.75,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
              const SizedBox(height: 6),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: kBrandTeal,
                  side: BorderSide(color: kBrandTeal.withValues(alpha: 0.5)),
                ),
                onPressed: () => AppLinks.openOfficialUrl(
                  context,
                  AppLinks.termsUrl,
                  titleAr: 'شروط الاستخدام على الموقع الرسمي',
                ),
                icon: const Icon(LucideIcons.externalLink, size: 15),
                label: Text(
                  isAr ? 'عرض النسخة على الموقع الرسمي' : 'View on Official Site',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
