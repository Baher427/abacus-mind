import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';

import 'control_config.dart';
import 'control_evaluator.dart';
import 'control_storage.dart';
import 'fcm_control_handler.dart';
import 'in_app_updater.dart';
import 'platform_security_bridge.dart';

typedef RemoteConfigFetcher = Future<AppControlConfig?> Function(String url);

/// Coordinates remote control config (FCM `app_control` + GitHub Pages
/// `config.json`), 10-day offline grace verification, and release signature checks.
class AppControlController extends ChangeNotifier {
  AppControlController({
    required this._storage,
    PlatformSecurityBridge? bridge,
    RemoteConfigFetcher? fetcher,
    InAppUpdater? updater,
    DateTime Function()? clock,
    this.configUrl = kControlConfigJsonUrl,
    this.enableFcm = true,
    this._bypassed = false,
  })  : _bridge = bridge ?? MethodChannelPlatformSecurityBridge(),
        _fetcher = fetcher ?? _defaultHttpFetcher,
        _clock = clock ?? DateTime.now {
    this.updater = updater ?? InAppUpdater(bridge: _bridge);
    this.updater.addListener(_forwardUpdater);
  }

  void _forwardUpdater() => notifyListeners();

  @override
  void dispose() {
    updater.removeListener(_forwardUpdater);
    updater.dispose();
    super.dispose();
  }

  /// Test-friendly controller that immediately grants access without I/O.
  factory AppControlController.bypassed() => AppControlController(
        storage: null,
        bridge: FakePlatformSecurityBridge(),
        enableFcm: false,
        bypassed: true,
      );

  final ControlStorage? _storage;
  final PlatformSecurityBridge _bridge;
  final RemoteConfigFetcher _fetcher;
  final DateTime Function() _clock;
  final String configUrl;
  final bool enableFcm;
  final bool _bypassed;
  late final InAppUpdater updater;

  AppControlConfig _config = AppControlConfig.defaults();
  AppVersionInfo _versionInfo = const AppVersionInfo(
    versionCode: 1,
    versionName: '1.0.0',
    packageName: 'com.abacusmind.app',
    isDebug: kDebugMode,
  );
  SignatureCheckResult _sigResult = const SignatureCheckResult(
    valid: true,
    isDebug: kDebugMode,
    fingerprint: '',
  );
  DateTime? _lastVerifiedAt;
  DateTime _firstSeenAt = DateTime.now().toUtc();
  DateTime? _lastSeenClockAt;
  int _dismissedOptionalVersion = 0;

  ControlDecision _decision = ControlDecision.allow;
  bool _checking = false;
  bool _initialized = false;
  bool _optionalDialogShownThisSession = false;

  AppControlConfig get config => _config;
  AppVersionInfo get versionInfo => _versionInfo;
  ControlDecision get decision => _decision;
  bool get isChecking => _checking;
  bool get isInitialized => _initialized;
  bool get isBypassed => _bypassed;
  DateTime? get lastVerifiedAt => _lastVerifiedAt;

  bool get shouldShowOptionalDialog =>
      !_bypassed &&
      _decision == ControlDecision.optionalUpdate &&
      !_optionalDialogShownThisSession;

  void markOptionalDialogShown() {
    _optionalDialogShownThisSession = true;
  }

  /// Loads cached state immediately, checks APK integrity, evaluates rules, and
  /// triggers low-frequency remote verification in the background if due.
  Future<void> initialize() async {
    if (_bypassed) {
      _decision = ControlDecision.allow;
      _initialized = true;
      return;
    }

    final storage = _storage;
    final now = _clock().toUtc();
    if (storage != null) {
      _config = storage.loadConfig();
      _lastVerifiedAt = storage.loadLastVerifiedAt();
      _firstSeenAt = await storage.ensureFirstSeenAt(now);
      _lastSeenClockAt = storage.loadLastSeenClockAt();
      _dismissedOptionalVersion = storage.loadDismissedOptionalVersion();
    }

    _versionInfo = await _bridge.getAppVersionInfo();
    _sigResult = await _bridge.verifySigningCertificate();
    unawaited(updater.cleanupStaleFiles(_versionInfo.versionCode));
    if (_config.hasDirectApk) {
      unawaited(
        updater.syncState(_config, currentVersionCode: _versionInfo.versionCode),
      );
    }

    _recomputeDecision(now);
    _initialized = true;
    notifyListeners();

    if (enableFcm) {
      unawaited(
        FcmControlService.initialize(onConfigReceived: applyIncomingConfig),
      );
    }

    // Always pull live config on cold start so Maintenance / Force Update
    // apply within ~1s even if an FCM push fired while offline or before install.
    unawaited(refreshRemoteConfig(force: true));
  }

  Future<void> onAppResumed() async {
    if (_bypassed || !_initialized) return;
    unawaited(updater.onAppResumed());
    final now = _clock().toUtc();
    // Re-read cache in case the FCM background isolate saved a newer config.
    if (_storage != null) {
      final diskCfg = _storage.loadConfig();
      if (shouldAcceptIncomingConfig(diskCfg, _config)) {
        _config = diskCfg;
      }
      _lastVerifiedAt = _storage.loadLastVerifiedAt();
      _lastSeenClockAt = _storage.loadLastSeenClockAt();
      _dismissedOptionalVersion = _storage.loadDismissedOptionalVersion();
    }
    _recomputeDecision(now);
    notifyListeners();
    if (_config.hasDirectApk) {
      unawaited(
        updater.syncState(_config, currentVersionCode: _versionInfo.versionCode),
      );
    }

    if (shouldPullRemoteConfig(now: now, lastVerifiedAt: _lastVerifiedAt)) {
      await refreshRemoteConfig(force: true);
    }
  }

  Future<bool> retryVerification() => refreshRemoteConfig(force: true);

  Future<bool> refreshRemoteConfig({bool force = false}) async {
    if (_bypassed) return true;
    final now = _clock().toUtc();
    if (!force &&
        !shouldPullRemoteConfig(now: now, lastVerifiedAt: _lastVerifiedAt)) {
      return true;
    }

    _checking = true;
    notifyListeners();

    var verified = false;
    try {
      final fetched = await _fetcher(configUrl);
      if (fetched != null) {
        verified = true;
        final verifiedNow = _clock().toUtc();
        if (shouldAcceptIncomingConfig(fetched, _config)) {
          _config = fetched;
          await _storage?.saveConfig(fetched);
        }
        _lastVerifiedAt = verifiedNow;
        await _storage?.saveLastVerifiedAt(verifiedNow);
        await _storage?.recordClockHighWater(verifiedNow);
        _lastSeenClockAt = _storage?.loadLastSeenClockAt() ?? verifiedNow;
      }
    } catch (_) {
      verified = false;
    } finally {
      _checking = false;
      _recomputeDecision(_clock().toUtc());
      notifyListeners();
      if (_config.hasDirectApk) {
        unawaited(
          updater.syncState(
            _config,
            currentVersionCode: _versionInfo.versionCode,
          ),
        );
      }
    }
    return verified;
  }

  Future<void> applyIncomingConfig(AppControlConfig incoming) async {
    if (_bypassed) return;
    final now = _clock().toUtc();
    if (shouldAcceptIncomingConfig(incoming, _config)) {
      _config = incoming;
      await _storage?.saveConfig(incoming);
    }
    _lastVerifiedAt = now;
    await _storage?.saveLastVerifiedAt(now);
    await _storage?.recordClockHighWater(now);
    _lastSeenClockAt = _storage?.loadLastSeenClockAt() ?? now;
    _optionalDialogShownThisSession = false;
    _recomputeDecision(now);
    notifyListeners();
    if (_config.hasDirectApk) {
      unawaited(
        updater.syncState(_config, currentVersionCode: _versionInfo.versionCode),
      );
    }
  }

  Future<void> dismissOptionalUpdate() async {
    _dismissedOptionalVersion = _config.latestVersionCode;
    _optionalDialogShownThisSession = true;
    await _storage?.saveDismissedOptionalVersion(_dismissedOptionalVersion);
    _recomputeDecision(_clock().toUtc());
    notifyListeners();
  }

  Future<bool> openUpdateUrl() => _bridge.openExternalUrl(_config.updateUrl);

  Future<void> startInAppUpdate() => updater.startOrResume(
        _config,
        currentVersionCode: _versionInfo.versionCode,
      );

  Future<void> installInAppUpdate() => updater.installReadyApk();

  void pauseInAppUpdate() => updater.pause();

  void _recomputeDecision(DateTime now) {
    _decision = evaluateControlDecision(
      config: _config,
      currentVersionCode: _versionInfo.versionCode,
      signatureValid: _sigResult.valid,
      isDebug: _sigResult.isDebug,
      now: now,
      lastVerifiedAt: _lastVerifiedAt,
      firstSeenAt: _firstSeenAt,
      lastSeenClockAt: _lastSeenClockAt,
      dismissedOptionalVersion: _dismissedOptionalVersion,
    );
  }

  static Future<AppControlConfig?> _defaultHttpFetcher(String url) async {
    if (!url.startsWith('https://')) return null;
    final client = HttpClient()..connectionTimeout = const Duration(seconds: 8);
    try {
      final request = await client
          .getUrl(Uri.parse(url))
          .timeout(const Duration(seconds: 10));
      request.headers.set(HttpHeaders.cacheControlHeader, 'no-cache');
      final response =
          await request.close().timeout(const Duration(seconds: 10));
      if (response.statusCode != 200) return null;
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 10));
      final decoded = jsonDecode(body);
      if (decoded is Map<String, dynamic>) {
        return AppControlConfig.fromJson(decoded);
      }
      if (decoded is Map) {
        return AppControlConfig.fromJson(
          decoded.map((k, v) => MapEntry(k.toString(), v)),
        );
      }
      return null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
