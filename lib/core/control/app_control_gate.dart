import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/widgets/soroban_logo.dart';
import '../theme/brand_palette.dart';
import 'control_controller.dart';
import 'control_evaluator.dart';
import 'in_app_updater.dart';

/// Unified Navy / Warm-Gold / Teal remote-control gate enforcing release
/// signature integrity, maintenance mode, **in-app multi-part resumable APK
/// force & optional updates**, and 10-day offline verification.
class AppControlGate extends StatefulWidget {
  const AppControlGate({
    super.key,
    required this.control,
    required this.child,
  });

  final AppControlController control;
  final Widget child;

  @override
  State<AppControlGate> createState() => _AppControlGateState();
}

class _AppControlGateState extends State<AppControlGate>
    with WidgetsBindingObserver {
  bool _dialogOpen = false;

  static const _bg = kBrandNavy;
  static const _card = kBrandNavySurface;
  static const _gold = kBrandGold;
  static const _teal = kBrandTeal;
  static const _danger = Color(0xFFFF6B6B);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.control.addListener(_onControlChanged);
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowOptional());
  }

  @override
  void didUpdateWidget(covariant AppControlGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.control != widget.control) {
      oldWidget.control.removeListener(_onControlChanged);
      widget.control.addListener(_onControlChanged);
      WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowOptional());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.control.removeListener(_onControlChanged);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.control.onAppResumed();
    }
  }

  void _onControlChanged() {
    if (!mounted) return;
    setState(() {});
    WidgetsBinding.instance.addPostFrameCallback((_) => _maybeShowOptional());
  }

  Future<void> _maybeShowOptional() async {
    if (!mounted || _dialogOpen || !widget.control.shouldShowOptionalDialog) {
      return;
    }
    _dialogOpen = true;
    widget.control.markOptionalDialogShown();
    final l10n = AppLocalizations.of(context)!;

    await showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) {
        return AnimatedBuilder(
          animation: widget.control,
          builder: (_, _) {
            final cfg = widget.control.config;
            final updater = widget.control.updater;
            final busy = updater.phase == UpdateDownloadPhase.downloading ||
                updater.phase == UpdateDownloadPhase.probing ||
                updater.phase == UpdateDownloadPhase.verifying;
            return AlertDialog(
              backgroundColor: _card,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
                side: const BorderSide(color: Color(0x55E8AD36)),
              ),
              contentPadding: const EdgeInsets.fromLTRB(22, 22, 22, 16),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const AbacusMindLogo(size: 64),
                  const SizedBox(height: 12),
                  Text(
                    l10n.controlOptionalUpdateTitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: kBrandCream,
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    cfg.optionalUpdateMessage,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.82),
                      fontSize: 13.5,
                      height: 1.45,
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (cfg.hasDirectApk)
                    _InAppUpdatePanel(
                      control: widget.control,
                      accent: _gold,
                    )
                  else
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const Key('optional_update_now_button'),
                        style: FilledButton.styleFrom(
                          backgroundColor: _gold,
                          foregroundColor: kBrandNavy,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        onPressed: () {
                          Navigator.of(dialogCtx).pop();
                          widget.control.openUpdateUrl();
                        },
                        icon: const Icon(LucideIcons.download, size: 18),
                        label: Text(
                          l10n.controlUpdateNow,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  if (!busy) ...[
                    const SizedBox(height: 8),
                    TextButton(
                      key: const Key('optional_update_later_button'),
                      onPressed: () async {
                        await widget.control.dismissOptionalUpdate();
                        if (dialogCtx.mounted) Navigator.of(dialogCtx).pop();
                      },
                      child: Text(
                        l10n.controlLater,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.72),
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );

    _dialogOpen = false;
  }

  @override
  Widget build(BuildContext context) {
    final control = widget.control;
    if (control.isBypassed) return widget.child;

    final l10n = AppLocalizations.of(context)!;
    return switch (control.decision) {
      ControlDecision.tampered => _BlockingControlScreen(
          key: const Key('control_tampered_screen'),
          accent: _danger,
          icon: LucideIcons.shieldAlert,
          title: l10n.controlTamperTitle,
          message: l10n.controlTamperBody,
          primaryLabel: l10n.controlOfficialDownload,
          primaryIcon: LucideIcons.externalLink,
          onPrimary: control.openUpdateUrl,
          checking: false,
        ),
      ControlDecision.maintenance => _BlockingControlScreen(
          key: const Key('control_maintenance_screen'),
          accent: _gold,
          icon: LucideIcons.wrench,
          title: l10n.controlMaintenanceTitle,
          message: control.config.maintenanceMessage,
          primaryLabel:
              control.isChecking ? l10n.controlChecking : l10n.controlRetry,
          primaryIcon: LucideIcons.refreshCw,
          onPrimary: control.isChecking ? null : control.retryVerification,
          checking: control.isChecking,
        ),
      ControlDecision.forceUpdate => _BlockingControlScreen(
          key: const Key('control_force_update_screen'),
          accent: _gold,
          icon: LucideIcons.arrowUpCircle,
          title: l10n.controlForceUpdateTitle,
          message: control.config.forceUpdateMessage,
          customActionArea: control.config.hasDirectApk
              ? _InAppUpdatePanel(control: control, accent: _gold)
              : null,
          primaryLabel: l10n.controlUpdateNow,
          primaryIcon: LucideIcons.download,
          onPrimary: control.openUpdateUrl,
          secondaryLabel: control.config.hasDirectApk
              ? null
              : (control.isChecking ? l10n.controlChecking : l10n.controlRetry),
          onSecondary: control.config.hasDirectApk
              ? null
              : (control.isChecking ? null : control.retryVerification),
          checking: control.isChecking,
        ),
      ControlDecision.offlineExpired => _BlockingControlScreen(
          key: const Key('control_offline_screen'),
          accent: _teal,
          icon: LucideIcons.wifiOff,
          title: l10n.controlOfflineTitle,
          message: l10n.controlOfflineBody(control.config.offlineGraceDays),
          primaryLabel:
              control.isChecking ? l10n.controlChecking : l10n.controlRetry,
          primaryIcon: LucideIcons.refreshCw,
          onPrimary: control.isChecking ? null : control.retryVerification,
          checking: control.isChecking,
        ),
      ControlDecision.optionalUpdate || ControlDecision.allow => widget.child,
    };
  }
}

class _InAppUpdatePanel extends StatelessWidget {
  const _InAppUpdatePanel({
    required this.control,
    required this.accent,
  });

  final AppControlController control;
  final Color accent;

  static const Set<String> _redownloadErrorCodes = {
    'invalid_server_file',
    'sha256_mismatch',
    'signature_mismatch',
    'package_mismatch',
    'version_downgrade',
    'corrupt_apk',
  };

  String _errorText(String? code, bool isArabic) {
    return switch (code) {
      'untrusted_url' => isArabic
          ? 'تم رفض رابط التحديث لأنه خارج النطاقات الموثوقة.'
          : 'Update link rejected: untrusted host.',
      'invalid_server_file' => isArabic
          ? 'الملف المستلم من الخادم غير صالح (ليس ملف APK). يرجى المحاولة لاحقاً أو استخدام رابط التحميل البديل.'
          : 'Invalid file received from server (not an APK). Please retry later or use the fallback link.',
      'sha256_mismatch' => isArabic
          ? 'فشل التحقق الأمني من بصمة الملف (SHA-256). تم حذف الملف لحمايتك.'
          : 'SHA-256 integrity check failed. File deleted for your safety.',
      'signature_mismatch' => isArabic
          ? 'شهادة توقيع التحديث غير مطابقة للشهادة الرسمية. تم حذف الملف فوراً.'
          : 'Update signature does not match the official certificate. File deleted.',
      'low_storage' => isArabic
          ? 'لا توجد مساحة تخزين كافية على الجهاز لتحميل التحديث. يرجى تفريغ مساحة ثم المحاولة مجدداً.'
          : 'Not enough storage space to download this update. Free up space and retry.',
      'package_mismatch' => isArabic
          ? 'حزمة التحديث غير مطابقة لهذا التطبيق.'
          : 'Package name mismatch.',
      'version_downgrade' => isArabic
          ? 'تم رفض التحديث لأن إصداره أقدم أو مطابق للإصدار المثبت.'
          : 'Rejected downgrade package.',
      'size_mismatch' || 'incomplete_download' => isArabic
          ? 'حجم الملف المحمّل غير مكتمل. اضغط لإعادة المحاولة والاستئناف.'
          : 'Downloaded file size is incomplete. Tap retry to resume.',
      _ => isArabic
          ? 'انقطع الاتصال أثناء التحميل. تم حفظ التقدم ويمكنك الاستئناف.'
          : 'Connection interrupted. Progress is saved and you can resume.',
    };
  }

  Widget _fallbackLink(bool isArabic) {
    return TextButton(
      key: const Key('inapp_update_fallback_btn'),
      onPressed: control.openUpdateUrl,
      child: Text(
        isArabic ? 'فتح صفحة التحميل كبديل' : 'Open release page instead',
        textAlign: TextAlign.center,
        style: TextStyle(
          color: Colors.white.withValues(alpha: 0.72),
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final updater = control.updater;
    final phase = updater.phase;
    final pctInt = (updater.percent * 100).round();

    Widget primaryBtn({
      required Key key,
      required String label,
      required IconData icon,
      required VoidCallback? onTap,
      Color? bg,
      Color? fg,
      bool spinning = false,
    }) {
      return SizedBox(
        width: double.infinity,
        child: FilledButton(
          key: key,
          style: FilledButton.styleFrom(
            backgroundColor: bg ?? accent,
            foregroundColor: fg ?? kBrandNavy,
            disabledBackgroundColor: (bg ?? accent).withValues(alpha: 0.45),
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          onPressed: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (spinning)
                const SizedBox(
                  width: 18,
                  height: 18,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: kBrandNavy,
                  ),
                )
              else
                Icon(icon, size: 18),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  softWrap: true,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    switch (phase) {
      case UpdateDownloadPhase.idle:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            primaryBtn(
              key: const Key('inapp_update_download_btn'),
              label: isArabic ? 'تحميل التحديث' : 'Download Update',
              icon: LucideIcons.download,
              onTap: control.startInAppUpdate,
            ),
            const SizedBox(height: 6),
            _fallbackLink(isArabic),
          ],
        );

      case UpdateDownloadPhase.probing:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const LinearProgressIndicator(
              color: kBrandGold,
              backgroundColor: kBrandNavyElevated,
              minHeight: 7,
            ),
            const SizedBox(height: 10),
            Text(
              isArabic
                  ? 'جارٍ الاتصال الآمن وتجهيز التحديث...'
                  : 'Connecting securely and preparing download...',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.82),
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        );

      case UpdateDownloadPhase.downloading:
      case UpdateDownloadPhase.paused:
        final isPaused = phase == UpdateDownloadPhase.paused;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: kBrandNavyElevated,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: (isPaused ? kBrandGold : kBrandTeal)
                      .withValues(alpha: 0.45),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        '$pctInt%',
                        key: const Key('inapp_update_percent_text'),
                        style: const TextStyle(
                          color: kBrandCream,
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      Directionality(
                        textDirection:
                            isPaused ? Directionality.of(context) : TextDirection.ltr,
                        child: Text(
                          isPaused
                              ? (isArabic ? 'متوقف مؤقتاً' : 'Paused')
                              : updater.formattedSpeed,
                          key: const Key('inapp_update_speed_text'),
                          style: TextStyle(
                            color: isPaused ? kBrandGold : kBrandTeal,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: updater.totalBytes > 0 ? updater.percent : null,
                      minHeight: 9,
                      color: isPaused ? kBrandGold : kBrandTeal,
                      backgroundColor: Colors.white.withValues(alpha: 0.12),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Text(
                        updater.formattedProgressMb,
                        key: const Key('inapp_update_progress_mb_text'),
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.8),
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  if (!isPaused) ...[
                    const SizedBox(height: 6),
                    Text(
                      isArabic
                          ? 'يستمر التحميل في الخلفية عبر الإشعارات'
                          : 'Download continues in the background via notifications',
                      style: TextStyle(
                        color: kBrandTeal.withValues(alpha: 0.92),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (isPaused) ...[
              primaryBtn(
                key: const Key('inapp_update_resume_btn'),
                label: isArabic ? 'استئناف التحميل' : 'Resume Download',
                icon: LucideIcons.play,
                onTap: control.startInAppUpdate,
              ),
              const SizedBox(height: 6),
              _fallbackLink(isArabic),
            ] else
              OutlinedButton(
                key: const Key('inapp_update_pause_btn'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: kBrandCream,
                  side: BorderSide(color: Colors.white.withValues(alpha: 0.3)),
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                ),
                onPressed: control.pauseInAppUpdate,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(LucideIcons.pause, size: 17),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        isArabic ? 'إيقاف مؤقت' : 'Pause',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        );

      case UpdateDownloadPhase.verifying:
        return primaryBtn(
          key: const Key('inapp_update_verifying_btn'),
          label: isArabic
              ? 'جاري التحقق من سلامة الملف...'
              : 'Verifying file integrity...',
          icon: LucideIcons.shieldCheck,
          onTap: null,
          spinning: true,
        );

      case UpdateDownloadPhase.permissionNeeded:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: kBrandGold.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: kBrandGold.withValues(alpha: 0.45)),
              ),
              child: Text(
                isArabic
                    ? 'فعّل خيار «السماح بتثبيت التطبيقات من هذا المصدر» ثم عد للتطبيق وسيستكمل التثبيت.'
                    : 'Enable "Allow from this source" in settings, then return to continue installing.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: kBrandCream,
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
            ),
            primaryBtn(
              key: const Key('inapp_update_permission_btn'),
              label: isArabic ? 'السماح بالتثبيت والمتابعة' : 'Allow & Continue',
              icon: LucideIcons.shieldCheck,
              bg: kBrandTeal,
              onTap: control.installInAppUpdate,
            ),
          ],
        );

      case UpdateDownloadPhase.readyToInstall:
      case UpdateDownloadPhase.installing:
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: kBrandTeal.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: kBrandTeal.withValues(alpha: 0.5)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(LucideIcons.shieldCheck, color: kBrandTeal, size: 16),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      isArabic
                          ? 'تم تحميل التحديث والتحقق من سلامته'
                          : 'Update downloaded and verified',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: kBrandTeal,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            primaryBtn(
              key: const Key('inapp_update_install_btn'),
              label: isArabic
                  ? 'تم تحميل التحديث — تثبيت الآن'
                  : 'Update Ready — Install Now',
              icon: LucideIcons.packageCheck,
              bg: kBrandTeal,
              onTap: control.installInAppUpdate,
            ),
          ],
        );

      case UpdateDownloadPhase.error:
        final redownload = _redownloadErrorCodes.contains(updater.errorCode);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: _AppControlGateState._danger.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: _AppControlGateState._danger.withValues(alpha: 0.5),
                ),
              ),
              child: Text(
                _errorText(updater.errorCode, isArabic),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFFFD6D6),
                  fontSize: 12.5,
                  height: 1.4,
                ),
              ),
            ),
            primaryBtn(
              key: const Key('inapp_update_retry_btn'),
              label: redownload
                  ? (isArabic ? 'إعادة التحميل' : 'Redownload')
                  : (isArabic ? 'إعادة المحاولة / الاستئناف' : 'Retry / Resume'),
              icon: LucideIcons.refreshCw,
              onTap: control.startInAppUpdate,
            ),
            const SizedBox(height: 6),
            _fallbackLink(isArabic),
          ],
        );
    }
  }
}

class _BlockingControlScreen extends StatelessWidget {
  const _BlockingControlScreen({
    super.key,
    required this.accent,
    required this.icon,
    required this.title,
    required this.message,
    required this.primaryLabel,
    required this.primaryIcon,
    required this.onPrimary,
    required this.checking,
    this.customActionArea,
    this.secondaryLabel,
    this.onSecondary,
  });

  final Color accent;
  final IconData icon;
  final String title;
  final String message;
  final String primaryLabel;
  final IconData primaryIcon;
  final VoidCallback? onPrimary;
  final bool checking;
  final Widget? customActionArea;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: _AppControlGateState._bg,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(24, 30, 24, 24),
                  decoration: BoxDecoration(
                    color: _AppControlGateState._card,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(
                      color: accent.withValues(alpha: 0.42),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.42),
                        blurRadius: 28,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const AbacusMindLogo(size: 96, transparentMark: true),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: accent.withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(icon, size: 15, color: accent),
                            const SizedBox(width: 6),
                            const Flexible(
                              child: Text(
                                'Abacus Mind',
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: kBrandCream,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        title,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: kBrandCream,
                          fontSize: 21,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        message,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.80),
                          fontSize: 14,
                          height: 1.55,
                        ),
                      ),
                      const SizedBox(height: 24),
                      if (customActionArea != null)
                        customActionArea!
                      else
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            key: const Key('control_primary_button'),
                            style: FilledButton.styleFrom(
                              backgroundColor: accent,
                              foregroundColor: kBrandNavy,
                              disabledBackgroundColor:
                                  accent.withValues(alpha: 0.45),
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            onPressed: onPrimary,
                            icon: checking
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: kBrandNavy,
                                    ),
                                  )
                                : Icon(primaryIcon, size: 18),
                            label: Text(
                              primaryLabel,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      if (secondaryLabel != null) ...[
                        const SizedBox(height: 10),
                        TextButton(
                          key: const Key('control_secondary_button'),
                          onPressed: onSecondary,
                          child: Text(
                            secondaryLabel!,
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.78),
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
