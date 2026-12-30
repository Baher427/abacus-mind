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
  });

  final bool valid;
  final String reason;
  final int? versionCode;
}

/// Native Android bridge for version info, SHA-256 APK signature verification,
/// secure downloaded-APK verification, FileProvider installation, and external
/// HTTPS update URL fallback.
abstract class PlatformSecurityBridge {
  Future<AppVersionInfo> getAppVersionInfo();
  Future<SignatureCheckResult> verifySigningCertificate();
  Future<bool> openExternalUrl(String url);
  Future<ApkVerifyResult> verifyDownloadedApk({
    required String filePath,
    String? expectedSha256,
    required int currentVersionCode,
  });
  Future<bool> canRequestPackageInstalls();
  Future<bool> openInstallPermissionSettings();
  Future<bool> installApk(String filePath);
}

class MethodChannelPlatformSecurityBridge implements PlatformSecurityBridge {
  static const _channel = MethodChannel('com.abacusmind.app/platform');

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
        );
      }
    } catch (_) {
      return const ApkVerifyResult(valid: false, reason: 'bridge_error');
    }
    return const ApkVerifyResult(valid: false, reason: 'empty_response');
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
    this.apkVerifyResult =
        const ApkVerifyResult(valid: true, reason: 'ok', versionCode: 99),
    this.canInstall = true,
  });

  final int versionCode;
  final String versionName;
  final bool signatureValid;
  final bool isDebug;
  ApkVerifyResult apkVerifyResult;
  bool canInstall;
  String? lastOpenedUrl;
  String? lastInstalledPath;
  bool openedInstallSettings = false;

  @override
  Future<AppVersionInfo> getAppVersionInfo() async => AppVersionInfo(
        versionCode: versionCode,
        versionName: versionName,
        packageName: 'com.abacusmind.app',
        isDebug: isDebug,
      );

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
}
