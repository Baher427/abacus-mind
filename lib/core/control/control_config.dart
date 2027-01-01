/// Default constants and immutable model for Abacus Mind remote control.
///
/// Works 100% free via two layered channels:
/// 1. Primary push: Firebase Cloud Messaging silent data topic (`app_control`).
/// 2. Fallback pull: Static HTTPS JSON hosted on GitHub Pages.
const String kControlTopic = 'app_control';
const String kControlConfigJsonUrl =
    'https://baher427.github.io/abacus-mind/config.json';
const String kDefaultUpdateUrl =
    'https://github.com/Baher427/abacus-mind/releases/latest';
const int kDefaultOfflineGraceDays = 10;
const Duration kConfigRefreshInterval = Duration(minutes: 5);
const Duration kMaxClockRollbackTolerance = Duration(hours: 6);

/// Strict allowlist of trusted HTTPS hosts permitted for in-app APK updates
/// (initial URL and every redirect hop).
const Set<String> kTrustedUpdateHosts = {
  'github.com',
  'objects.githubusercontent.com',
  'release-assets.githubusercontent.com',
  'github-releases.githubusercontent.com',
};

final RegExp _sha256HexRegex = RegExp(r'^[0-9a-fA-F]{64}$');

bool isTrustedUpdateUrl(String? rawUrl) {
  if (rawUrl == null) return false;
  final uri = Uri.tryParse(rawUrl.trim());
  if (uri == null || uri.scheme.toLowerCase() != 'https') return false;
  final host = uri.host.toLowerCase();
  return kTrustedUpdateHosts.contains(host);
}

class AppControlConfig {
  const AppControlConfig({
    required this.appEnabled,
    required this.maintenanceMessage,
    required this.minVersionCode,
    required this.latestVersionCode,
    required this.updateUrl,
    this.apkUrl,
    this.apkSha256,
    this.apkSizeBytes,
    required this.forceUpdateMessage,
    required this.optionalUpdateMessage,
    required this.offlineGraceDays,
    required this.configVersion,
  });

  factory AppControlConfig.defaults() => const AppControlConfig(
        appEnabled: true,
        maintenanceMessage:
            'التطبيق تحت الصيانة حالياً لتحسين الأداء. يرجى المحاولة بعد قليل.',
        minVersionCode: 1,
        latestVersionCode: 1,
        updateUrl: kDefaultUpdateUrl,
        apkUrl: null,
        apkSha256: null,
        apkSizeBytes: null,
        forceUpdateMessage:
            'يتوفر تحديث جديد ومهم من Abacus Mind. يرجى التحديث الآن للمتابعة.',
        optionalUpdateMessage:
            'يتوفر تحديث جديد من Abacus Mind يتضمن تحسينات ومزايا رائعة.',
        offlineGraceDays: kDefaultOfflineGraceDays,
        configVersion: 0,
      );

  /// Safely parses either typed JSON maps or stringified FCM data payloads.
  factory AppControlConfig.fromJson(Map<String, dynamic> map) {
    final fallback = AppControlConfig.defaults();
    final rawApkUrl = map['apk_url'];
    final apkUrl = (rawApkUrl is String && isTrustedUpdateUrl(rawApkUrl))
        ? rawApkUrl.trim()
        : null;
    final rawSha = map['apk_sha256'];
    final apkSha = (rawSha is String && _sha256HexRegex.hasMatch(rawSha.trim()))
        ? rawSha.trim().toLowerCase()
        : null;
    final rawSize = _parseOptionalPositiveInt(map['apk_size_bytes']);

    return AppControlConfig(
      appEnabled: _parseBool(map['app_enabled'], fallback.appEnabled),
      maintenanceMessage:
          _parseString(map['maintenance_message'], fallback.maintenanceMessage),
      minVersionCode: _parseInt(map['min_version_code'], fallback.minVersionCode)
          .clamp(1, 999999999),
      latestVersionCode:
          _parseInt(map['latest_version_code'], fallback.latestVersionCode)
              .clamp(1, 999999999),
      updateUrl: _parseHttpsUrl(map['update_url'], fallback.updateUrl),
      apkUrl: apkUrl,
      apkSha256: apkSha,
      apkSizeBytes: rawSize,
      forceUpdateMessage:
          _parseString(map['force_update_message'], fallback.forceUpdateMessage),
      optionalUpdateMessage: _parseString(
          map['optional_update_message'], fallback.optionalUpdateMessage),
      offlineGraceDays:
          _parseInt(map['offline_grace_days'], fallback.offlineGraceDays)
              .clamp(0, 365),
      configVersion: _parseInt(map['config_version'], fallback.configVersion)
          .clamp(0, 2147483647),
    );
  }

  final bool appEnabled;
  final String maintenanceMessage;
  final int minVersionCode;
  final int latestVersionCode;
  final String updateUrl;
  final String? apkUrl;
  final String? apkSha256;
  final int? apkSizeBytes;
  final String forceUpdateMessage;
  final String optionalUpdateMessage;
  final int offlineGraceDays;
  final int configVersion;

  bool get hasDirectApk => apkUrl != null && isTrustedUpdateUrl(apkUrl);

  Map<String, dynamic> toJson() => {
        'app_enabled': appEnabled,
        'maintenance_message': maintenanceMessage,
        'min_version_code': minVersionCode,
        'latest_version_code': latestVersionCode,
        'update_url': updateUrl,
        if (apkUrl != null) 'apk_url': apkUrl,
        if (apkSha256 != null) 'apk_sha256': apkSha256,
        if (apkSizeBytes != null) 'apk_size_bytes': apkSizeBytes,
        'force_update_message': forceUpdateMessage,
        'optional_update_message': optionalUpdateMessage,
        'offline_grace_days': offlineGraceDays,
        'config_version': configVersion,
      };

  static bool _parseBool(Object? value, bool fallback) {
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final lower = value.trim().toLowerCase();
      if (lower == 'true' || lower == '1') return true;
      if (lower == 'false' || lower == '0') return false;
    }
    return fallback;
  }

  static int _parseInt(Object? value, int fallback) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value.trim()) ?? fallback;
    return fallback;
  }

  static int? _parseOptionalPositiveInt(Object? value) {
    if (value == null) return null;
    final parsed = value is int
        ? value
        : (value is num
            ? value.toInt()
            : (value is String ? int.tryParse(value.trim()) : null));
    if (parsed == null || parsed <= 0) return null;
    return parsed;
  }

  static String _parseString(Object? value, String fallback) {
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isNotEmpty) return trimmed;
    }
    return fallback;
  }

  static String _parseHttpsUrl(Object? value, String fallback) {
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.startsWith('https://')) return trimmed;
    }
    return fallback;
  }
}
