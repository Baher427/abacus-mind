import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'control_config.dart';
import 'platform_security_bridge.dart';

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

class _ChunkMeta {
  _ChunkMeta({
    required this.start,
    required this.end,
    required this.written,
  });

  final int start;
  final int end;
  int written;

  int get total => end - start + 1;
  bool get isDone => written >= total;

  Map<String, dynamic> toJson() => {
        'start': start,
        'end': end,
        'written': written,
      };

  factory _ChunkMeta.fromJson(Map<String, dynamic> j) => _ChunkMeta(
        start: (j['start'] as num).toInt(),
        end: (j['end'] as num).toInt(),
        written: (j['written'] as num).toInt(),
      );
}

/// Hardened multi-part resumable in-app APK updater:
/// - **Trusted HTTPS allowlist** checked on the initial URL AND every redirect hop.
/// - **4-chunk parallel HTTP Range downloads** with graceful single-stream fallback.
/// - **True pause & resume** backed by `.meta.json` byte-offset checkpoints.
/// - **3-layer post-download verification**: exact byte size, full SHA-256 hash,
///   plus native Android package-name, anti-downgrade versionCode, and official
///   signing certificate verification.
class InAppUpdater extends ChangeNotifier {
  InAppUpdater({
    required this._bridge,
    Future<Directory> Function()? cacheDirProvider,
    bool Function(Uri uri)? urlValidator,
    this.chunkCount = 4,
    this.minChunkThresholdBytes = 2 * 1024 * 1024,
  })  : _cacheDirProvider = cacheDirProvider ?? _defaultUpdatesDir,
        _urlValidator = urlValidator ?? ((u) => isTrustedUpdateUrl(u.toString()));

  final PlatformSecurityBridge _bridge;
  final Future<Directory> Function() _cacheDirProvider;
  final bool Function(Uri uri) _urlValidator;
  final int chunkCount;
  final int minChunkThresholdBytes;

  UpdateDownloadPhase _phase = UpdateDownloadPhase.idle;
  int _downloadedBytes = 0;
  int _totalBytes = 0;
  double _bytesPerSecond = 0.0;
  bool _multiPartActive = false;
  String? _errorCode;
  String? _readyApkPath;
  AppControlConfig? _activeConfig;
  int _currentVersionCode = 1;

  bool _cancelRequested = false;
  bool _busy = false;
  final List<HttpClient> _activeClients = [];
  DateTime _lastNotifyAt = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastSpeedAt = DateTime.now();
  int _lastSpeedBytes = 0;

  UpdateDownloadPhase get phase => _phase;
  int get downloadedBytes => _downloadedBytes;
  int get totalBytes => _totalBytes;
  double get percent =>
      _totalBytes > 0 ? (_downloadedBytes / _totalBytes).clamp(0.0, 1.0) : 0.0;
  double get bytesPerSecond => _bytesPerSecond;
  bool get multiPartActive => _multiPartActive;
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

  /// Cleans stale downloaded APKs for versions <= [currentVersionCode].
  Future<void> cleanupStaleFiles(int currentVersionCode) async {
    _currentVersionCode = currentVersionCode;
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
    _cancelRequested = true;
    for (final c in List<HttpClient>.from(_activeClients)) {
      c.close(force: true);
    }
    _activeClients.clear();
    _bytesPerSecond = 0.0;
    _setPhase(UpdateDownloadPhase.paused, forceNotify: true);
  }

  Future<void> onAppResumed() async {
    if (_phase == UpdateDownloadPhase.permissionNeeded &&
        _readyApkPath != null) {
      final allowed = await _bridge.canRequestPackageInstalls();
      if (allowed) {
        _setPhase(UpdateDownloadPhase.readyToInstall, forceNotify: true);
      }
    }
  }

  Future<void> startOrResume(
    AppControlConfig config, {
    required int currentVersionCode,
  }) async {
    if (_busy) return;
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
      final partFile =
          File('${dir.path}${Platform.pathSeparator}update_v$targetVer.apk.part');
      final finalFile =
          File('${dir.path}${Platform.pathSeparator}update_v$targetVer.apk');
      final metaFile =
          File('${dir.path}${Platform.pathSeparator}update_v$targetVer.meta.json');

      // Reuse already-verified APK if intact.
      if (await finalFile.exists()) {
        _setPhase(UpdateDownloadPhase.verifying, forceNotify: true);
        final ok = await _bridge.verifyDownloadedApk(
          filePath: finalFile.path,
          expectedSha256: config.apkSha256,
          currentVersionCode: currentVersionCode,
        );
        if (ok.valid) {
          _readyApkPath = finalFile.path;
          _totalBytes = await finalFile.length();
          _downloadedBytes = _totalBytes;
          _setPhase(UpdateDownloadPhase.readyToInstall, forceNotify: true);
          return;
        }
      }

      // Resolve redirects manually, validating EVERY hop against allowlist.
      final probe = await _probeUrl(initialUri);
      if (_cancelRequested) {
        _setPhase(UpdateDownloadPhase.paused, forceNotify: true);
        return;
      }
      if (probe == null) {
        _fail('probe_failed');
        return;
      }

      final resolvedUri = probe.finalUri;
      final totalLen = (config.apkSizeBytes != null && config.apkSizeBytes! > 0)
          ? config.apkSizeBytes!
          : probe.contentLength;
      if (probe.contentLength > 0 &&
          config.apkSizeBytes != null &&
          probe.contentLength != config.apkSizeBytes) {
        _fail('size_mismatch');
        return;
      }

      _totalBytes = totalLen;
      final canChunk =
          probe.acceptRanges && totalLen >= minChunkThresholdBytes && chunkCount > 1;
      _multiPartActive = canChunk;

      if (canChunk) {
        final chunks = await _loadOrInitChunks(
          metaFile: metaFile,
          partFile: partFile,
          apkUrl: rawUrl.trim(),
          totalBytes: totalLen,
        );
        _downloadedBytes = chunks.fold(0, (sum, c) => sum + c.written);
        _lastSpeedBytes = _downloadedBytes;
        _lastSpeedAt = DateTime.now();
        _setPhase(UpdateDownloadPhase.downloading, forceNotify: true);

        await _downloadChunksParallel(
          resolvedUri: resolvedUri,
          partFile: partFile,
          metaFile: metaFile,
          apkUrl: rawUrl.trim(),
          totalBytes: totalLen,
          chunks: chunks,
        );
      } else {
        _downloadedBytes = 0;
        _lastSpeedBytes = 0;
        _lastSpeedAt = DateTime.now();
        _setPhase(UpdateDownloadPhase.downloading, forceNotify: true);

        await _downloadSingleStream(
          resolvedUri: resolvedUri,
          partFile: partFile,
        );
      }

      if (_cancelRequested) {
        _setPhase(UpdateDownloadPhase.paused, forceNotify: true);
        return;
      }

      // Final exact byte-size guard before verification.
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
      if (await metaFile.exists()) {
        await metaFile.delete();
      }

      _bytesPerSecond = 0.0;
      _setPhase(UpdateDownloadPhase.verifying, forceNotify: true);
      final verify = await _bridge.verifyDownloadedApk(
        filePath: finalFile.path,
        expectedSha256: config.apkSha256,
        currentVersionCode: currentVersionCode,
      );
      if (!verify.valid) {
        if (await finalFile.exists()) {
          await finalFile.delete().catchError((_) => finalFile);
        }
        _readyApkPath = null;
        _fail(verify.reason);
        return;
      }

      _readyApkPath = finalFile.path;
      _setPhase(UpdateDownloadPhase.readyToInstall, forceNotify: true);
    } catch (_) {
      if (_cancelRequested) {
        _setPhase(UpdateDownloadPhase.paused, forceNotify: true);
      } else {
        _fail('network_error');
      }
    } finally {
      for (final c in List<HttpClient>.from(_activeClients)) {
        c.close(force: true);
      }
      _activeClients.clear();
      _busy = false;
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
      // Allow re-tapping install if user cancels the Android package installer.
      _setPhase(UpdateDownloadPhase.readyToInstall, forceNotify: true);
    }
  }

  Future<({Uri finalUri, int contentLength, bool acceptRanges})?> _probeUrl(
    Uri startUri,
  ) async {
    var current = startUri;
    for (var hop = 0; hop < 8; hop++) {
      if (!_urlValidator(current)) return null;
      final client = _newClient();
      try {
        final req = await client
            .getUrl(current)
            .timeout(const Duration(seconds: 12));
        req.followRedirects = false;
        req.headers.set(HttpHeaders.rangeHeader, 'bytes=0-0');
        final res = await req.close().timeout(const Duration(seconds: 12));

        if (res.statusCode >= 300 && res.statusCode < 400) {
          final loc = res.headers.value(HttpHeaders.locationHeader);
          await res.drain<void>();
          if (loc == null || loc.isEmpty) return null;
          current = current.resolve(loc);
          continue;
        }

        final acceptRanges =
            (res.headers.value(HttpHeaders.acceptRangesHeader) ?? '')
                    .toLowerCase()
                    .contains('bytes') ||
                res.statusCode == HttpStatus.partialContent;

        var total = -1;
        final contentRange = res.headers.value(HttpHeaders.contentRangeHeader);
        if (contentRange != null) {
          final slash = contentRange.lastIndexOf('/');
          if (slash != -1) {
            total = int.tryParse(contentRange.substring(slash + 1).trim()) ?? -1;
          }
        }
        if (total <= 0) {
          total = res.contentLength;
        }
        await res.drain<void>();

        if (res.statusCode == HttpStatus.ok ||
            res.statusCode == HttpStatus.partialContent) {
          return (
            finalUri: current,
            contentLength: total,
            acceptRanges: acceptRanges && total > 0,
          );
        }
        return null;
      } finally {
        _disposeClient(client);
      }
    }
    return null;
  }

  Future<List<_ChunkMeta>> _loadOrInitChunks({
    required File metaFile,
    required File partFile,
    required String apkUrl,
    required int totalBytes,
  }) async {
    if (await metaFile.exists() && await partFile.exists()) {
      try {
        final raw = jsonDecode(await metaFile.readAsString());
        if (raw is Map<String, dynamic> &&
            raw['apkUrl'] == apkUrl &&
            raw['totalBytes'] == totalBytes &&
            raw['chunks'] is List) {
          final parsed = (raw['chunks'] as List)
              .whereType<Map<String, dynamic>>()
              .map(_ChunkMeta.fromJson)
              .toList();
          final fileLen = await partFile.length();
          if (parsed.isNotEmpty && fileLen == totalBytes) {
            return parsed;
          }
        }
      } catch (_) {}
    }

    // Pre-allocate exact sparse size for parallel random-access writes.
    final raf = await partFile.open(mode: FileMode.write);
    await raf.truncate(totalBytes);
    await raf.close();

    final count = chunkCount.clamp(2, 6);
    final chunkSize = (totalBytes / count).ceil();
    final chunks = <_ChunkMeta>[];
    for (var i = 0; i < count; i++) {
      final start = i * chunkSize;
      if (start >= totalBytes) break;
      final end = ((i + 1) * chunkSize - 1).clamp(start, totalBytes - 1);
      chunks.add(_ChunkMeta(start: start, end: end, written: 0));
    }
    await _saveChunksMeta(metaFile, apkUrl, totalBytes, chunks);
    return chunks;
  }

  Future<void> _saveChunksMeta(
    File metaFile,
    String apkUrl,
    int totalBytes,
    List<_ChunkMeta> chunks,
  ) async {
    try {
      await metaFile.writeAsString(
        jsonEncode({
          'apkUrl': apkUrl,
          'totalBytes': totalBytes,
          'chunks': chunks.map((c) => c.toJson()).toList(),
        }),
        flush: false,
      );
    } catch (_) {}
  }

  Future<void> _downloadChunksParallel({
    required Uri resolvedUri,
    required File partFile,
    required File metaFile,
    required String apkUrl,
    required int totalBytes,
    required List<_ChunkMeta> chunks,
  }) async {
    Future<void> writeMetaChain = Future.value();
    void scheduleMetaSave() {
      writeMetaChain = writeMetaChain.then(
        (_) => _saveChunksMeta(metaFile, apkUrl, totalBytes, chunks),
      );
    }

    await Future.wait(
      chunks.map((chunk) async {
        if (chunk.isDone || _cancelRequested) return;
        for (var attempt = 0; attempt < 3; attempt++) {
          if (_cancelRequested || chunk.isDone) return;
          final client = _newClient();
          RandomAccessFile? raf;
          try {
            final startOffset = chunk.start + chunk.written;
            final req = await client
                .getUrl(resolvedUri)
                .timeout(const Duration(seconds: 15));
            req.followRedirects = false;
            req.headers.set(
              HttpHeaders.rangeHeader,
              'bytes=$startOffset-${chunk.end}',
            );
            final res = await req.close().timeout(const Duration(seconds: 15));
            if (res.statusCode != HttpStatus.partialContent &&
                res.statusCode != HttpStatus.ok) {
              await res.drain<void>();
              throw HttpException('Bad status ${res.statusCode}');
            }

            raf = await partFile.open(mode: FileMode.writeOnly);
            await raf.setPosition(startOffset);
            var sinceMeta = 0;

            await for (final data in res) {
              if (_cancelRequested) break;
              final remaining = chunk.total - chunk.written;
              final take = data.length > remaining ? remaining : data.length;
              if (take <= 0) break;
              await raf.writeFrom(data, 0, take);
              chunk.written += take;
              _downloadedBytes += take;
              sinceMeta += take;
              _updateTelemetry();
              if (sinceMeta >= 256 * 1024) {
                sinceMeta = 0;
                scheduleMetaSave();
              }
            }
            await raf.flush();
            scheduleMetaSave();
            if (chunk.isDone || _cancelRequested) return;
          } catch (_) {
            if (_cancelRequested || attempt == 2) rethrow;
            await Future<void>.delayed(Duration(milliseconds: 400 * (attempt + 1)));
          } finally {
            await raf?.close();
            _disposeClient(client);
          }
        }
      }),
    );
    await writeMetaChain;
  }

  Future<void> _downloadSingleStream({
    required Uri resolvedUri,
    required File partFile,
  }) async {
    final client = _newClient();
    IOSink? sink;
    try {
      final req = await client
          .getUrl(resolvedUri)
          .timeout(const Duration(seconds: 15));
      req.followRedirects = false;
      final res = await req.close().timeout(const Duration(seconds: 15));
      if (res.statusCode != HttpStatus.ok) {
        await res.drain<void>();
        throw HttpException('Bad status ${res.statusCode}');
      }
      if (_totalBytes <= 0 && res.contentLength > 0) {
        _totalBytes = res.contentLength;
      }
      sink = partFile.openWrite();
      await for (final data in res) {
        if (_cancelRequested) break;
        sink.add(data);
        _downloadedBytes += data.length;
        _updateTelemetry();
      }
      await sink.flush();
    } finally {
      await sink?.close();
      _disposeClient(client);
    }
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
      notifyListeners();
    }
  }

  HttpClient _newClient() {
    final c = HttpClient()..connectionTimeout = const Duration(seconds: 12);
    _activeClients.add(c);
    return c;
  }

  void _disposeClient(HttpClient c) {
    _activeClients.remove(c);
    c.close(force: true);
  }

  void _setPhase(UpdateDownloadPhase p, {bool forceNotify = false}) {
    _phase = p;
    if (forceNotify) {
      _lastNotifyAt = DateTime.now();
      notifyListeners();
    }
  }

  void _fail(String code) {
    _errorCode = code;
    _bytesPerSecond = 0.0;
    _setPhase(UpdateDownloadPhase.error, forceNotify: true);
  }
}
