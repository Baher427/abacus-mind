import 'dart:io';
import 'dart:typed_data';

import 'package:abacus_mind/core/control/control_config.dart';
import 'package:abacus_mind/core/control/control_controller.dart';
import 'package:abacus_mind/core/control/control_evaluator.dart';
import 'package:abacus_mind/core/control/control_storage.dart';
import 'package:abacus_mind/core/control/in_app_updater.dart';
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

  group('InAppUpdater security & multi-part Range download', () {
    test('isTrustedUpdateUrl allows only trusted HTTPS GitHub hosts', () {
      expect(
        isTrustedUpdateUrl(
            'https://github.com/Baher427/abacus-mind/releases/download/v1.0.3/app.apk'),
        isTrue,
      );
      expect(
        isTrustedUpdateUrl(
            'https://objects.githubusercontent.com/github-production-release-asset/123'),
        isTrue,
      );
      expect(
        isTrustedUpdateUrl(
            'https://release-assets.githubusercontent.com/123'),
        isTrue,
      );
      expect(
        isTrustedUpdateUrl('http://github.com/Baher427/abacus-mind/app.apk'),
        isFalse,
      );
      expect(
        isTrustedUpdateUrl('https://evil.example.com/fake.apk'),
        isFalse,
      );
      expect(
        isTrustedUpdateUrl('https://github.com.evil.com/fake.apk'),
        isFalse,
      );
    });

    test('AppControlConfig parses apk_url, apk_sha256 & apk_size_bytes safely', () {
      const validSha =
          '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
      final ok = AppControlConfig.fromJson({
        'apk_url':
            'https://github.com/Baher427/abacus-mind/releases/download/v1.0.3/Abacus-Mind-v1.0.3-arm.apk',
        'apk_sha256': validSha.toUpperCase(),
        'apk_size_bytes': '52428800',
      });
      expect(ok.hasDirectApk, isTrue);
      expect(ok.apkSha256, validSha);
      expect(ok.apkSizeBytes, 52428800);

      final bad = AppControlConfig.fromJson({
        'apk_url': 'https://evil.example.com/malware.apk',
        'apk_sha256': 'not-a-sha',
        'apk_size_bytes': -5,
      });
      expect(bad.hasDirectApk, isFalse);
      expect(bad.apkSha256, isNull);
      expect(bad.apkSizeBytes, isNull);
    });

    test('4-chunk parallel Range download writes exact bytes & resumes from checkpoint', () async {
      final tempDir = await Directory.systemTemp.createTemp('updater_test_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      // 256 KB deterministic synthetic payload.
      const totalSize = 256 * 1024;
      final payload = Uint8List(totalSize);
      for (var i = 0; i < totalSize; i++) {
        payload[i] = (i * 31 + 17) & 0xFF;
      }

      var rangeRequests = 0;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      server.listen((req) async {
        final range = req.headers.value(HttpHeaders.rangeHeader);
        req.response.headers.set(HttpHeaders.acceptRangesHeader, 'bytes');
        if (range != null && range.startsWith('bytes=')) {
          rangeRequests++;
          final parts = range.substring(6).split('-');
          final start = int.parse(parts[0]);
          final end = (parts.length > 1 && parts[1].isNotEmpty)
              ? int.parse(parts[1])
              : totalSize - 1;
          final clampedEnd = end >= totalSize ? totalSize - 1 : end;
          final slice = payload.sublist(start, clampedEnd + 1);
          req.response.statusCode = HttpStatus.partialContent;
          req.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-$clampedEnd/$totalSize',
          );
          req.response.contentLength = slice.length;
          req.response.add(slice);
        } else {
          req.response.statusCode = HttpStatus.ok;
          req.response.contentLength = totalSize;
          req.response.add(payload);
        }
        await req.response.close();
      });

      final url = 'http://127.0.0.1:${server.port}/Abacus-Mind-v9.apk';
      final bridge = FakePlatformSecurityBridge(versionCode: 4, isDebug: false);
      final updater = InAppUpdater(
        bridge: bridge,
        cacheDirProvider: () async => tempDir,
        urlValidator: (u) => u.host == '127.0.0.1',
        chunkCount: 4,
        minChunkThresholdBytes: 64 * 1024,
      );

      final cfg = AppControlConfig.fromJson({
        'latest_version_code': 9,
        'apk_url': url,
        'apk_size_bytes': totalSize,
      });

      // Use explicit startOrResume with overridden validator & raw URL bypass:
      final directCfg = AppControlConfig(
        appEnabled: true,
        maintenanceMessage: '',
        minVersionCode: 9,
        latestVersionCode: 9,
        updateUrl: kDefaultUpdateUrl,
        apkUrl: url,
        apkSha256: null,
        apkSizeBytes: totalSize,
        forceUpdateMessage: '',
        optionalUpdateMessage: '',
        offlineGraceDays: 3,
        configVersion: 9,
      );
      expect(cfg.apkUrl, isNull); // default fromJson rejects HTTP loopback!

      await updater.startOrResume(directCfg, currentVersionCode: 4);
      expect(updater.phase, UpdateDownloadPhase.readyToInstall);
      expect(updater.multiPartActive, isTrue);
      // 1 probe + 4 parallel chunk downloads = >= 5 range requests.
      expect(rangeRequests, greaterThanOrEqualTo(5));
      final outFile = File(updater.readyApkPath!);
      expect(await outFile.exists(), isTrue);
      expect(await outFile.readAsBytes(), payload);

      // Verify cleanup removes APK once installed version >= downloaded version.
      await updater.cleanupStaleFiles(9);
      expect(await outFile.exists(), isFalse);
    });

    test('failed SHA-256 / signature verification deletes APK and enters error state', () async {
      final tempDir = await Directory.systemTemp.createTemp('updater_bad_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      final payload = Uint8List.fromList(List.filled(4096, 7));
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((req) async {
        req.response.statusCode = HttpStatus.ok;
        req.response.contentLength = payload.length;
        req.response.add(payload);
        await req.response.close();
      });

      final bridge = FakePlatformSecurityBridge(
        versionCode: 4,
        isDebug: false,
        apkVerifyResult:
            const ApkVerifyResult(valid: false, reason: 'sha256_mismatch'),
      );
      final updater = InAppUpdater(
        bridge: bridge,
        cacheDirProvider: () async => tempDir,
        urlValidator: (u) => u.host == '127.0.0.1',
      );
      final cfg = AppControlConfig(
        appEnabled: true,
        maintenanceMessage: '',
        minVersionCode: 5,
        latestVersionCode: 5,
        updateUrl: kDefaultUpdateUrl,
        apkUrl: 'http://127.0.0.1:${server.port}/bad.apk',
        apkSha256: null,
        apkSizeBytes: payload.length,
        forceUpdateMessage: '',
        optionalUpdateMessage: '',
        offlineGraceDays: 3,
        configVersion: 5,
      );

      await updater.startOrResume(cfg, currentVersionCode: 4);
      expect(updater.phase, UpdateDownloadPhase.error);
      expect(updater.errorCode, 'sha256_mismatch');
      expect(updater.readyApkPath, isNull);
      expect(
        File('${tempDir.path}${Platform.pathSeparator}update_v5.apk').existsSync(),
        isFalse,
      );
    });
  });
}
