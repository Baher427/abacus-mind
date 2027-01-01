import 'control_config.dart';

/// Priority-ordered gate decisions evaluated on startup, resume, and updates.
enum ControlDecision {
  /// Release APK signature does not match the official embedded SHA-256.
  tampered,

  /// Remote maintenance mode is active (`app_enabled == false`).
  maintenance,

  /// Installed version is below `min_version_code`.
  forceUpdate,

  /// Device has stayed offline beyond `offline_grace_days` (default: 10 days)
  /// or rolled the system clock backward past tolerance.
  offlineExpired,

  /// Installed version is below `latest_version_code` and not dismissed.
  optionalUpdate,

  /// Full normal access granted.
  allow,
}

/// Accepts incoming config only when its version is greater than or equal to
/// the locally cached version so stale FCM packets never revert newer state.
bool shouldAcceptIncomingConfig(
  AppControlConfig incoming,
  AppControlConfig current,
) =>
    incoming.configVersion >= current.configVersion;

/// Smart low-request pull guard: fetches `config.json` on first run, when cache
/// is older than 24h, on backward clock jump >6h, or when explicitly forced.
bool shouldPullRemoteConfig({
  required DateTime now,
  required DateTime? lastVerifiedAt,
  bool force = false,
}) {
  if (force || lastVerifiedAt == null) return true;
  final nowUtc = now.toUtc();
  final lastUtc = lastVerifiedAt.toUtc();
  if (nowUtc.isBefore(lastUtc.subtract(kMaxClockRollbackTolerance))) {
    return true;
  }
  return nowUtc.difference(lastUtc) >= kConfigRefreshInterval;
}

/// Pure deterministic decision evaluator matching the agreed priority table.
ControlDecision evaluateControlDecision({
  required AppControlConfig config,
  required int currentVersionCode,
  required bool signatureValid,
  required bool isDebug,
  required DateTime now,
  required DateTime? lastVerifiedAt,
  required DateTime firstSeenAt,
  required DateTime? lastSeenClockAt,
  required int dismissedOptionalVersion,
}) {
  // Priority 0 (Release integrity): block repackaged / tampered APKs.
  if (!isDebug && !signatureValid) {
    return ControlDecision.tampered;
  }

  // Priority 1: Maintenance kill-switch.
  if (!config.appEnabled) {
    return ControlDecision.maintenance;
  }

  // Priority 2: Force Update below minimum supported version.
  if (currentVersionCode < config.minVersionCode) {
    return ControlDecision.forceUpdate;
  }

  // Priority 3: Offline grace verification (default: must verify every 10 days).
  if (config.offlineGraceDays > 0) {
    final nowUtc = now.toUtc();
    final anchor = (lastVerifiedAt ?? firstSeenAt).toUtc();
    final clockRolledBack = lastSeenClockAt != null &&
        nowUtc.isBefore(
          lastSeenClockAt.toUtc().subtract(kMaxClockRollbackTolerance),
        );
    final graceExceeded =
        nowUtc.difference(anchor) >= Duration(days: config.offlineGraceDays);
    if (clockRolledBack || graceExceeded) {
      return ControlDecision.offlineExpired;
    }
  }

  // Priority 4: Optional update dialog (shown once per latest_version_code).
  if (currentVersionCode < config.latestVersionCode &&
      dismissedOptionalVersion < config.latestVersionCode) {
    return ControlDecision.optionalUpdate;
  }

  return ControlDecision.allow;
}
