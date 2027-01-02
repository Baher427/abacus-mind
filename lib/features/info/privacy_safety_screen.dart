import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/constants/app_links.dart';
import '../../core/theme/brand_palette.dart';
import '../../shared/widgets/responsive.dart';

/// 100% offline **Privacy Policy, Child Safety & Binary Security** screen.
class PrivacySafetyScreen extends StatelessWidget {
  const PrivacySafetyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final blocks = isAr
        ? const [
            (
              LucideIcons.shieldCheck,
              Color(0xFF22C55E),
              'التزام صريح بحماية الأطفال',
              'صُمّم تطبيق Abacus Mind ليكون بيئة آمنة ومناسبة تماماً للأطفال والطلاب:\n• خالٍ من الإعلانات بنسبة 100%.\n• لا يتطلب تسجيل دخول أو بريد إلكتروني أو رقم هاتف.\n• لا يحتوي على أي أدوات تتبّع أو تحليلات طرف ثالث.\n• لا يجمع أو يبيع أو يشارك أي بيانات شخصية مع أي جهة.',
            ),
            (
              LucideIcons.hardDrive,
              kBrandTeal,
              'كل بيانات التعلّم تبقى على جهازك فقط',
              'جميع إعدادات المعداد، وتقدم الدروس الـ 110، وأرقام التحديات، والـ 200 ملصق التي يجمعها الطفل في ألبوم الجوائز، وأوراق الامتحانات المحفوظة تُخزّن محلياً على جهازك وحده ولا تُرفع إلى أي خادم خارجي.',
            ),
            (
              LucideIcons.wifi,
              kBrandGold,
              'أذونات الشبكة والتحديثات الرسمية',
              'يستخدم التطبيق الاتصال بالإنترنت بشكل محدود فقط للتحقق من وجود إصدار أحدث وتنزيل التحديث الرسمي الموقّع رقمياً عند توفره، مع إمكانية العمل بدون إنترنت حتى مهلة التحقق الدورية.',
            ),
            (
              LucideIcons.fingerprint,
              Color(0xFF60A5FA),
              'أمان الملفات والتحقق الرقمي (SHA-256)',
              'كل تحديث يُنزّل من القناة الرسمية يُفحص تلقائياً عبر بصمة SHA-256 وتوقيع المطور الرسمي (المطور: باهر بطرس | الدولة: مصر) قبل السماح بالتثبيت، ويُحذف فوراً إذا لم يطابق البصمة الأمنية.',
            ),
          ]
        : const [
            (
              LucideIcons.shieldCheck,
              Color(0xFF22C55E),
              'Strict Child Safety Pledge',
              'Abacus Mind is built to be completely safe for children and students:\n• 100% ad-free with zero pop-ups or purchases.\n• Zero login, email, phone number, or account walls.\n• Zero tracking SDKs or third-party analytics.\n• Zero personal data collection, sharing, or selling.',
            ),
            (
              LucideIcons.hardDrive,
              kBrandTeal,
              'All Progress Stays Strictly Local',
              'Your Soroban themes, lesson progress, challenge records, unlocked 200-sticker Rewards Album, and saved exam sheets live exclusively on your device.',
            ),
            (
              LucideIcons.wifi,
              kBrandGold,
              'Limited Network & Update Permissions',
              'Network access is used solely to check for official signed app updates and verify version availability — the entire learning experience runs offline.',
            ),
            (
              LucideIcons.fingerprint,
              Color(0xFF60A5FA),
              'Binary Integrity (SHA-256 Verification)',
              'Every official update is checked against its exact SHA-256 checksum and signing certificate (Developer: Baher Boutros | Country: Egypt) prior to installation and deleted immediately if verification fails.',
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
        key: const Key('privacy_safety_screen'),
        appBar: AppBar(
          backgroundColor: kBrandNavy,
          title: Text(
            isAr
                ? 'سياسة الخصوصية وحماية الأطفال'
                : 'Privacy & Child Safety',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
          ),
        ),
        body: AdaptivePageContainer(
          maxWidth: 720,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
            children: [
              for (final (icon, accent, title, body) in blocks) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: kBrandNavySurface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: accent.withValues(alpha: 0.35)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(icon, color: accent, size: 20),
                          const SizedBox(width: 8),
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
                          color: Colors.white.withValues(alpha: 0.85),
                          fontSize: 13.5,
                          height: 1.72,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: kBrandTeal,
                  side: BorderSide(color: kBrandTeal.withValues(alpha: 0.5)),
                ),
                onPressed: () => AppLinks.openOfficialUrl(
                  context,
                  AppLinks.privacyUrl,
                  titleAr: 'سياسة الخصوصية على الموقع الرسمي',
                ),
                icon: const Icon(LucideIcons.externalLink, size: 15),
                label: Text(
                  isAr ? 'عرض السياسة على الموقع الرسمي' : 'View on Official Site',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
