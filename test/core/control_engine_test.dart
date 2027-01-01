import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:abacus_mind/core/control/app_control_gate.dart';
import 'package:abacus_mind/core/control/control_config.dart';
import 'package:abacus_mind/core/control/control_controller.dart';
import 'package:abacus_mind/core/control/control_evaluator.dart';
import 'package:abacus_mind/core/control/control_storage.dart';
import 'package:abacus_mind/core/control/in_app_updater.dart';
import 'package:abacus_mind/core/control/platform_security_bridge.dart';
import 'package:abacus_mind/core/control/streamed_sha256.dart';
import 'package:abacus_mind/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RealHttpOverrides extends HttpOverrides {}

Future<T> _withRealHttp<T>(Future<T> Function() action) =>
    HttpOverrides.runWithHttpOverrides(action, _RealHttpOverrides());

Uint8List _makeSyntheticApkPayload(int size) {
  final data = Uint8List(size);
  data[0] = 0x50; // 'P'
  data[1] = 0x4B; // 'K'
  data[2] = 0x03;
  data[3] = 0x04;
  for (var i = 4; i < size; i++) {
    data[i] = (i * 31 + 17) & 0xFF;
  }
  return data;
}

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
        'offline_grace_days': '10',
        'config_version': '12',
      });
      expect(cfg.appEnabled, isFalse);
      expect(cfg.maintenanceMessage, 'صيانة قصيرة');
      expect(cfg.minVersionCode, 5);
      expect(cfg.latestVersionCode, 8);
      expect(cfg.updateUrl, 'https://example.com/release.apk');
      expect(cfg.offlineGraceDays, 10);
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

  group('ControlDecision priority & 10-day offline grace', () {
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

    test('10-day offline grace allows day 9.9, blocks day 10.0 & clock rollback', () {
      final cfg = AppControlConfig.defaults();
      expect(cfg.offlineGraceDays, 10);

      expect(
        evaluateControlDecision(
          config: cfg,
          currentVersionCode: 1,
          signatureValid: true,
          isDebug: false,
          now: baseTime.add(const Duration(days: 9, hours: 23)),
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
          now: baseTime.add(const Duration(days: 10)),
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
      final oldTime = baseTime.subtract(const Duration(days: 11));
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
        'offline_grace_days': 10,
        'config_version': 2,
      });
      final ok = await ctrl.retryVerification();
      expect(ok, isTrue);
      expect(ctrl.decision, ControlDecision.allow);
      expect(storage.loadConfig().configVersion, 2);
    });
  });

  group('Streamed SHA-256 verifier (FIPS 180-4 / Isolate.run)', () {
    test('matches official SHA-256 test vectors', () {
      String hashStr(String s) {
        final sink = Sha256Sink()..add(utf8.encode(s));
        return sink.digestHex();
      }

      expect(
        hashStr(''),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
      expect(
        hashStr('abc'),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
      expect(
        hashStr('abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq'),
        '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1',
      );
    });

    test('streams multi-chunk binary file in Isolate and normalizes case/whitespace', () async {
      final tempDir = await Directory.systemTemp.createTemp('sha_stream_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      final payload = _makeSyntheticApkPayload(200 * 1024 + 13);
      final file = File('${tempDir.path}${Platform.pathSeparator}sample.apk');
      await file.writeAsBytes(payload, flush: true);

      final expected = (Sha256Sink()..add(payload)).digestHex();
      final ok = await verifyFileSha256Streamed(
        filePath: file.path,
        expectedSha256: '  ${expected.toUpperCase()}\n',
      );
      expect(ok.matches, isTrue);
      expect(ok.actualSha256, expected);
      expect(await hasZipApkMagicBytes(file.path), isTrue);

      final bad = await verifyFileSha256Streamed(
        filePath: file.path,
        expectedSha256: '0' * 64,
      );
      expect(bad.matches, isFalse);
      expect(bad.actualSha256, expected);
    });
  });

  group('InAppUpdater security, redirects, 206 resume & 200 reset', () {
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

    test('re-resolves canonical 302 redirect & resumes via 206 without corrupting SHA-256', () => _withRealHttp(() async {
      final tempDir = await Directory.systemTemp.createTemp('updater_resume_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      const totalSize = 180 * 1024;
      const splitOffset = 70 * 1024;
      final payload = _makeSyntheticApkPayload(totalSize);
      final expectedSha = (Sha256Sink()..add(payload)).digestHex();

      var redirectCount = 0;
      var resumeRangeSeen = '';
      var signedUrl1Calls = 0;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));

      server.listen((req) async {
        final path = req.uri.path;
        if (path == '/releases/download/v9/app.apk') {
          redirectCount++;
          req.response.statusCode = HttpStatus.found;
          req.response.headers.set(
            HttpHeaders.locationHeader,
            '/cdn/signed-$redirectCount',
          );
          await req.response.close();
          return;
        }
        if (path == '/cdn/signed-1') {
          signedUrl1Calls++;
          if (signedUrl1Calls > 1) {
            // Simulate expired signed URL if caller reused it!
            req.response.statusCode = HttpStatus.forbidden;
            await req.response.close();
            return;
          }
          // Return first splitOffset bytes and simulate truncated transfer.
          req.response.statusCode = HttpStatus.ok;
          req.response.headers.set(
            HttpHeaders.contentTypeHeader,
            'application/vnd.android.package-archive',
          );
          req.response.contentLength = splitOffset;
          req.response.add(payload.sublist(0, splitOffset));
          await req.response.flush();
          await req.response.close();
          return;
        }
        if (path == '/cdn/signed-2') {
          final range = req.headers.value(HttpHeaders.rangeHeader) ?? '';
          resumeRangeSeen = range;
          final start = int.parse(range.replaceFirst('bytes=', '').split('-').first);
          final slice = payload.sublist(start);
          req.response.statusCode = HttpStatus.partialContent;
          req.response.headers.set(
            HttpHeaders.contentTypeHeader,
            'application/octet-stream',
          );
          req.response.headers.set(
            HttpHeaders.contentRangeHeader,
            'bytes $start-${totalSize - 1}/$totalSize',
          );
          req.response.contentLength = slice.length;
          req.response.add(slice);
          await req.response.close();
          return;
        }
        req.response.statusCode = HttpStatus.notFound;
        await req.response.close();
      });

      final url = 'http://127.0.0.1:${server.port}/releases/download/v9/app.apk';
      final bridge = FakePlatformSecurityBridge(versionCode: 4, isDebug: false);
      final updater = InAppUpdater(
        bridge: bridge,
        cacheDirProvider: () async => tempDir,
        urlValidator: (u) => u.host == '127.0.0.1',
      );
      final cfg = AppControlConfig(
        appEnabled: true,
        maintenanceMessage: '',
        minVersionCode: 9,
        latestVersionCode: 9,
        updateUrl: kDefaultUpdateUrl,
        apkUrl: url,
        apkSha256: expectedSha.toUpperCase(),
        apkSizeBytes: totalSize,
        forceUpdateMessage: '',
        optionalUpdateMessage: '',
        offlineGraceDays: 10,
        configVersion: 9,
      );

      // Attempt 1 drops after splitOffset bytes -> .part MUST be preserved!
      await updater.startOrResume(cfg, currentVersionCode: 4);
      expect(updater.phase, UpdateDownloadPhase.error);
      final partFile = File('${tempDir.path}${Platform.pathSeparator}update_v9.apk.part');
      expect(await partFile.exists(), isTrue);
      expect(await partFile.length(), splitOffset);

      // Attempt 2 re-resolves canonical URL -> signed-2 -> 206 resume from exact offset.
      await updater.startOrResume(cfg, currentVersionCode: 4);
      expect(redirectCount, 2);
      expect(resumeRangeSeen, 'bytes=$splitOffset-');
      expect(updater.phase, UpdateDownloadPhase.readyToInstall);
      final outFile = File(updater.readyApkPath!);
      expect(await outFile.readAsBytes(), payload);

      await updater.cleanupStaleFiles(9);
      expect(await outFile.exists(), isFalse);
    }));

    test('truncates partial file cleanly when server responds 200 OK instead of 206', () => _withRealHttp(() async {
      final tempDir = await Directory.systemTemp.createTemp('updater_200reset_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      const totalSize = 64 * 1024;
      final payload = _makeSyntheticApkPayload(totalSize);
      final expectedSha = (Sha256Sink()..add(payload)).digestHex();

      // Seed a partial valid-magic file (16 KB) pretending download paused earlier.
      final partFile = File('${tempDir.path}${Platform.pathSeparator}update_v7.apk.part');
      await partFile.writeAsBytes(payload.sublist(0, 16 * 1024), flush: true);

      var rangeHeaderSent = false;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((req) async {
        if (req.headers.value(HttpHeaders.rangeHeader) != null) {
          rangeHeaderSent = true;
        }
        // Ignore Range and return full 200 OK.
        req.response.statusCode = HttpStatus.ok;
        req.response.headers.set(
          HttpHeaders.contentTypeHeader,
          'application/octet-stream',
        );
        req.response.contentLength = totalSize;
        req.response.add(payload);
        await req.response.close();
      });

      final updater = InAppUpdater(
        bridge: FakePlatformSecurityBridge(versionCode: 4, isDebug: false),
        cacheDirProvider: () async => tempDir,
        urlValidator: (u) => u.host == '127.0.0.1',
      );
      final cfg = AppControlConfig(
        appEnabled: true,
        maintenanceMessage: '',
        minVersionCode: 7,
        latestVersionCode: 7,
        updateUrl: kDefaultUpdateUrl,
        apkUrl: 'http://127.0.0.1:${server.port}/full.apk',
        apkSha256: expectedSha,
        apkSizeBytes: totalSize,
        forceUpdateMessage: '',
        optionalUpdateMessage: '',
        offlineGraceDays: 10,
        configVersion: 7,
      );

      await updater.startOrResume(cfg, currentVersionCode: 4);
      expect(rangeHeaderSent, isTrue);
      expect(updater.phase, UpdateDownloadPhase.readyToInstall);
      final outFile = File(updater.readyApkPath!);
      expect(await outFile.length(), totalSize);
      expect(await outFile.readAsBytes(), payload);
    }));

    test('rejects HTML Content-Type and non-PK magic payloads immediately', () => _withRealHttp(() async {
      final tempDir = await Directory.systemTemp.createTemp('updater_invalid_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      var serveHtml = true;
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((req) async {
        req.response.statusCode = HttpStatus.ok;
        if (serveHtml) {
          req.response.headers.set(HttpHeaders.contentTypeHeader, 'text/html; charset=utf-8');
          req.response.write('<html>error</html>');
        } else {
          req.response.headers.set(HttpHeaders.contentTypeHeader, 'application/octet-stream');
          req.response.add(Uint8List.fromList(List.filled(2048, 0x41)));
        }
        await req.response.close();
      });

      final updater = InAppUpdater(
        bridge: FakePlatformSecurityBridge(versionCode: 4, isDebug: false),
        cacheDirProvider: () async => tempDir,
        urlValidator: (u) => u.host == '127.0.0.1',
      );
      final cfg = AppControlConfig(
        appEnabled: true,
        maintenanceMessage: '',
        minVersionCode: 8,
        latestVersionCode: 8,
        updateUrl: kDefaultUpdateUrl,
        apkUrl: 'http://127.0.0.1:${server.port}/bad',
        apkSha256: null,
        apkSizeBytes: null,
        forceUpdateMessage: '',
        optionalUpdateMessage: '',
        offlineGraceDays: 10,
        configVersion: 8,
      );

      await updater.startOrResume(cfg, currentVersionCode: 4);
      expect(updater.phase, UpdateDownloadPhase.error);
      expect(updater.errorCode, 'invalid_server_file');

      serveHtml = false;
      await updater.startOrResume(cfg, currentVersionCode: 4);
      expect(updater.phase, UpdateDownloadPhase.error);
      expect(updater.errorCode, 'invalid_server_file');
      expect(
        File('${tempDir.path}${Platform.pathSeparator}update_v8.apk.part').existsSync(),
        isFalse,
      );
    }));

    test('failed SHA-256 verification deletes APK and enters error state', () => _withRealHttp(() async {
      final tempDir = await Directory.systemTemp.createTemp('updater_bad_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      final payload = _makeSyntheticApkPayload(4096);
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(() => server.close(force: true));
      server.listen((req) async {
        req.response.statusCode = HttpStatus.ok;
        req.response.headers.set(
          HttpHeaders.contentTypeHeader,
          'application/vnd.android.package-archive',
        );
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
        offlineGraceDays: 10,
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
    }));
  });

  group('Native background state recovery', () {
    test('re-attaches to downloading/paused/readyToInstall without resetting or duplicating', () async {
      final sha = 'a' * 64;
      final cfg = AppControlConfig(
        appEnabled: true,
        maintenanceMessage: '',
        minVersionCode: 10,
        latestVersionCode: 10,
        updateUrl: kDefaultUpdateUrl,
        apkUrl:
            'https://github.com/Baher427/abacus-mind/releases/download/v1.0.5/app.apk',
        apkSha256: sha,
        apkSizeBytes: 50000000,
        forceUpdateMessage: 'تحديث إجباري',
        optionalUpdateMessage: '',
        offlineGraceDays: 10,
        configVersion: 10,
      );

      final bridge = FakePlatformSecurityBridge(
        versionCode: 5,
        supportsNativeBackgroundUpdater: true,
        backgroundSnapshot: BackgroundUpdateSnapshot(
          phase: 'downloading',
          targetVersion: 10,
          apkUrl: cfg.apkUrl!,
          expectedSha256: sha,
          downloadedBytes: 25000000,
          totalBytes: 50000000,
          bytesPerSecond: 1500000,
        ),
      );
      addTearDown(bridge.dispose);

      final updater = InAppUpdater(bridge: bridge);
      addTearDown(updater.dispose);

      await updater.syncState(cfg, currentVersionCode: 5);
      expect(updater.phase, UpdateDownloadPhase.downloading);
      expect(updater.downloadedBytes, 25000000);
      expect(updater.percent, closeTo(0.5, 0.001));

      // Calling startOrResume while already downloading must NOT spawn duplicate task.
      await updater.startOrResume(cfg, currentVersionCode: 5);
      expect(bridge.startBackgroundCalls, 0);

      // Pause event preserves exact progress.
      bridge.emitBackgroundEvent(
        BackgroundUpdateSnapshot(
          phase: 'paused',
          targetVersion: 10,
          apkUrl: cfg.apkUrl!,
          expectedSha256: sha,
          downloadedBytes: 27000000,
          totalBytes: 50000000,
          bytesPerSecond: 0,
        ),
      );
      await pumpEventQueue();
      expect(updater.phase, UpdateDownloadPhase.paused);
      expect(updater.downloadedBytes, 27000000);

      // Completion in background transitions immediately to readyToInstall.
      bridge.emitBackgroundEvent(
        BackgroundUpdateSnapshot(
          phase: 'readyToInstall',
          targetVersion: 10,
          apkUrl: cfg.apkUrl!,
          expectedSha256: sha,
          downloadedBytes: 50000000,
          totalBytes: 50000000,
          bytesPerSecond: 0,
          filePath: '/data/cache/updates/update_v10.apk',
          verifiedSha256: sha,
        ),
      );
      await pumpEventQueue();
      expect(updater.phase, UpdateDownloadPhase.readyToInstall);
      expect(updater.readyApkPath, '/data/cache/updates/update_v10.apk');
    });
  });

  group('Forced Update UI cleanup & responsiveness', () {
    testWidgets('error state renders single retry button and zero overflow at 320x568 with 1.5x text scale', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final storage = await ControlStorage.create();
      final sha = 'b' * 64;
      final forceCfg = AppControlConfig(
        appEnabled: true,
        maintenanceMessage: '',
        minVersionCode: 10,
        latestVersionCode: 10,
        updateUrl: kDefaultUpdateUrl,
        apkUrl:
            'https://github.com/Baher427/abacus-mind/releases/download/v1.0.5/app.apk',
        apkSha256: sha,
        apkSizeBytes: 50000000,
        forceUpdateMessage: 'يتوفر تحديث إجباري جديد.',
        optionalUpdateMessage: '',
        offlineGraceDays: 10,
        configVersion: 10,
      );
      await storage.saveConfig(forceCfg);
      await storage.saveLastVerifiedAt(baseTime);

      final bridge = FakePlatformSecurityBridge(
        versionCode: 5,
        isDebug: true,
        supportsNativeBackgroundUpdater: true,
        backgroundSnapshot: BackgroundUpdateSnapshot(
          phase: 'error',
          targetVersion: 10,
          apkUrl: forceCfg.apkUrl!,
          expectedSha256: sha,
          downloadedBytes: 0,
          totalBytes: 50000000,
          bytesPerSecond: 0,
          errorCode: 'sha256_mismatch',
        ),
      );
      addTearDown(bridge.dispose);

      final ctrl = AppControlController(
        storage: storage,
        bridge: bridge,
        fetcher: (_) async => forceCfg,
        clock: () => baseTime,
        enableFcm: false,
      );
      await ctrl.initialize();
      await tester.binding.setSurfaceSize(const Size(320, 568));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 568),
              textScaler: TextScaler.linear(1.5),
            ),
            child: AppControlGate(
              control: ctrl,
              child: const Scaffold(body: Text('HOME')),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Single retry button only — duplicate bottom secondary button removed.
      expect(find.byKey(const Key('inapp_update_retry_btn')), findsOneWidget);
      expect(find.byKey(const Key('control_secondary_button')), findsNothing);
      expect(find.byKey(const Key('inapp_update_fallback_btn')), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Verify state-driven transitions render cleanly with zero overflow.
      for (final snap in [
        BackgroundUpdateSnapshot(
          phase: 'downloading',
          targetVersion: 10,
          apkUrl: forceCfg.apkUrl!,
          expectedSha256: sha,
          downloadedBytes: 20000000,
          totalBytes: 50000000,
          bytesPerSecond: 1200000,
        ),
        BackgroundUpdateSnapshot(
          phase: 'paused',
          targetVersion: 10,
          apkUrl: forceCfg.apkUrl!,
          expectedSha256: sha,
          downloadedBytes: 20000000,
          totalBytes: 50000000,
          bytesPerSecond: 0,
        ),
        BackgroundUpdateSnapshot(
          phase: 'verifying',
          targetVersion: 10,
          apkUrl: forceCfg.apkUrl!,
          expectedSha256: sha,
          downloadedBytes: 50000000,
          totalBytes: 50000000,
          bytesPerSecond: 0,
        ),
        BackgroundUpdateSnapshot(
          phase: 'readyToInstall',
          targetVersion: 10,
          apkUrl: forceCfg.apkUrl!,
          expectedSha256: sha,
          downloadedBytes: 50000000,
          totalBytes: 50000000,
          bytesPerSecond: 0,
          filePath: '/data/cache/updates/update_v10.apk',
          verifiedSha256: sha,
        ),
      ]) {
        bridge.emitBackgroundEvent(snap);
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
      expect(find.byKey(const Key('inapp_update_install_btn')), findsOneWidget);
      expect(find.textContaining('تثبيت الآن'), findsOneWidget);
    });

    test('syncState recovers exact combined bytes across isolated segment files after app kill', () async {
      final tmp = await Directory.systemTemp.createTemp('abacus_seg_recover_');
      addTearDown(() async {
        if (await tmp.exists()) await tmp.delete(recursive: true);
      });
      await File('${tmp.path}/update_v12.seg0').writeAsBytes([0x50, 0x4B, 1, 2, 3]);
      await File('${tmp.path}/update_v12.seg1').writeAsBytes(List.filled(10, 4));
      await File('${tmp.path}/update_v12.seg2').writeAsBytes(List.filled(7, 5));

      final bridge = FakePlatformSecurityBridge(versionCode: 5, isDebug: true);
      final updater = InAppUpdater(
        bridge: bridge,
        cacheDirProvider: () async => tmp,
      );
      addTearDown(updater.dispose);

      final cfg = AppControlConfig.fromJson({
        'app_enabled': true,
        'min_version_code': 12,
        'latest_version_code': 12,
        'apk_url': 'https://github.com/Baher427/abacus-mind/releases/download/v1.0.5/Abacus-Mind-v1.0.5-arm.apk',
        'apk_size_bytes': 100,
        'offline_grace_days': 10,
        'config_version': 12,
      });

      await updater.syncState(cfg, currentVersionCode: 5);
      expect(updater.phase, UpdateDownloadPhase.paused);
      expect(updater.downloadedBytes, 22);
      expect(updater.totalBytes, 100);
    });
  });
}
