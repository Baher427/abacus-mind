import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../theme/brand_palette.dart';

/// Centralized official links and independent developer attribution for
/// **Abacus Mind** (developed solely by **Developer: Baher Boutros** | **Country: Egypt**).
class AppLinks {
  const AppLinks._();

  static const String appName = 'Abacus Mind';
  static const String appVersion = '1.0.7';
  static const String baseUrl = 'https://abacus-mind.vercel.app';
  static const String homeUrl = '$baseUrl/';
  static const String termsUrl = '$baseUrl/terms';
  static const String privacyUrl = '$baseUrl/privacy';
  static const String aboutUrl = '$baseUrl/about';

  static const String developerLabelAr = 'المطور: باهر بطرس';
  static const String countryLabelAr = 'الدولة: مصر';
  static const String developerAr = '$developerLabelAr | $countryLabelAr';
  static const String developerFullAr =
      'المطور: باهر بطرس | الدولة: جمهورية مصر العربية';
  static const String developerLabelEn = 'Developer: Baher Boutros';
  static const String countryLabelEn = 'Country: Egypt';
  static const String developerEn = '$developerLabelEn | $countryLabelEn';

  /// Opens [url] externally via `url_launcher`. If offline or no browser is
  /// available, presents a calm Arabic/English dialog with a 1-tap Copy button.
  static Future<void> openOfficialUrl(
    BuildContext context,
    String url, {
    String? titleAr,
  }) async {
    final uri = Uri.tryParse(url.trim());
    var launched = false;
    if (uri != null && uri.scheme == 'https') {
      try {
        launched = await launchUrl(
          uri,
          mode: LaunchMode.externalApplication,
        );
      } catch (_) {
        launched = false;
      }
    }
    if (!launched && context.mounted) {
      await showCopyUrlFallbackDialog(
        context,
        url: url,
        titleAr: titleAr ?? 'الموقع الرسمي لتطبيق Abacus Mind',
      );
    }
  }

  /// Shares the official download website link via native share sheet, falling
  /// back gracefully to copying the link to the clipboard.
  static Future<void> shareOfficialAppLink(BuildContext context) async {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final text = isAr
        ? 'جرّب تطبيق Abacus Mind لتعليم الحساب الذهني والسوروبان الياباني مجاناً بدون إعلانات\nالمطور: باهر بطرس | الدولة: مصر\n$baseUrl'
        : 'Try Abacus Mind — free, ad-free Japanese Soroban & mental arithmetic trainer\nDeveloper: Baher Boutros | Country: Egypt\n$baseUrl';
    try {
      await Share.share(text, subject: 'Abacus Mind');
    } catch (_) {
      await Clipboard.setData(const ClipboardData(text: baseUrl));
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'تم نسخ رابط التحميل الرسمي'
                  : 'Official download link copied',
            ),
          ),
        );
      }
    }
  }

  /// Offline-safe fallback dialog letting users copy the official URL in 1 tap.
  static Future<void> showCopyUrlFallbackDialog(
    BuildContext context, {
    required String url,
    required String titleAr,
  }) async {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: kBrandNavySurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: kBrandGold.withValues(alpha: 0.45)),
        ),
        title: Row(
          children: [
            const Icon(LucideIcons.globe, color: kBrandGold, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isAr ? titleAr : 'Official Website',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              isAr
                  ? 'يبدو أن المتصفح غير متاح أو الجهاز غير متصل بالإنترنت حالياً. يمكنك نسخ الرابط وفتحه لاحقاً:'
                  : 'Unable to open the browser right now. Copy the official link below to open later:',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.8),
                fontSize: 13,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 12),
            Directionality(
              textDirection: TextDirection.ltr,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                decoration: BoxDecoration(
                  color: kBrandNavy,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: kBrandNavyOutline),
                ),
                child: SelectableText(
                  url,
                  style: const TextStyle(
                    color: kBrandTeal,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              isAr ? 'إغلاق' : 'Close',
              style: const TextStyle(color: Colors.white70),
            ),
          ),
          FilledButton.icon(
            style: FilledButton.styleFrom(
              backgroundColor: kBrandGold,
              foregroundColor: kBrandNavy,
            ),
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: url));
              if (ctx.mounted) {
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      isAr ? 'تم نسخ الرابط بنجاح' : 'Link copied',
                    ),
                  ),
                );
              }
            },
            icon: const Icon(LucideIcons.copy, size: 15),
            label: Text(
              isAr ? 'نسخ الرابط' : 'Copy URL',
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
