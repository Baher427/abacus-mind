import 'package:abacus_mind/core/control/app_control_gate.dart';
import 'package:abacus_mind/core/control/control_config.dart';
import 'package:abacus_mind/core/control/control_controller.dart';
import 'package:abacus_mind/core/control/control_evaluator.dart';
import 'package:abacus_mind/core/control/control_storage.dart';
import 'package:abacus_mind/core/control/platform_security_bridge.dart';
import 'package:abacus_mind/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrapArabic(AppControlController ctrl) {
  return MaterialApp(
    locale: const Locale('ar'),
    supportedLocales: const [Locale('ar'), Locale('en')],
    localizationsDelegates: const [
      AppLocalizations.delegate,
      GlobalMaterialLocalizations.delegate,
      GlobalWidgetsLocalizations.delegate,
      GlobalCupertinoLocalizations.delegate,
    ],
    home: AppControlGate(
      control: ctrl,
      child: const Scaffold(body: Text('HOME_CONTENT')),
    ),
  );
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('renders maintenance screen in RTL Arabic with retry', (tester) async {
    final storage = await ControlStorage.create();
    final ctrl = AppControlController(
      storage: storage,
      bridge: FakePlatformSecurityBridge(),
      fetcher: (_) async => null,
      enableFcm: false,
    );
    await ctrl.initialize();
    await ctrl.applyIncomingConfig(
      AppControlConfig.fromJson({
        'app_enabled': false,
        'maintenance_message': 'صيانة مجدولة لمدة 10 دقائق',
        'config_version': 2,
      }),
    );

    await tester.pumpWidget(_wrapArabic(ctrl));
    await tester.pump();

    expect(find.byKey(const Key('control_maintenance_screen')), findsOneWidget);
    expect(find.text('صيانة مجدولة لمدة 10 دقائق'), findsOneWidget);
    expect(find.text('HOME_CONTENT'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders force update screen and opens update URL', (tester) async {
    final storage = await ControlStorage.create();
    final bridge = FakePlatformSecurityBridge(versionCode: 1);
    final ctrl = AppControlController(
      storage: storage,
      bridge: bridge,
      fetcher: (_) async => null,
      enableFcm: false,
    );
    await ctrl.initialize();
    await ctrl.applyIncomingConfig(
      AppControlConfig.fromJson({
        'app_enabled': true,
        'min_version_code': 3,
        'latest_version_code': 3,
        'update_url': 'https://github.com/Baher427/abacus-mind/releases/latest',
        'config_version': 3,
      }),
    );

    await tester.pumpWidget(_wrapArabic(ctrl));
    await tester.pump();

    expect(find.byKey(const Key('control_force_update_screen')), findsOneWidget);
    await tester.tap(find.byKey(const Key('control_primary_button')));
    await tester.pump();
    expect(
      bridge.lastOpenedUrl,
      'https://github.com/Baher427/abacus-mind/releases/latest',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders 10-day offline screen and unlocks on retry', (tester) async {
    final storage = await ControlStorage.create();
    final now = DateTime.utc(2026, 12, 29, 12);
    final elevenDaysAgo = now.subtract(const Duration(days: 11));
    await storage.saveLastVerifiedAt(elevenDaysAgo);
    await storage.ensureFirstSeenAt(elevenDaysAgo);

    AppControlConfig? response;
    final ctrl = AppControlController(
      storage: storage,
      bridge: FakePlatformSecurityBridge(versionCode: 1),
      fetcher: (_) async => response,
      clock: () => now,
      enableFcm: false,
    );
    await ctrl.initialize();

    await tester.pumpWidget(_wrapArabic(ctrl));
    await tester.pump();
    expect(find.byKey(const Key('control_offline_screen')), findsOneWidget);

    response = AppControlConfig.fromJson({'config_version': 1});
    await tester.tap(find.byKey(const Key('control_primary_button')));
    await tester.pumpAndSettle();

    expect(ctrl.decision, ControlDecision.allow);
    expect(find.text('HOME_CONTENT'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows optional update dialog and persists Later choice', (tester) async {
    final storage = await ControlStorage.create();
    final ctrl = AppControlController(
      storage: storage,
      bridge: FakePlatformSecurityBridge(versionCode: 1),
      fetcher: (_) async => null,
      enableFcm: false,
    );
    await ctrl.initialize();
    await ctrl.applyIncomingConfig(
      AppControlConfig.fromJson({
        'latest_version_code': 4,
        'config_version': 4,
      }),
    );

    await tester.pumpWidget(_wrapArabic(ctrl));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('optional_update_later_button')), findsOneWidget);
    await tester.tap(find.byKey(const Key('optional_update_later_button')));
    await tester.pumpAndSettle();

    expect(storage.loadDismissedOptionalVersion(), 4);
    expect(ctrl.decision, ControlDecision.allow);
    expect(find.text('HOME_CONTENT'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders tampered warning screen on invalid release signature', (tester) async {
    final storage = await ControlStorage.create();
    final ctrl = AppControlController(
      storage: storage,
      bridge: FakePlatformSecurityBridge(
        versionCode: 1,
        signatureValid: false,
        isDebug: false,
      ),
      fetcher: (_) async => null,
      enableFcm: false,
    );
    await ctrl.initialize();

    await tester.pumpWidget(_wrapArabic(ctrl));
    await tester.pump();

    expect(find.byKey(const Key('control_tampered_screen')), findsOneWidget);
    expect(find.text('HOME_CONTENT'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
