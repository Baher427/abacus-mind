import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../core/persistence/app_storage.dart';
import '../core/control/app_control_gate.dart';
import '../core/control/control_controller.dart';
import '../features/onboarding/first_launch_setup_screen.dart';
import '../l10n/app_localizations.dart';
import '../shared/widgets/app_scope.dart';
import '../state/app_controller.dart';
import 'app_shell_screen.dart';
import 'asset_precacher.dart';

/// Root widget wiring Material 3 theming, 4-locale l10n (`en`, `ar`, `fr`, `de`),
/// remote control gate, optional first-launch setup wizard, and asset precaching.
class AbacusMindApp extends StatefulWidget {
  const AbacusMindApp({
    super.key,
    required this.controller,
    this.controlController,
    this.enableOnboarding = false,
  });

  final AppController controller;
  final AppControlController? controlController;
  final bool enableOnboarding;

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
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_precached) {
      _precached = true;
      AssetPrecacher.precacheAll(context);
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
              child: (widget.enableOnboarding &&
                      !settings.hasCompletedOnboarding)
                  ? const FirstLaunchSetupScreen()
                  : const AppShellScreen(),
            ),
          );
        },
      ),
    );
  }
}
