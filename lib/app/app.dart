import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import '../core/persistence/app_storage.dart';
import '../core/control/app_control_gate.dart';
import '../core/control/control_controller.dart';
import '../core/theme/brand_palette.dart';
import '../features/onboarding/first_launch_setup_screen.dart';
import '../l10n/app_localizations.dart';
import '../shared/widgets/app_scope.dart';
import '../state/app_controller.dart';
import 'app_route_observer.dart';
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
    final ColorScheme cs;
    if (seed.toARGB32() == 0xFF141A28) {
      cs = isDark
          ? const ColorScheme.dark(
              primary: kBrandGold,
              onPrimary: kBrandNavy,
              primaryContainer: kBrandNavyElevated,
              onPrimaryContainer: Color(0xFFFBE7BA),
              secondary: kBrandTeal,
              onSecondary: Color(0xFF07241F),
              secondaryContainer: Color(0xFF153833),
              onSecondaryContainer: Color(0xFFA8ECE0),
              tertiary: kBrandCream,
              onTertiary: kBrandNavy,
              surface: kBrandNavy,
              onSurface: kBrandCream,
              surfaceContainerHighest: kBrandNavyElevated,
              outlineVariant: kBrandNavyOutline,
            )
          : const ColorScheme.light(
              primary: kBrandNavy,
              onPrimary: Colors.white,
              primaryContainer: Color(0xFFE4E7EF),
              onPrimaryContainer: kBrandNavy,
              secondary: kBrandTealDeep,
              onSecondary: Colors.white,
              secondaryContainer: Color(0xFFD6F2EC),
              onSecondaryContainer: Color(0xFF0C4A3F),
              tertiary: kBrandGoldDeep,
              onTertiary: Colors.white,
              tertiaryContainer: Color(0xFFFAF0D7),
              onTertiaryContainer: Color(0xFF4D3200),
              surface: Colors.white,
              onSurface: kBrandNavy,
              surfaceContainerHighest: kBrandSurfaceHighestLight,
              outlineVariant: kBrandBorderLight,
            );
    } else {
      cs = ColorScheme.fromSeed(seedColor: seed, brightness: brightness);
    }
    final outlineSide = BorderSide(
      color: cs.outlineVariant.withValues(alpha: isDark ? 0.55 : 0.8),
    );
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Roboto',
      brightness: brightness,
      colorScheme: cs,
      scaffoldBackgroundColor:
          isDark ? const Color(0xFF101622) : kBrandIvory,
      cardTheme: CardThemeData(
        color: isDark ? kBrandNavySurface : Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(
            color: cs.outlineVariant.withValues(alpha: isDark ? 0.35 : 0.6),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: isDark ? kBrandNavy : Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: isDark
            ? kBrandGold.withValues(alpha: 0.22)
            : kBrandNavy.withValues(alpha: 0.12),
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        foregroundColor: cs.onSurface,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor:
            cs.surfaceContainerHighest.withValues(alpha: isDark ? 0.35 : 0.45),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: outlineSide,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: outlineSide,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: cs.primary, width: 1.6),
        ),
      ),
      dropdownMenuTheme: DropdownMenuThemeData(
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: cs.surfaceContainerHighest
              .withValues(alpha: isDark ? 0.35 : 0.45),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: outlineSide,
          ),
        ),
        menuStyle: MenuStyle(
          shape: WidgetStatePropertyAll(
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(0, 46),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          side: BorderSide(color: cs.outlineVariant),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          selectedBackgroundColor: cs.primaryContainer,
          selectedForegroundColor: cs.onPrimaryContainer,
          side: BorderSide(color: cs.outlineVariant),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 13,
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        side: BorderSide(
          color: cs.outlineVariant.withValues(alpha: isDark ? 0.55 : 0.75),
        ),
        selectedColor: cs.primaryContainer,
        labelStyle: TextStyle(
          color: cs.onSurface,
          fontWeight: FontWeight.w700,
          fontSize: 12.5,
        ),
        secondaryLabelStyle: TextStyle(
          color: cs.onPrimaryContainer,
          fontWeight: FontWeight.w800,
          fontSize: 12.5,
        ),
      ),
      sliderTheme: SliderThemeData(
        trackHeight: 6,
        activeTrackColor: cs.primary,
        inactiveTrackColor: cs.surfaceContainerHighest,
        thumbColor: cs.primary,
        overlayColor: cs.primary.withValues(alpha: 0.14),
        thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
        overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return cs.onSurface.withValues(alpha: 0.38);
          }
          if (states.contains(WidgetState.selected)) return cs.onPrimary;
          return cs.outline;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.disabled)) {
            return cs.surfaceContainerHighest.withValues(alpha: 0.5);
          }
          if (states.contains(WidgetState.selected)) return cs.primary;
          return cs.surfaceContainerHighest;
        }),
      ),
      dialogTheme: DialogThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
        ),
      ),
      bottomSheetTheme: const BottomSheetThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        showDragHandle: true,
      ),
      listTileTheme: ListTileThemeData(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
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
            navigatorObservers: [appRouteObserver],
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
                  (mq.textScaler.scale(1.0) * userScale).clamp(0.80, 1.35);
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
