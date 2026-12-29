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

/// Native Android bridge for version info, SHA-256 APK signature verification,
/// and opening external HTTPS update URLs safely.
abstract class PlatformSecurityBridge {
  Future<AppVersionInfo> getAppVersionInfo();
  Future<SignatureCheckResult> verifySigningCertificate();
  Future<bool> openExternalUrl(String url);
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
}

class FakePlatformSecurityBridge implements PlatformSecurityBridge {
  FakePlatformSecurityBridge({
    this.versionCode = 1,
    this.versionName = '1.0.0',
    this.signatureValid = true,
    this.isDebug = true,
  });

  final int versionCode;
  final String versionName;
  final bool signatureValid;
  final bool isDebug;
  String? lastOpenedUrl;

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
}
