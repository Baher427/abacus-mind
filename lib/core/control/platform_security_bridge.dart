import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

class AppVersionInfo {
  const AppVersionInfo({
    required this.versionCode,
    required this.versionName,
    required this.packageName,
    required this.isDebug,
  });

  final int versionCode;
  final String versionName;
  final String packageName;
  final bool isDebug;
}

class SignatureCheckResult {
  const SignatureCheckResult({
    required this.valid,
    required this.isDebug,
    required this.fingerprint,
  });

  final bool valid;
  final bool isDebug;
  final String fingerprint;
}

class ApkVerifyResult {
  const ApkVerifyResult({
    required this.valid,
    required this.reason,
    this.versionCode,
    this.actualSha256,
    this.expectedSha256,
  });

  final bool valid;
  final String reason;
  final int? versionCode;
  final String? actualSha256;
  final String? expectedSha256;
}

/// Snapshot emitted by the native Android foreground APK download service.
class BackgroundUpdateSnapshot {
  const BackgroundUpdateSnapshot({
    required this.phase,
    required this.targetVersion,
    required this.apkUrl,
    this.expectedSha256,
    required this.downloadedBytes,
    required this.totalBytes,
    required this.bytesPerSecond,
    this.errorCode,
    this.filePath,
    this.verifiedSha256,
  });

  factory BackgroundUpdateSnapshot.fromMap(Map<Object?, Object?> map) {
    String? optStr(String key) {
      final v = map[key];
      if (v is String && v.trim().isNotEmpty) return v.trim();
      return null;
    }

    return BackgroundUpdateSnapshot(
      phase: (map['phase'] as String?) ?? 'idle',
      targetVersion: (map['targetVersion'] as num?)?.toInt() ?? 0,
      apkUrl: (map['apkUrl'] as String?) ?? '',
      expectedSha256: optStr('expectedSha256'),
      downloadedBytes: (map['downloadedBytes'] as num?)?.toInt() ?? 0,
      totalBytes: (map['totalBytes'] as num?)?.toInt() ?? 0,
      bytesPerSecond: (map['bytesPerSecond'] as num?)?.toDouble() ?? 0.0,
      errorCode: optStr('errorCode'),
      filePath: optStr('filePath'),
      verifiedSha256: optStr('verifiedSha256'),
    );
  }

  final String phase;
  final int targetVersion;
  final String apkUrl;
  final String? expectedSha256;
  final int downloadedBytes;
  final int totalBytes;
  final double bytesPerSecond;
  final String? errorCode;
  final String? filePath;
  final String? verifiedSha256;
}

/// Native Android bridge for version info, SHA-256 APK signature verification,
/// true background foreground-service APK downloads, FileProvider installation,
/// and external HTTPS update URL fallback.
abstract class PlatformSecurityBridge {
  bool get supportsNativeBackgroundUpdater;
  Future<AppVersionInfo> getAppVersionInfo();
  Future<bool> isInMultiWindowMode();
  Future<SignatureCheckResult> verifySigningCertificate();
  Future<bool> openExternalUrl(String url);
  Future<ApkVerifyResult> verifyDownloadedApk({
    required String filePath,
    String? expectedSha256,
    required int currentVersionCode,
  });
  Future<BackgroundUpdateSnapshot?> getBackgroundUpdateState();
  Future<bool> startBackgroundUpdate({
    required int targetVersion,
    required String apkUrl,
    String? expectedSha256,
    int? expectedSizeBytes,
    required int currentVersionCode,
  });
  Future<bool> pauseBackgroundUpdate();
  Future<void> cleanupStaleUpdates(int currentVersionCode);
  Stream<BackgroundUpdateSnapshot> get backgroundUpdateEvents;
  Future<bool> canRequestPackageInstalls();
  Future<bool> openInstallPermissionSettings();
  Future<bool> installApk(String filePath);
}

class MethodChannelPlatformSecurityBridge implements PlatformSecurityBridge {
  static const _channel = MethodChannel('com.abacusmind.app/platform');
  static const _eventsChannel = EventChannel('com.abacusmind.app/update_events');
  Stream<BackgroundUpdateSnapshot>? _cachedEvents;

  @override
  bool get supportsNativeBackgroundUpdater => !kIsWeb && Platform.isAndroid;

  @override
  Stream<BackgroundUpdateSnapshot> get backgroundUpdateEvents {
    if (!supportsNativeBackgroundUpdater) {
      return const Stream<BackgroundUpdateSnapshot>.empty();
    }
    _cachedEvents ??= _eventsChannel
        .receiveBroadcastStream()
        .where((event) => event is Map)
        .map((event) => BackgroundUpdateSnapshot.fromMap(event as Map));
    return _cachedEvents!;
  }

  @override
  Future<AppVersionInfo> getAppVersionInfo() async {
    try {
      final res =
          await _channel.invokeMapMethod<String, dynamic>('getAppVersionInfo');
      if (res != null) {
        return AppVersionInfo(
          versionCode: (res['versionCode'] as num?)?.toInt() ?? 1,
          versionName: res['versionName'] as String? ?? '1.0.0',
          packageName: res['packageName'] as String? ?? 'com.abacusmind.app',
          isDebug: res['isDebug'] as bool? ?? kDebugMode,
        );
      }
    } catch (_) {
      // Safe fallback on non-Android platforms or headless tests.
    }
    return const AppVersionInfo(
      versionCode: 1,
      versionName: '1.0.0',
      packageName: 'com.abacusmind.app',
      isDebug: kDebugMode,
    );
  }

  @override
  Future<bool> isInMultiWindowMode() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('isInMultiWindowMode') ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<SignatureCheckResult> verifySigningCertificate() async {
    try {
      final res = await _channel
          .invokeMapMethod<String, dynamic>('verifySigningCertificate');
      if (res != null) {
        return SignatureCheckResult(
          valid: res['valid'] as bool? ?? true,
          isDebug: res['isDebug'] as bool? ?? kDebugMode,
          fingerprint: res['fingerprint'] as String? ?? '',
        );
      }
    } catch (_) {
      // Safe fallback in unit tests or non-Android runtimes.
    }
    return const SignatureCheckResult(
      valid: true,
      isDebug: kDebugMode,
      fingerprint: '',
    );
  }

  @override
  Future<bool> openExternalUrl(String url) async {
    if (!url.trim().startsWith('https://')) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'openExternalUrl',
        {'url': url.trim()},
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<ApkVerifyResult> verifyDownloadedApk({
    required String filePath,
    String? expectedSha256,
    required int currentVersionCode,
  }) async {
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>(
        'verifyDownloadedApk',
        {
          'filePath': filePath,
          'expectedSha256': expectedSha256,
          'currentVersionCode': currentVersionCode,
        },
      );
      if (res != null) {
        return ApkVerifyResult(
          valid: res['valid'] as bool? ?? false,
          reason: res['reason'] as String? ?? 'unknown',
          versionCode: (res['versionCode'] as num?)?.toInt(),
          actualSha256: res['actualSha256'] as String?,
          expectedSha256: res['expectedSha256'] as String?,
        );
      }
    } catch (_) {
      return const ApkVerifyResult(valid: false, reason: 'bridge_error');
    }
    return const ApkVerifyResult(valid: false, reason: 'empty_response');
  }

  @override
  Future<BackgroundUpdateSnapshot?> getBackgroundUpdateState() async {
    if (!supportsNativeBackgroundUpdater) return null;
    try {
      final res = await _channel
          .invokeMapMethod<Object?, Object?>('getBackgroundUpdateState');
      if (res == null) return null;
      return BackgroundUpdateSnapshot.fromMap(res);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> startBackgroundUpdate({
    required int targetVersion,
    required String apkUrl,
    String? expectedSha256,
    int? expectedSizeBytes,
    required int currentVersionCode,
  }) async {
    if (!supportsNativeBackgroundUpdater) return false;
    try {
      return await _channel.invokeMethod<bool>('startBackgroundUpdate', {
            'targetVersion': targetVersion,
            'apkUrl': apkUrl,
            'expectedSha256': expectedSha256,
            'expectedSizeBytes': expectedSizeBytes,
            'currentVersionCode': currentVersionCode,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> pauseBackgroundUpdate() async {
    if (!supportsNativeBackgroundUpdater) return false;
    try {
      return await _channel.invokeMethod<bool>('pauseBackgroundUpdate') ?? false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> cleanupStaleUpdates(int currentVersionCode) async {
    if (!supportsNativeBackgroundUpdater) return;
    try {
      await _channel.invokeMethod<bool>('cleanupStaleUpdates', {
        'currentVersionCode': currentVersionCode,
      });
    } catch (_) {
      // Ignore cleanup errors.
    }
  }

  @override
  Future<bool> canRequestPackageInstalls() async {
    try {
      return await _channel.invokeMethod<bool>('canRequestPackageInstalls') ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> openInstallPermissionSettings() async {
    try {
      return await _channel
              .invokeMethod<bool>('openInstallPermissionSettings') ??
          false;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> installApk(String filePath) async {
    try {
      return await _channel.invokeMethod<bool>(
            'installApk',
            {'filePath': filePath},
          ) ??
          false;
    } catch (_) {
      return false;
    }
  }
}

class FakePlatformSecurityBridge implements PlatformSecurityBridge {
  FakePlatformSecurityBridge({
    this.versionCode = 1,
    this.versionName = '1.0.0',
    this.signatureValid = true,
    this.isDebug = true,
    this.supportsNativeBackgroundUpdater = false,
    this.apkVerifyResult =
        const ApkVerifyResult(valid: true, reason: 'ok', versionCode: 99),
    this.canInstall = true,
    this.backgroundSnapshot,
    this.inMultiWindowMode = false,
  });

  final int versionCode;
  final String versionName;
  final bool signatureValid;
  final bool isDebug;
  @override
  final bool supportsNativeBackgroundUpdater;
  ApkVerifyResult apkVerifyResult;
  bool canInstall;
  BackgroundUpdateSnapshot? backgroundSnapshot;
  bool inMultiWindowMode;
  final StreamController<BackgroundUpdateSnapshot> eventsController =
      StreamController<BackgroundUpdateSnapshot>.broadcast();
  int startBackgroundCalls = 0;
  int pauseBackgroundCalls = 0;
  String? lastOpenedUrl;
  String? lastInstalledPath;
  bool openedInstallSettings = false;

  void emitBackgroundEvent(BackgroundUpdateSnapshot snapshot) {
    backgroundSnapshot = snapshot;
    eventsController.add(snapshot);
  }

  @override
  Stream<BackgroundUpdateSnapshot> get backgroundUpdateEvents =>
      eventsController.stream;

  @override
  Future<AppVersionInfo> getAppVersionInfo() async => AppVersionInfo(
        versionCode: versionCode,
        versionName: versionName,
        packageName: 'com.abacusmind.app',
        isDebug: isDebug,
      );

  @override
  Future<bool> isInMultiWindowMode() async => inMultiWindowMode;

  @override
  Future<SignatureCheckResult> verifySigningCertificate() async =>
      SignatureCheckResult(
        valid: signatureValid,
        isDebug: isDebug,
        fingerprint: signatureValid ? 'FAKE_VALID' : 'FAKE_TAMPERED',
      );

  @override
  Future<bool> openExternalUrl(String url) async {
    lastOpenedUrl = url;
    return true;
  }

  @override
  Future<ApkVerifyResult> verifyDownloadedApk({
    required String filePath,
    String? expectedSha256,
    required int currentVersionCode,
  }) async =>
      apkVerifyResult;

  @override
  Future<BackgroundUpdateSnapshot?> getBackgroundUpdateState() async =>
      backgroundSnapshot;

  @override
  Future<bool> startBackgroundUpdate({
    required int targetVersion,
    required String apkUrl,
    String? expectedSha256,
    int? expectedSizeBytes,
    required int currentVersionCode,
  }) async {
    startBackgroundCalls++;
    return true;
  }

  @override
  Future<bool> pauseBackgroundUpdate() async {
    pauseBackgroundCalls++;
    return true;
  }

  @override
  Future<void> cleanupStaleUpdates(int currentVersionCode) async {}

  @override
  Future<bool> canRequestPackageInstalls() async => canInstall;

  @override
  Future<bool> openInstallPermissionSettings() async {
    openedInstallSettings = true;
    return true;
  }

  @override
  Future<bool> installApk(String filePath) async {
    lastInstalledPath = filePath;
    return true;
  }

  void dispose() {
    eventsController.close();
  }
}
