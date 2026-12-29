import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../l10n/app_localizations.dart';
import '../shared/widgets/app_scope.dart';
import '../state/app_controller.dart';
import 'app_shell_screen.dart';
import 'asset_precacher.dart';

/// Root widget wiring Material 3 theming, 4-locale l10n (`en`, `ar`, `fr`, `de`),
/// one-time raster asset precaching, [AppScope], and live badge unlock banners.
class SimpleSorobanApp extends StatefulWidget {
  const SimpleSorobanApp({super.key, required this.controller});

  final AppController controller;

  @override
  State<SimpleSorobanApp> createState() => _SimpleSorobanAppState();
}

class _SimpleSorobanAppState extends State<SimpleSorobanApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  bool _precached = false;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_handleControllerChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      AssetPrecacher.precacheAll(context);
    }
  }

  @override
  void dispose() {
    widget.controller.removeListener(_handleControllerChange);
    super.dispose();
  }

  void _handleControllerChange() {
    while (widget.controller.hasPendingBanner) {
      final badge = widget.controller.popAchievementBanner();
      if (badge == null) break;
      final ctx = _messengerKey.currentContext;
      final l10n = ctx != null ? AppLocalizations.of(ctx) : null;
      _messengerKey.currentState?.showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          content: Row(
            children: [
              const Icon(LucideIcons.trophy, color: Color(0xFFFFD54F), size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  l10n != null
                      ? l10n.badgeUnlockedBanner(badge.title)
                      : 'Badge unlocked: ${badge.title}',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: widget.controller,
      child: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final localeCode = widget.controller.settings.localeCode;
          return MaterialApp(
            title: 'Simple Soroban',
            debugShowCheckedModeBanner: false,
            scaffoldMessengerKey: _messengerKey,
            locale: Locale(localeCode),
            supportedLocales: const [
              Locale('en'),
              Locale('ar'),
              Locale('fr'),
              Locale('de'),
            ],
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            theme: widget.controller.activeTheme.toMaterialTheme(),
            builder: (context, child) {
              final mq = MediaQuery.of(context);
              final userScale = widget.controller.settings.uiTextScale;
              final combined =
                  (mq.textScaler.scale(1.0) * userScale).clamp(0.85, 1.35);
              return MediaQuery(
                data: mq.copyWith(
                  textScaler: TextScaler.linear(combined),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: const AppShellScreen(),
          );
        },
      ),
    );
  }
}
