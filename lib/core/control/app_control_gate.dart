import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../l10n/app_localizations.dart';
import '../../shared/widgets/soroban_logo.dart';
import '../theme/brand_palette.dart';
import 'control_controller.dart';
import 'control_evaluator.dart';

/// Dark & Warm-Gold remote-control gate enforcing release signature integrity,
/// maintenance mode, force update, 3-day offline verification, and optional update.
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
        return AlertDialog(
          backgroundColor: _card,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
            side: const BorderSide(color: Color(0x55E5B869)),
          ),
          contentPadding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const AbacusMindLogo(size: 64),
              const SizedBox(height: 14),
              Text(
                l10n.controlOptionalUpdateTitle,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFFF7E7C8),
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                widget.control.config.optionalUpdateMessage,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.82),
                  fontSize: 13.5,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  key: const Key('optional_update_now_button'),
                  style: FilledButton.styleFrom(
                    backgroundColor: _gold,
                    foregroundColor: const Color(0xFF1A140B),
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
          ),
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
          primaryLabel: control.isChecking ? l10n.controlChecking : l10n.controlRetry,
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
          primaryLabel: l10n.controlUpdateNow,
          primaryIcon: LucideIcons.download,
          onPrimary: control.openUpdateUrl,
          secondaryLabel:
              control.isChecking ? l10n.controlChecking : l10n.controlRetry,
          onSecondary: control.isChecking ? null : control.retryVerification,
          checking: control.isChecking,
        ),
      ControlDecision.offlineExpired => _BlockingControlScreen(
          key: const Key('control_offline_screen'),
          accent: _teal,
          icon: LucideIcons.wifiOff,
          title: l10n.controlOfflineTitle,
          message: l10n.controlOfflineBody,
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
                            const Text(
                              'Abacus Mind',
                              style: TextStyle(
                                color: Color(0xFFF6E7C8),
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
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
                          color: Color(0xFFF8EAD0),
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
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          key: const Key('control_primary_button'),
                          style: FilledButton.styleFrom(
                            backgroundColor: accent,
                            foregroundColor: const Color(0xFF14181E),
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
                                    color: Color(0xFF14181E),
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
