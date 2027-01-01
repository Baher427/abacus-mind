import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';

/// Normalizes a SHA-256 hex digest string for case- and whitespace-safe comparison.
String normalizeSha256(String value) => value.trim().toLowerCase();

/// Result of a streamed SHA-256 file verification.
class StreamedSha256Result {
  const StreamedSha256Result({
    required this.matches,
    required this.actualSha256,
    required this.expectedSha256,
  });

  final bool matches;
  final String actualSha256;
  final String expectedSha256;
}

/// Checks whether the first 2 bytes of [filePath] match the ZIP/APK magic bytes
/// (`PK` / `0x50 0x4B`).
Future<bool> hasZipApkMagicBytes(String filePath) async {
  final file = File(filePath);
  if (!await file.exists()) return false;
  RandomAccessFile? raf;
  try {
    raf = await file.open(mode: FileMode.read);
    final len = await raf.length();
    if (len < 2) return false;
    final header = Uint8List(2);
    final read = await raf.readInto(header, 0, 2);
    return read == 2 && header[0] == 0x50 && header[1] == 0x4B;
  } catch (_) {
    return false;
  } finally {
    await raf?.close();
  }
}

/// Computes the lowercase hex SHA-256 digest of [filePath] inside a background
/// isolate using fixed 64 KB chunks so low-memory Android devices never OOM.
Future<String> computeFileSha256Streamed(String filePath) {
  return Isolate.run(() => _hashFileSync(filePath));
}

/// Verifies [filePath] against [expectedSha256] using streamed SHA-256 inside a
/// background isolate. Logs expected vs. actual digests in debug builds only.
Future<StreamedSha256Result> verifyFileSha256Streamed({
  required String filePath,
  required String expectedSha256,
}) async {
  final normalizedExpected = normalizeSha256(expectedSha256);
  final actual = await computeFileSha256Streamed(filePath);
  final matches = actual.isNotEmpty && actual == normalizedExpected;
  if (!matches && kDebugMode) {
    debugPrint(
      '[InAppUpdater] SHA-256 mismatch for $filePath: '
      'expected=$normalizedExpected actual=$actual',
    );
  }
  return StreamedSha256Result(
    matches: matches,
    actualSha256: actual,
    expectedSha256: normalizedExpected,
  );
}

String _hashFileSync(String filePath) {
  final file = File(filePath);
  if (!file.existsSync()) return '';
  final sink = Sha256Sink();
  final buffer = Uint8List(64 * 1024);
  RandomAccessFile? raf;
  try {
    raf = file.openSync(mode: FileMode.read);
    while (true) {
      final read = raf.readIntoSync(buffer);
      if (read <= 0) break;
      sink.add(buffer, 0, read);
    }
    return sink.digestHex();
  } finally {
    raf?.closeSync();
  }
}

/// Pure-Dart incremental FIPS 180-4 / RFC 6234 SHA-256 hasher (zero dependencies).
class Sha256Sink {
  static const List<int> _k = <int>[
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1,
    0x923f82a4, 0xab1c5ed5, 0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3,
    0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174, 0xe49b69c1, 0xefbe4786,
    0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147,
    0x06ca6351, 0x14292967, 0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13,
    0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85, 0xa2bfe8a1, 0xa81a664b,
    0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a,
    0x5b9cca4f, 0x682e6ff3, 0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208,
    0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ];

  int _h0 = 0x6a09e667;
  int _h1 = 0xbb67ae85;
  int _h2 = 0x3c6ef372;
  int _h3 = 0xa54ff53a;
  int _h4 = 0x510e527f;
  int _h5 = 0x9b05688c;
  int _h6 = 0x1f83d9ab;
  int _h7 = 0x5be0cd19;

  final Uint8List _chunk = Uint8List(64);
  final Uint32List _w = Uint32List(64);
  int _chunkPos = 0;
  int _totalBytes = 0;
  bool _finalized = false;

  void add(List<int> data, [int start = 0, int? end]) {
    if (_finalized) {
      throw StateError('Cannot add data after digest has been finalized.');
    }
    final limit = end ?? data.length;
    var offset = start;
    while (offset < limit) {
      final remainingChunk = 64 - _chunkPos;
      final remainingData = limit - offset;
      final toCopy =
          remainingData < remainingChunk ? remainingData : remainingChunk;
      _chunk.setRange(_chunkPos, _chunkPos + toCopy, data, offset);
      _chunkPos += toCopy;
      offset += toCopy;
      _totalBytes += toCopy;
      if (_chunkPos == 64) {
        _compress(_chunk);
        _chunkPos = 0;
      }
    }
  }

  Uint8List digestBytes() {
    if (_finalized) {
      throw StateError('Digest already finalized.');
    }
    _finalized = true;

    final bitLen = _totalBytes * 8;
    _chunk[_chunkPos++] = 0x80;
    if (_chunkPos > 56) {
      _chunk.fillRange(_chunkPos, 64, 0);
      _compress(_chunk);
      _chunkPos = 0;
    }
    _chunk.fillRange(_chunkPos, 56, 0);

    final highBits = (bitLen ~/ 0x100000000) & 0xFFFFFFFF;
    final lowBits = bitLen & 0xFFFFFFFF;
    _writeUint32BE(_chunk, 56, highBits);
    _writeUint32BE(_chunk, 60, lowBits);
    _compress(_chunk);

    final out = Uint8List(32);
    _writeUint32BE(out, 0, _h0);
    _writeUint32BE(out, 4, _h1);
    _writeUint32BE(out, 8, _h2);
    _writeUint32BE(out, 12, _h3);
    _writeUint32BE(out, 16, _h4);
    _writeUint32BE(out, 20, _h5);
    _writeUint32BE(out, 24, _h6);
    _writeUint32BE(out, 28, _h7);
    return out;
  }

  String digestHex() {
    final bytes = digestBytes();
    final sb = StringBuffer();
    for (final b in bytes) {
      sb.write(b.toRadixString(16).padLeft(2, '0'));
    }
    return sb.toString();
  }

  void _compress(Uint8List block) {
    for (var i = 0; i < 16; i++) {
      final j = i * 4;
      _w[i] = ((block[j] << 24) |
              (block[j + 1] << 16) |
              (block[j + 2] << 8) |
              block[j + 3]) &
          0xFFFFFFFF;
    }
    for (var i = 16; i < 64; i++) {
      final x = _w[i - 15];
      final y = _w[i - 2];
      final s0 = _rotr(x, 7) ^ _rotr(x, 18) ^ (x >> 3);
      final s1 = _rotr(y, 17) ^ _rotr(y, 19) ^ (y >> 10);
      _w[i] = (_w[i - 16] + s0 + _w[i - 7] + s1) & 0xFFFFFFFF;
    }

    var a = _h0;
    var b = _h1;
    var c = _h2;
    var d = _h3;
    var e = _h4;
    var f = _h5;
    var g = _h6;
    var h = _h7;

    for (var i = 0; i < 64; i++) {
      final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
      final ch = (e & f) ^ ((~e & 0xFFFFFFFF) & g);
      final temp1 = (h + s1 + ch + _k[i] + _w[i]) & 0xFFFFFFFF;
      final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
      final maj = (a & b) ^ (a & c) ^ (b & c);
      final temp2 = (s0 + maj) & 0xFFFFFFFF;

      h = g;
      g = f;
      f = e;
      e = (d + temp1) & 0xFFFFFFFF;
      d = c;
      c = b;
      b = a;
      a = (temp1 + temp2) & 0xFFFFFFFF;
    }

    _h0 = (_h0 + a) & 0xFFFFFFFF;
    _h1 = (_h1 + b) & 0xFFFFFFFF;
    _h2 = (_h2 + c) & 0xFFFFFFFF;
    _h3 = (_h3 + d) & 0xFFFFFFFF;
    _h4 = (_h4 + e) & 0xFFFFFFFF;
    _h5 = (_h5 + f) & 0xFFFFFFFF;
    _h6 = (_h6 + g) & 0xFFFFFFFF;
    _h7 = (_h7 + h) & 0xFFFFFFFF;
  }

  static int _rotr(int x, int n) =>
      (((x & 0xFFFFFFFF) >> n) | ((x << (32 - n)) & 0xFFFFFFFF)) & 0xFFFFFFFF;

  static void _writeUint32BE(Uint8List dst, int offset, int value) {
    dst[offset] = (value >> 24) & 0xFF;
    dst[offset + 1] = (value >> 16) & 0xFF;
    dst[offset + 2] = (value >> 8) & 0xFF;
    dst[offset + 3] = value & 0xFF;
  }
}
