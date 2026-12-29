import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'control_config.dart';

/// Persists cached remote control config, verification timestamps, anti-rollback
/// high-water clock, and dismissed optional update version in SharedPreferences.
class ControlStorage {
  ControlStorage(this._prefs);

  static const _kConfigJson = 'am_ctrl_config_json';
  static const _kLastVerifiedMs = 'am_ctrl_last_verified_ms';
  static const _kFirstSeenMs = 'am_ctrl_first_seen_ms';
  static const _kLastClockMs = 'am_ctrl_last_clock_ms';
  static const _kDismissedVersion = 'am_ctrl_dismissed_version';

  final SharedPreferences _prefs;

  static Future<ControlStorage> create() async {
    final prefs = await SharedPreferences.getInstance();
    return ControlStorage(prefs);
  }

  AppControlConfig loadConfig() {
    final raw = _prefs.getString(_kConfigJson);
    if (raw == null || raw.isEmpty) return AppControlConfig.defaults();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return AppControlConfig.fromJson(decoded);
      }
      if (decoded is Map) {
        return AppControlConfig.fromJson(
          decoded.map((k, v) => MapEntry(k.toString(), v)),
        );
      }
    } catch (_) {
      // Ignore corrupt cache and fall back to safe defaults.
    }
    return AppControlConfig.defaults();
  }

  Future<void> saveConfig(AppControlConfig config) async {
    await _prefs.setString(_kConfigJson, jsonEncode(config.toJson()));
  }

  DateTime? loadLastVerifiedAt() {
    final ms = _prefs.getInt(_kLastVerifiedMs);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  Future<void> saveLastVerifiedAt(DateTime time) async {
    await _prefs.setInt(_kLastVerifiedMs, time.toUtc().millisecondsSinceEpoch);
  }

  Future<DateTime> ensureFirstSeenAt(DateTime now) async {
    final ms = _prefs.getInt(_kFirstSeenMs);
    if (ms != null) {
      return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
    }
    final utc = now.toUtc();
    await _prefs.setInt(_kFirstSeenMs, utc.millisecondsSinceEpoch);
    return utc;
  }

  DateTime? loadLastSeenClockAt() {
    final ms = _prefs.getInt(_kLastClockMs);
    if (ms == null) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);
  }

  /// Updates the observed clock high-water mark only when moving forward so
  /// backward device clock manipulation stays detectable.
  Future<void> recordClockHighWater(DateTime now) async {
    final utc = now.toUtc();
    final prev = loadLastSeenClockAt();
    if (prev == null || utc.isAfter(prev)) {
      await _prefs.setInt(_kLastClockMs, utc.millisecondsSinceEpoch);
    }
  }

  int loadDismissedOptionalVersion() => _prefs.getInt(_kDismissedVersion) ?? 0;

  Future<void> saveDismissedOptionalVersion(int versionCode) async {
    await _prefs.setInt(_kDismissedVersion, versionCode);
  }
}
