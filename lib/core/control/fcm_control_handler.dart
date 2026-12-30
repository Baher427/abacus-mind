import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/widgets.dart';

import 'control_config.dart';
import 'control_evaluator.dart';
import 'control_storage.dart';

/// Background / terminated isolate handler for silent `app_control` FCM payloads.
@pragma('vm:entry-point')
Future<void> abacusMindFcmBackgroundHandler(RemoteMessage message) async {
  try {
    WidgetsFlutterBinding.ensureInitialized();
    if (message.data.isEmpty) return;
    final incoming = AppControlConfig.fromJson(
      Map<String, dynamic>.from(message.data),
    );
    final storage = await ControlStorage.create();
    final current = storage.loadConfig();
    if (shouldAcceptIncomingConfig(incoming, current)) {
      final now = DateTime.now().toUtc();
      await storage.saveConfig(incoming);
      await storage.saveLastVerifiedAt(now);
      await storage.recordClockHighWater(now);
    }
  } catch (_) {
    // Keep background isolate resilient if payload is malformed.
  }
}

/// Safe zero-cost FCM topic listener (`app_control`). Registers the background
/// isolate handler early and automatically re-subscribes on token refresh.
class FcmControlService {
  FcmControlService._();

  static bool _coreReady = false;
  static bool _listenersReady = false;

  /// Call as early as possible in `main()` so terminated/background FCM data
  /// messages always have a registered handler.
  static Future<void> ensureCoreInitialized() async {
    if (_coreReady) return;
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(abacusMindFcmBackgroundHandler);
      _coreReady = true;
    } catch (_) {
      // Safe fallback when Play Services or google-services.json is unavailable.
    }
  }

  static Future<void> initialize({
    required Future<void> Function(AppControlConfig config) onConfigReceived,
  }) async {
    await ensureCoreInitialized();
    if (!_coreReady || _listenersReady) return;
    _listenersReady = true;

    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.subscribeToTopic(kControlTopic);

      // Re-subscribe whenever FCM rotates the device registration token.
      messaging.onTokenRefresh.listen((_) async {
        try {
          await messaging.subscribeToTopic(kControlTopic);
        } catch (_) {}
      });

      FirebaseMessaging.onMessage.listen((message) async {
        if (message.data.isEmpty) return;
        final cfg = AppControlConfig.fromJson(
          Map<String, dynamic>.from(message.data),
        );
        await onConfigReceived(cfg);
      });

      final initial = await messaging.getInitialMessage();
      if (initial != null && initial.data.isNotEmpty) {
        final cfg = AppControlConfig.fromJson(
          Map<String, dynamic>.from(initial.data),
        );
        await onConfigReceived(cfg);
      }
    } catch (_) {
      // Gracefully ignore FCM setup errors on devices without Play Services.
    }
  }
}
