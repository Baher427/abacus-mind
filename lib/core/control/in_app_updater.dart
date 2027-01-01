import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'control_config.dart';
import 'platform_security_bridge.dart';
import 'streamed_sha256.dart';

enum UpdateDownloadPhase {
  idle,
  probing,
  downloading,
  paused,
  verifying,
  readyToInstall,
  permissionNeeded,
  installing,
  error,
}

const Set<String> _confirmedIntegrityFailures = {
  'invalid_server_file',
  'sha256_mismatch',
  'corrupt_apk',
  'package_mismatch',
  'version_downgrade',
  'signature_mismatch',
};

const List<String> _rejectedContentTypes = [
  'text/html',
  'text/plain',
  'application/json',
  'application/xml',
  'text/xml',
];

/// Hardened resumable in-app APK updater backed by Android's persistent
/// Foreground Service (`ApkUpdateDownloadService`) on Android and a safe
/// single-stream fallback on non-Android platforms / headless unit tests.
///
/// Security & reliability guarantees:
/// - **Trusted HTTPS allowlist** verified on the initial URL and every redirect hop.
/// - **Canonical GitHub Releases redirect re-resolution** on every start/resume
///   so expiring signed CDN URLs never break paused downloads.
/// - **Safe `206 Partial Content` resume & `200 OK` reset** (`FileMode.writeOnlyAppend`
///   ONLY after validating `206` + `Content-Range`; `FileMode.writeOnly` ONLY for
///   offset `0` / `200 OK` truncation — eliminates the `O_TRUNC` corruption bug).
/// - **Early `Content-Type` and APK ZIP magic-byte (`PK` / `0x50 0x4B`) validation**.
/// - **Streamed `Isolate.run` SHA-256 verification** (64 KB chunks, low memory) plus
///   native Android package-name, anti-downgrade versionCode, and official signing
///   certificate verification. Files are deleted ONLY on confirmed integrity failure.
class InAppUpdater extends ChangeNotifier {
  InAppUpdater({
    required this._bridge,
    Future<Directory> Function()? cacheDirProvider,
    bool Function(Uri uri)? urlValidator,
  })  : _cacheDirProvider = cacheDirProvider ?? _defaultUpdatesDir,
        _urlValidator =
            urlValidator ?? ((u) => isTrustedUpdateUrl(u.toString()));

  final PlatformSecurityBridge _bridge;
  final Future<Directory> Function() _cacheDirProvider;
  final bool Function(Uri uri) _urlValidator;

  UpdateDownloadPhase _phase = UpdateDownloadPhase.idle;
  int _downloadedBytes = 0;
  int _totalBytes = 0;
  double _bytesPerSecond = 0.0;
  String? _errorCode;
  String? _readyApkPath;
  AppControlConfig? _activeConfig;
  int _currentVersionCode = 1;

  String? _verifiedCacheKey;
  int _verifiedCacheSize = 0;
  DateTime? _verifiedCacheModified;

  bool _cancelRequested = false;
  bool _busy = false;
  HttpClient? _activeClient;
  StreamSubscription<BackgroundUpdateSnapshot>? _nativeSub;
  DateTime _lastNotifyAt = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastSpeedAt = DateTime.now();
  int _lastSpeedBytes = 0;
  bool _disposed = false;

  UpdateDownloadPhase get phase => _phase;
  int get downloadedBytes => _downloadedBytes;
  int get totalBytes => _totalBytes;
  double get percent =>
      _totalBytes > 0 ? (_downloadedBytes / _totalBytes).clamp(0.0, 1.0) : 0.0;
  double get bytesPerSecond => _bytesPerSecond;
  bool get multiPartActive => false;
  String? get errorCode => _errorCode;
  String? get readyApkPath => _readyApkPath;
  bool get isBusy => _busy;

  String get formattedSpeed {
    if (_bytesPerSecond >= 1024 * 1024) {
      return '${(_bytesPerSecond / (1024 * 1024)).toStringAsFixed(1)} MB/s';
    }
    if (_bytesPerSecond >= 1024) {
      return '${(_bytesPerSecond / 1024).round()} KB/s';
    }
    return '${_bytesPerSecond.round()} B/s';
  }

  String get formattedProgressMb {
    final doneMb = (_downloadedBytes / (1024 * 1024)).toStringAsFixed(1);
    if (_totalBytes <= 0) return '$doneMb MB';
    final totalMb = (_totalBytes / (1024 * 1024)).toStringAsFixed(1);
    return '$doneMb / $totalMb MB';
  }

  static Future<Directory> _defaultUpdatesDir() async {
    final base = await getTemporaryDirectory();
    final dir = Directory('${base.path}${Platform.pathSeparator}updates');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  String _taskKey(AppControlConfig cfg) =>
      '${cfg.latestVersionCode}|${(cfg.apkUrl ?? '').trim()}|${normalizeSha256(cfg.apkSha256 ?? '')}';

  bool _snapshotMatchesConfig(
    BackgroundUpdateSnapshot s,
    AppControlConfig cfg,
  ) {
    final snapSha = normalizeSha256(s.expectedSha256 ?? '');
    final cfgSha = normalizeSha256(cfg.apkSha256 ?? '');
    return s.targetVersion == cfg.latestVersionCode &&
        s.apkUrl.trim() == (cfg.apkUrl ?? '').trim() &&
        snapSha == cfgSha;
  }

  void _ensureNativeSubscription() {
    if (!_bridge.supportsNativeBackgroundUpdater || _nativeSub != null) return;
    _nativeSub = _bridge.backgroundUpdateEvents.listen(_onNativeSnapshot);
  }

  void _onNativeSnapshot(BackgroundUpdateSnapshot snap) {
    final cfg = _activeConfig;
    if (_disposed || cfg == null || !_snapshotMatchesConfig(snap, cfg)) {
      return;
    }

    _downloadedBytes = snap.downloadedBytes;
    _totalBytes = snap.totalBytes > 0
        ? snap.totalBytes
        : (cfg.apkSizeBytes ?? _totalBytes);
    _bytesPerSecond = snap.bytesPerSecond;
    _errorCode = snap.errorCode;

    switch (snap.phase) {
      case 'probing':
        _setPhase(UpdateDownloadPhase.probing, forceNotify: true);
      case 'downloading':
        _setPhase(UpdateDownloadPhase.downloading, forceNotify: true);
      case 'paused':
        _bytesPerSecond = 0.0;
        _setPhase(UpdateDownloadPhase.paused, forceNotify: true);
      case 'verifying':
        _bytesPerSecond = 0.0;
        _setPhase(UpdateDownloadPhase.verifying, forceNotify: true);
      case 'readyToInstall':
        _bytesPerSecond = 0.0;
        _readyApkPath = snap.filePath;
        _errorCode = null;
        _setPhase(UpdateDownloadPhase.readyToInstall, forceNotify: true);
      case 'error':
        _bytesPerSecond = 0.0;
        if (_confirmedIntegrityFailures.contains(snap.errorCode)) {
          _readyApkPath = null;
        }
        _setPhase(UpdateDownloadPhase.error, forceNotify: true);
      default:
        _setPhase(UpdateDownloadPhase.idle, forceNotify: true);
    }
  }

  /// Synchronizes UI state with the persistent native background downloader (or
  /// local disk files in fallback mode) across navigation and app restarts.
  Future<void> syncState(
    AppControlConfig config, {
    required int currentVersionCode,
  }) async {
    _activeConfig = config;
    _currentVersionCode = currentVersionCode;

    if (!config.hasDirectApk) return;

    unawaited(cleanupStaleFiles(currentVersionCode));

    if (_bridge.supportsNativeBackgroundUpdater) {
      _ensureNativeSubscription();
      final snap = await _bridge.getBackgroundUpdateState();
      if (_disposed) return;
      if (snap != null && _snapshotMatchesConfig(snap, config)) {
        _onNativeSnapshot(snap);
        return;
      }
      // Also check if a prior task isn't matching: reset to idle cleanly.
      if (_phase != UpdateDownloadPhase.installing &&
          _phase != UpdateDownloadPhase.permissionNeeded) {
        _downloadedBytes = 0;
        _totalBytes = config.apkSizeBytes ?? 0;
        _bytesPerSecond = 0.0;
        _errorCode = null;
        _readyApkPath = null;
        _setPhase(UpdateDownloadPhase.idle, forceNotify: true);
      }
      return;
    }

    // Fallback disk recovery (non-Android / unit tests).
    if (_busy) return;
    try {
      final dir = await _cacheDirProvider();
      if (!await dir.exists()) return;
      final targetVer = config.latestVersionCode;
      final finalFile =
          File('${dir.path}${Platform.pathSeparator}update_v$targetVer.apk');
      final partFile =
          File('${dir.path}${Platform.pathSeparator}update_v$targetVer.apk.part');

      if (await finalFile.exists()) {
        final stat = await finalFile.stat();
        final key = _taskKey(config);
        final cacheHit = _verifiedCacheKey == key &&
            _verifiedCacheSize == stat.size &&
            _verifiedCacheModified == stat.modified;
        if (cacheHit) {
          _readyApkPath = finalFile.path;
          _totalBytes = stat.size;
          _downloadedBytes = stat.size;
          _errorCode = null;
          _setPhase(UpdateDownloadPhase.readyToInstall, forceNotify: true);
          return;
        }
        final ok = await _verifyFinalFile(finalFile, config, currentVersionCode);
        if (ok) {
          _markVerified(finalFile, config);
          _readyApkPath = finalFile.path;
          _totalBytes = stat.size;
          _downloadedBytes = stat.size;
          _errorCode = null;
          _setPhase(UpdateDownloadPhase.readyToInstall, forceNotify: true);
          return;
        }
      }

      // Recover progress from isolated segment files (update_vN.seg0..2) after app kill.
      var segSum = 0;
      var anySeg = false;
      for (var i = 0; i < 3; i++) {
        final seg =
            File('${dir.path}${Platform.pathSeparator}update_v$targetVer.seg$i');
        if (await seg.exists()) {
          final len = await seg.length();
          if (len > 0) {
            anySeg = true;
            segSum += len;
          }
        }
      }
      if (anySeg) {
        _downloadedBytes = segSum;
        _totalBytes = config.apkSizeBytes ?? 0;
        _bytesPerSecond = 0.0;
        _setPhase(UpdateDownloadPhase.paused, forceNotify: true);
        return;
      }

      if (await partFile.exists()) {
        final len = await partFile.length();
        if (len > 0) {
          _downloadedBytes = len;
          _totalBytes = config.apkSizeBytes ?? 0;
          _bytesPerSecond = 0.0;
          _setPhase(UpdateDownloadPhase.paused, forceNotify: true);
        }
      }
    } catch (_) {
      // Ignore recovery inspection errors.
    }
  }

  /// Cleans stale downloaded APKs for versions <= [currentVersionCode].
  Future<void> cleanupStaleFiles(int currentVersionCode) async {
    _currentVersionCode = currentVersionCode;
    if (_bridge.supportsNativeBackgroundUpdater) {
      await _bridge.cleanupStaleUpdates(currentVersionCode);
    }
    try {
      final dir = await _cacheDirProvider();
      if (!await dir.exists()) return;
      final reg = RegExp(r'^update_v(\d+)\.');
      await for (final entity in dir.list()) {
        final name = entity.uri.pathSegments.last;
        final m = reg.firstMatch(name);
        if (m != null) {
          final ver = int.tryParse(m.group(1)!) ?? 0;
          if (ver <= currentVersionCode) {
            await entity.delete().catchError((_) => entity);
          }
        }
      }
    } catch (_) {
      // Ignore cleanup errors.
    }
  }

  void pause() {
    if (_phase != UpdateDownloadPhase.downloading &&
        _phase != UpdateDownloadPhase.probing) {
      return;
    }
    if (_bridge.supportsNativeBackgroundUpdater) {
      unawaited(_bridge.pauseBackgroundUpdate());
      _bytesPerSecond = 0.0;
      _setPhase(UpdateDownloadPhase.paused, forceNotify: true);
      return;
    }
    _cancelRequested = true;
    _activeClient?.close(force: true);
    _activeClient = null;
    _bytesPerSecond = 0.0;
    _setPhase(UpdateDownloadPhase.paused, forceNotify: true);
  }

  Future<void> onAppResumed() async {
    final cfg = _activeConfig;
    if (_phase == UpdateDownloadPhase.permissionNeeded &&
        _readyApkPath != null) {
      final allowed = await _bridge.canRequestPackageInstalls();
      if (allowed) {
        _setPhase(UpdateDownloadPhase.readyToInstall, forceNotify: true);
        await installReadyApk();
        return;
      }
    }
    if (cfg != null && cfg.hasDirectApk && _bridge.supportsNativeBackgroundUpdater) {
      await syncState(cfg, currentVersionCode: _currentVersionCode);
    }
  }

  Future<void> startOrResume(
    AppControlConfig config, {
    required int currentVersionCode,
  }) async {
    _activeConfig = config;
    _currentVersionCode = currentVersionCode;

    final rawUrl = config.apkUrl;
    if (rawUrl == null) {
      _fail('no_apk_url');
      return;
    }
    final initialUri = Uri.tryParse(rawUrl.trim());
    if (initialUri == null || !_urlValidator(initialUri)) {
      _fail('untrusted_url');
      return;
    }

    // Native Android persistent Foreground Service path.
    if (_bridge.supportsNativeBackgroundUpdater) {
      _ensureNativeSubscription();
      final existing = await _bridge.getBackgroundUpdateState();
      if (existing != null &&
          _snapshotMatchesConfig(existing, config) &&
          (existing.phase == 'downloading' || existing.phase == 'probing')) {
        // Attach live progress without spawning a duplicate download task.
        _onNativeSnapshot(existing);
        return;
      }
      _errorCode = null;
      _bytesPerSecond = 0.0;
      if (_totalBytes <= 0 && config.apkSizeBytes != null) {
        _totalBytes = config.apkSizeBytes!;
      }
      _setPhase(UpdateDownloadPhase.probing, forceNotify: true);
      final ok = await _bridge.startBackgroundUpdate(
        targetVersion: config.latestVersionCode,
        apkUrl: rawUrl.trim(),
        expectedSha256: config.apkSha256,
        expectedSizeBytes: config.apkSizeBytes,
        currentVersionCode: currentVersionCode,
      );
      if (!ok) {
        _fail('network_error');
      }
      return;
    }

    // Safe single-stream canonical-redirect fallback (non-Android / unit tests).
    if (_busy) return;
    _busy = true;
    _cancelRequested = false;
    _errorCode = null;
    _bytesPerSecond = 0.0;
    _setPhase(UpdateDownloadPhase.probing, forceNotify: true);

    try {
      final dir = await _cacheDirProvider();
      if (!await dir.exists()) {
        await dir.create(recursive: true);
      }
      final targetVer = config.latestVersionCode;
      final partFile = File(
          '${dir.path}${Platform.pathSeparator}update_v$targetVer.apk.part');
      final finalFile =
          File('${dir.path}${Platform.pathSeparator}update_v$targetVer.apk');

      // Reuse already-verified intact APK if present.
      if (await finalFile.exists()) {
        _setPhase(UpdateDownloadPhase.verifying, forceNotify: true);
        final ok = await _verifyFinalFile(finalFile, config, currentVersionCode);
        if (ok) {
          _markVerified(finalFile, config);
          _readyApkPath = finalFile.path;
          _totalBytes = await finalFile.length();
          _downloadedBytes = _totalBytes;
          _setPhase(UpdateDownloadPhase.readyToInstall, forceNotify: true);
          return;
        }
        // Invalid final file was deleted inside _verifyFinalFile; re-download.
      }

      // Validate any existing partial file before attempting Range resume.
      var existingOffset = 0;
      if (await partFile.exists()) {
        final len = await partFile.length();
        final oversized =
            config.apkSizeBytes != null && len > config.apkSizeBytes!;
        final badMagic = len >= 2 && !(await hasZipApkMagicBytes(partFile.path));
        if (oversized || badMagic) {
          await partFile.delete();
          existingOffset = 0;
        } else {
          existingOffset = len;
        }
      }

      var retryFromZeroUsed = false;
      var expectedTotal = config.apkSizeBytes ?? 0;

      while (true) {
        if (_cancelRequested) {
          _setPhase(UpdateDownloadPhase.paused, forceNotify: true);
          return;
        }

        // Always re-resolve redirects from the canonical URL on start/resume.
        final opened = await _openTrustedStream(initialUri, existingOffset);
        if (_cancelRequested) {
          opened?.client.close(force: true);
          _setPhase(UpdateDownloadPhase.paused, forceNotify: true);
          return;
        }
        if (opened == null) {
          _fail('network_error');
          return;
        }

        final client = opened.client;
        final res = opened.response;
        _activeClient = client;

        if (res.statusCode == HttpStatus.requestedRangeNotSatisfiable) {
          await res.drain<void>();
          client.close(force: true);
          _activeClient = null;
          if (expectedTotal > 0 && existingOffset == expectedTotal) {
            break;
          }
          if (!retryFromZeroUsed) {
            if (await partFile.exists()) await partFile.delete();
            existingOffset = 0;
            retryFromZeroUsed = true;
            continue;
          }
          _fail('network_error');
          return;
        }

        if (res.statusCode != HttpStatus.ok &&
            res.statusCode != HttpStatus.partialContent) {
          await res.drain<void>();
          client.close(force: true);
          _activeClient = null;
          _fail('network_error');
          return;
        }

        // Early Content-Type validation to reject HTML error pages immediately.
        final ct = (res.headers.value(HttpHeaders.contentTypeHeader) ?? '')
            .toLowerCase();
        if (_rejectedContentTypes.any(ct.contains)) {
          await res.drain<void>();
          client.close(force: true);
          _activeClient = null;
          if (existingOffset == 0 && await partFile.exists()) {
            await partFile.delete();
          }
          _fail('invalid_server_file');
          return;
        }

        int writeOffset = 0;
        if (res.statusCode == HttpStatus.partialContent && existingOffset > 0) {
          final contentRange = res.headers.value(HttpHeaders.contentRangeHeader);
          final rangeOk = contentRange != null &&
              contentRange.toLowerCase().startsWith('bytes $existingOffset-');
          if (!rangeOk) {
            await res.drain<void>();
            client.close(force: true);
            _activeClient = null;
            if (!retryFromZeroUsed) {
              if (await partFile.exists()) await partFile.delete();
              existingOffset = 0;
              retryFromZeroUsed = true;
              continue;
            }
            _fail('network_error');
            return;
          }
          writeOffset = existingOffset;
          final slash = contentRange.lastIndexOf('/');
          if (slash != -1) {
            final parsedTotal =
                int.tryParse(contentRange.substring(slash + 1).trim());
            if (parsedTotal != null && parsedTotal > 0 && expectedTotal <= 0) {
              expectedTotal = parsedTotal;
            }
          }
        } else {
          // 200 OK (ignored Range or fresh download): MUST truncate to 0!
          writeOffset = 0;
          if (expectedTotal <= 0 && res.contentLength > 0) {
            expectedTotal = res.contentLength;
          }
        }

        _totalBytes = expectedTotal;
        _downloadedBytes = writeOffset;
        _lastSpeedBytes = writeOffset;
        _lastSpeedAt = DateTime.now();
        _setPhase(UpdateDownloadPhase.downloading, forceNotify: true);

        // CRITICAL: Never use FileMode.writeOnly when resuming — it sends O_TRUNC!
        // Use FileMode.writeOnlyAppend ONLY after validated 206 + Content-Range.
        final raf = await partFile.open(
          mode: writeOffset > 0
              ? FileMode.writeOnlyAppend
              : FileMode.writeOnly,
        );
        var rafClosed = false;
        Future<void> closeRafSafe() async {
          if (!rafClosed) {
            rafClosed = true;
            await raf.close();
          }
        }
        var checkedMagic = writeOffset >= 2;
        var firstByte = -1;
        if (writeOffset == 1) {
          final header = await partFile.openRead(0, 1).first;
          if (header.isNotEmpty) firstByte = header[0];
        }

        try {
          await for (final data in res) {
            if (_cancelRequested) break;
            if (data.isEmpty) continue;

            if (!checkedMagic) {
              if (_downloadedBytes == 0 && data.length >= 2) {
                if (data[0] != 0x50 || data[1] != 0x4B) {
                  await closeRafSafe();
                  if (await partFile.exists()) await partFile.delete();
                  _fail('invalid_server_file');
                  return;
                }
                checkedMagic = true;
              } else if (_downloadedBytes == 0 && data.length == 1) {
                firstByte = data[0];
              } else if (_downloadedBytes == 1) {
                if (firstByte != 0x50 || data[0] != 0x4B) {
                  await closeRafSafe();
                  if (await partFile.exists()) await partFile.delete();
                  _fail('invalid_server_file');
                  return;
                }
                checkedMagic = true;
              }
            }

            await raf.writeFrom(data);
            _downloadedBytes += data.length;
            _updateTelemetry();
          }
          await raf.flush();
        } finally {
          await closeRafSafe();
          client.close(force: true);
          _activeClient = null;
        }

        existingOffset = _downloadedBytes;
        break;
      }

      if (_cancelRequested) {
        _setPhase(UpdateDownloadPhase.paused, forceNotify: true);
        return;
      }

      if (!await partFile.exists()) {
        _fail('missing_part');
        return;
      }
      final actualLen = await partFile.length();
      if (_totalBytes > 0 && actualLen != _totalBytes) {
        _fail('incomplete_download');
        return;
      }

      if (await finalFile.exists()) {
        await finalFile.delete();
      }
      await partFile.rename(finalFile.path);

      _bytesPerSecond = 0.0;
      _setPhase(UpdateDownloadPhase.verifying, forceNotify: true);
      final valid = await _verifyFinalFile(finalFile, config, currentVersionCode);
      if (!valid) {
        _readyApkPath = null;
        return;
      }

      _markVerified(finalFile, config);
      _readyApkPath = finalFile.path;
      _setPhase(UpdateDownloadPhase.readyToInstall, forceNotify: true);
    } on FileSystemException catch (e) {
      if (_cancelRequested) {
        _setPhase(UpdateDownloadPhase.paused, forceNotify: true);
      } else {
        final msg = e.message.toLowerCase();
        final isLowSpace =
            e.osError?.errorCode == 28 || msg.contains('no space');
        _fail(isLowSpace ? 'low_storage' : 'network_error');
      }
    } catch (_) {
      if (_cancelRequested) {
        _setPhase(UpdateDownloadPhase.paused, forceNotify: true);
      } else {
        _fail('network_error');
      }
    } finally {
      _activeClient?.close(force: true);
      _activeClient = null;
      _busy = false;
    }
  }

  /// Verifies ZIP magic bytes, streamed Isolate SHA-256 (when configured), and
  /// native APK package/version/signature integrity. Deletes [finalFile] ONLY
  /// on confirmed integrity failure.
  Future<bool> _verifyFinalFile(
    File finalFile,
    AppControlConfig config,
    int currentVersionCode,
  ) async {
    if (!await hasZipApkMagicBytes(finalFile.path)) {
      if (await finalFile.exists()) {
        await finalFile.delete().catchError((_) => finalFile);
      }
      _fail('invalid_server_file');
      return false;
    }

    final expectedSha = config.apkSha256;
    if (expectedSha != null && expectedSha.trim().isNotEmpty) {
      final shaRes = await verifyFileSha256Streamed(
        filePath: finalFile.path,
        expectedSha256: expectedSha,
      );
      if (!shaRes.matches) {
        if (await finalFile.exists()) {
          await finalFile.delete().catchError((_) => finalFile);
        }
        _fail('sha256_mismatch');
        return false;
      }
    }

    final verify = await _bridge.verifyDownloadedApk(
      filePath: finalFile.path,
      expectedSha256: expectedSha,
      currentVersionCode: currentVersionCode,
    );
    if (!verify.valid) {
      if (!verify.valid &&
          kDebugMode &&
          verify.reason == 'sha256_mismatch') {
        debugPrint(
          '[InAppUpdater] Native SHA-256 mismatch: '
          'expected=${verify.expectedSha256} actual=${verify.actualSha256}',
        );
      }
      if (_confirmedIntegrityFailures.contains(verify.reason) &&
          await finalFile.exists()) {
        await finalFile.delete().catchError((_) => finalFile);
      }
      _fail(verify.reason);
      return false;
    }
    return true;
  }

  void _markVerified(File file, AppControlConfig config) {
    try {
      final stat = file.statSync();
      _verifiedCacheKey = _taskKey(config);
      _verifiedCacheSize = stat.size;
      _verifiedCacheModified = stat.modified;
    } catch (_) {
      _verifiedCacheKey = null;
    }
  }

  Future<void> installReadyApk() async {
    final path = _readyApkPath;
    if (path == null) {
      final cfg = _activeConfig;
      if (cfg != null) {
        await startOrResume(cfg, currentVersionCode: _currentVersionCode);
      }
      return;
    }
    final allowed = await _bridge.canRequestPackageInstalls();
    if (!allowed) {
      _setPhase(UpdateDownloadPhase.permissionNeeded, forceNotify: true);
      await _bridge.openInstallPermissionSettings();
      return;
    }
    _setPhase(UpdateDownloadPhase.installing, forceNotify: true);
    final ok = await _bridge.installApk(path);
    if (!ok) {
      _fail('install_launch_failed');
    } else {
      _setPhase(UpdateDownloadPhase.readyToInstall, forceNotify: true);
    }
  }

  Future<({HttpClient client, HttpClientResponse response})?>
      _openTrustedStream(Uri startUri, int rangeStart) async {
    var current = startUri;
    for (var hop = 0; hop < 8; hop++) {
      if (!_urlValidator(current)) return null;
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 12);
      try {
        final req = await client
            .getUrl(current)
            .timeout(const Duration(seconds: 15));
        req.followRedirects = false;
        req.headers.set(
          HttpHeaders.acceptHeader,
          'application/vnd.android.package-archive, application/octet-stream, */*',
        );
        req.headers.set(HttpHeaders.acceptEncodingHeader, 'identity');
        if (rangeStart > 0) {
          req.headers.set(HttpHeaders.rangeHeader, 'bytes=$rangeStart-');
        }
        final res = await req.close().timeout(const Duration(seconds: 15));

        if (res.statusCode >= 300 && res.statusCode < 400) {
          final loc = res.headers.value(HttpHeaders.locationHeader);
          await res.drain<void>();
          client.close(force: true);
          if (loc == null || loc.isEmpty) return null;
          current = current.resolve(loc);
          continue;
        }
        return (client: client, response: res);
      } catch (_) {
        client.close(force: true);
        rethrow;
      }
    }
    return null;
  }

  void _updateTelemetry() {
    final now = DateTime.now();
    final dtMs = now.difference(_lastSpeedAt).inMilliseconds;
    if (dtMs >= 250) {
      final dBytes = _downloadedBytes - _lastSpeedBytes;
      final inst = dBytes / (dtMs / 1000.0);
      _bytesPerSecond =
          _bytesPerSecond <= 0 ? inst : (_bytesPerSecond * 0.65 + inst * 0.35);
      _lastSpeedBytes = _downloadedBytes;
      _lastSpeedAt = now;
    }
    if (now.difference(_lastNotifyAt).inMilliseconds >= 180) {
      _lastNotifyAt = now;
      _safeNotify();
    }
  }

  void _setPhase(UpdateDownloadPhase p, {bool forceNotify = false}) {
    _phase = p;
    if (forceNotify) {
      _lastNotifyAt = DateTime.now();
      _safeNotify();
    }
  }

  void _fail(String code) {
    _errorCode = code;
    _bytesPerSecond = 0.0;
    _setPhase(UpdateDownloadPhase.error, forceNotify: true);
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _nativeSub?.cancel();
    _nativeSub = null;
    _activeClient?.close(force: true);
    _activeClient = null;
    super.dispose();
  }
}
