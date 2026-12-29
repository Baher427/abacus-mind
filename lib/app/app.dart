import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../core/control/app_control_gate.dart';
import '../core/control/control_controller.dart';
import '../core/persistence/app_storage.dart';
import '../l10n/app_localizations.dart';
import '../shared/widgets/app_scope.dart';
import '../state/app_controller.dart';
import 'app_shell_screen.dart';
import 'asset_precacher.dart';

/// Root widget wiring Material 3 theming, 4-locale l10n (`en`, `ar`, `fr`, `de`),
/// remote control gate, one-time raster asset precaching, [AppScope], and live
/// badge unlock banners.
class AbacusMindApp extends StatefulWidget {
  const AbacusMindApp({
    super.key,
    required this.controller,
    this.controlController,
  });

  final AppController controller;
  final AppControlController? controlController;

  @override
  State<AbacusMindApp> createState() => _AbacusMindAppState();
}

class _AbacusMindAppState extends State<AbacusMindApp> {
  final _messengerKey = GlobalKey<ScaffoldMessengerState>();
  late final AppControlController _fallbackControl =
      AppControlController.bypassed();
  bool _precached = false;

  AppControlController get _control =>
      widget.controlController ?? _fallbackControl;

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

  ThemeData _buildGlobalTheme(
    Brightness brightness,
    Color seed,
    String localeCode,
  ) {
    final isDark = brightness == Brightness.dark;
    final cs = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Roboto',
      brightness: brightness,
      colorScheme: cs,
      scaffoldBackgroundColor:
          isDark ? const Color(0xFF101318) : const Color(0xFFF6F7FA),
      cardTheme: CardThemeData(
        color: isDark ? const Color(0xFF181C24) : Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: cs.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.6),
          ),
        ),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: cs.onSurface,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      controller: widget.controller,
      child: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final settings = widget.controller.settings;
          final localeCode = settings.localeCode;
          final accent = Color(settings.appAccentColorValue);
          final themeMode = switch (settings.appThemeMode) {
            AppThemeMode.system => ThemeMode.system,
            AppThemeMode.light => ThemeMode.light,
            AppThemeMode.dark => ThemeMode.dark,
          };
          return MaterialApp(
            title: 'Abacus Mind',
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
            theme: _buildGlobalTheme(Brightness.light, accent, localeCode),
            darkTheme: _buildGlobalTheme(Brightness.dark, accent, localeCode),
            themeMode: themeMode,
            builder: (context, child) {
              final mq = MediaQuery.of(context);
              final userScale = settings.uiTextScale;
              final combined =
                  (mq.textScaler.scale(1.0) * userScale).clamp(0.85, 1.35);
              return MediaQuery(
                data: mq.copyWith(
                  textScaler: TextScaler.linear(combined),
                ),
                child: child ?? const SizedBox.shrink(),
              );
            },
            home: AppControlGate(
              control: _control,
              child: const AppShellScreen(),
            ),
          );
        },
      ),
    );
  }
}
