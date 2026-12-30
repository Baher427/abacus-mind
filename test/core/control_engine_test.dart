import 'package:abacus_mind/core/control/control_config.dart';
import 'package:abacus_mind/core/control/control_controller.dart';
import 'package:abacus_mind/core/control/control_evaluator.dart';
import 'package:abacus_mind/core/control/control_storage.dart';
import 'package:abacus_mind/core/control/platform_security_bridge.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final baseTime = DateTime.utc(2026, 12, 29, 12, 0);

  group('AppControlConfig parsing', () {
    test('parses native JSON and stringified FCM payloads cleanly', () {
      final cfg = AppControlConfig.fromJson({
        'app_enabled': 'false',
        'maintenance_message': 'صيانة قصيرة',
        'min_version_code': '5',
        'latest_version_code': 8,
        'update_url': 'https://example.com/release.apk',
        'force_update_message': 'حدّث الآن',
        'optional_update_message': 'إصدار جديد',
        'offline_grace_days': '3',
        'config_version': '12',
      });
      expect(cfg.appEnabled, isFalse);
      expect(cfg.maintenanceMessage, 'صيانة قصيرة');
      expect(cfg.minVersionCode, 5);
      expect(cfg.latestVersionCode, 8);
      expect(cfg.updateUrl, 'https://example.com/release.apk');
      expect(cfg.offlineGraceDays, 3);
      expect(cfg.configVersion, 12);
    });

    test('rejects non-HTTPS update URLs and falls back safely', () {
      final cfg = AppControlConfig.fromJson({
        'update_url': 'http://evil.example.com/fake.apk',
      });
      expect(cfg.updateUrl, kDefaultUpdateUrl);
    });
  });

  group('Versioned acceptance & pull throttling', () {
    test('accepts newer or equal config_version and rejects older', () {
      final v2 = AppControlConfig.defaults();
      final current = AppControlConfig.fromJson({'config_version': 5});
      final equal = AppControlConfig.fromJson({'config_version': 5});
      final newer = AppControlConfig.fromJson({'config_version': 6});

      expect(shouldAcceptIncomingConfig(v2, current), isFalse);
      expect(shouldAcceptIncomingConfig(equal, current), isTrue);
      expect(shouldAcceptIncomingConfig(newer, current), isTrue);
    });

    test('pulls on first launch, after 5m, or on backward clock jump > 6h', () {
      expect(
        shouldPullRemoteConfig(now: baseTime, lastVerifiedAt: null),
        isTrue,
      );
      expect(
        shouldPullRemoteConfig(
          now: baseTime.add(const Duration(minutes: 4)),
          lastVerifiedAt: baseTime,
        ),
        isFalse,
      );
      expect(
        shouldPullRemoteConfig(
          now: baseTime.add(const Duration(minutes: 5)),
          lastVerifiedAt: baseTime,
        ),
        isTrue,
      );
      expect(
        shouldPullRemoteConfig(
          now: baseTime.subtract(const Duration(hours: 7)),
          lastVerifiedAt: baseTime,
        ),
        isTrue,
      );
    });
  });

  group('ControlDecision priority & 3-day offline grace', () {
    test('tampered release APK overrides every other condition', () {
      final d = evaluateControlDecision(
        config: AppControlConfig.fromJson({'app_enabled': false}),
        currentVersionCode: 1,
        signatureValid: false,
        isDebug: false,
        now: baseTime,
        lastVerifiedAt: baseTime,
        firstSeenAt: baseTime,
        lastSeenClockAt: baseTime,
        dismissedOptionalVersion: 0,
      );
      expect(d, ControlDecision.tampered);
    });

    test('debug build bypasses tamper check', () {
      final d = evaluateControlDecision(
        config: AppControlConfig.defaults(),
        currentVersionCode: 1,
        signatureValid: false,
        isDebug: true,
        now: baseTime,
        lastVerifiedAt: baseTime,
        firstSeenAt: baseTime,
        lastSeenClockAt: baseTime,
        dismissedOptionalVersion: 0,
      );
      expect(d, ControlDecision.allow);
    });

    test('maintenance > forceUpdate > offlineExpired > optionalUpdate > allow', () {
      final maint = AppControlConfig.fromJson({
        'app_enabled': false,
        'min_version_code': 10,
        'latest_version_code': 12,
      });
      expect(
        evaluateControlDecision(
          config: maint,
          currentVersionCode: 1,
          signatureValid: true,
          isDebug: false,
          now: baseTime.add(const Duration(days: 10)),
          lastVerifiedAt: baseTime,
          firstSeenAt: baseTime,
          lastSeenClockAt: baseTime,
          dismissedOptionalVersion: 0,
        ),
        ControlDecision.maintenance,
      );

      final force = AppControlConfig.fromJson({
        'app_enabled': true,
        'min_version_code': 5,
        'latest_version_code': 6,
      });
      expect(
        evaluateControlDecision(
          config: force,
          currentVersionCode: 2,
          signatureValid: true,
          isDebug: false,
          now: baseTime.add(const Duration(days: 10)),
          lastVerifiedAt: baseTime,
          firstSeenAt: baseTime,
          lastSeenClockAt: baseTime,
          dismissedOptionalVersion: 0,
        ),
        ControlDecision.forceUpdate,
      );
    });

    test('3-day offline grace allows day 2.9, blocks day 3.0 & clock rollback', () {
      final cfg = AppControlConfig.defaults();
      expect(cfg.offlineGraceDays, 3);

      expect(
        evaluateControlDecision(
          config: cfg,
          currentVersionCode: 1,
          signatureValid: true,
          isDebug: false,
          now: baseTime.add(const Duration(hours: 71)),
          lastVerifiedAt: baseTime,
          firstSeenAt: baseTime,
          lastSeenClockAt: baseTime,
          dismissedOptionalVersion: 0,
        ),
        ControlDecision.allow,
      );

      expect(
        evaluateControlDecision(
          config: cfg,
          currentVersionCode: 1,
          signatureValid: true,
          isDebug: false,
          now: baseTime.add(const Duration(days: 3)),
          lastVerifiedAt: baseTime,
          firstSeenAt: baseTime,
          lastSeenClockAt: baseTime,
          dismissedOptionalVersion: 0,
        ),
        ControlDecision.offlineExpired,
      );

      expect(
        evaluateControlDecision(
          config: cfg,
          currentVersionCode: 1,
          signatureValid: true,
          isDebug: false,
          now: baseTime.subtract(const Duration(hours: 8)),
          lastVerifiedAt: baseTime.subtract(const Duration(hours: 9)),
          firstSeenAt: baseTime.subtract(const Duration(days: 1)),
          lastSeenClockAt: baseTime,
          dismissedOptionalVersion: 0,
        ),
        ControlDecision.offlineExpired,
      );
    });

    test('optional update hides after dismissal and reappears for newer version', () {
      final cfgV2 = AppControlConfig.fromJson({'latest_version_code': 2});
      expect(
        evaluateControlDecision(
          config: cfgV2,
          currentVersionCode: 1,
          signatureValid: true,
          isDebug: false,
          now: baseTime,
          lastVerifiedAt: baseTime,
          firstSeenAt: baseTime,
          lastSeenClockAt: baseTime,
          dismissedOptionalVersion: 0,
        ),
        ControlDecision.optionalUpdate,
      );
      expect(
        evaluateControlDecision(
          config: cfgV2,
          currentVersionCode: 1,
          signatureValid: true,
          isDebug: false,
          now: baseTime,
          lastVerifiedAt: baseTime,
          firstSeenAt: baseTime,
          lastSeenClockAt: baseTime,
          dismissedOptionalVersion: 2,
        ),
        ControlDecision.allow,
      );
      final cfgV3 = AppControlConfig.fromJson({'latest_version_code': 3});
      expect(
        evaluateControlDecision(
          config: cfgV3,
          currentVersionCode: 1,
          signatureValid: true,
          isDebug: false,
          now: baseTime,
          lastVerifiedAt: baseTime,
          firstSeenAt: baseTime,
          lastSeenClockAt: baseTime,
          dismissedOptionalVersion: 2,
        ),
        ControlDecision.optionalUpdate,
      );
    });
  });

  group('AppControlController retry & unlock flow', () {
    test('offline expired unlocks immediately after successful remote check', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = await ControlStorage.create();
      var now = baseTime;
      final oldTime = baseTime.subtract(const Duration(days: 4));
      await storage.saveLastVerifiedAt(oldTime);
      await storage.ensureFirstSeenAt(oldTime);

      AppControlConfig? nextResponse;
      final ctrl = AppControlController(
        storage: storage,
        bridge: FakePlatformSecurityBridge(versionCode: 1, isDebug: true),
        fetcher: (_) async => nextResponse,
        clock: () => now,
        enableFcm: false,
      );
      await ctrl.initialize();
      expect(ctrl.decision, ControlDecision.offlineExpired);

      nextResponse = AppControlConfig.fromJson({
        'app_enabled': true,
        'min_version_code': 1,
        'latest_version_code': 1,
        'offline_grace_days': 3,
        'config_version': 2,
      });
      final ok = await ctrl.retryVerification();
      expect(ok, isTrue);
      expect(ctrl.decision, ControlDecision.allow);
      expect(storage.loadConfig().configVersion, 2);
    });
  });
}
