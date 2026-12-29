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

/// Safe zero-cost FCM topic listener (`app_control`). Silently no-ops if
/// `google-services.json` is not yet configured so offline builds keep working.
class FcmControlService {
  FcmControlService._();

  static bool _initialized = false;

  static Future<void> initialize({
    required Future<void> Function(AppControlConfig config) onConfigReceived,
  }) async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp();
      _initialized = true;
    } catch (_) {
      // google-services.json not installed yet; fallback HTTPS config.json handles control.
      return;
    }

    try {
      FirebaseMessaging.onBackgroundMessage(abacusMindFcmBackgroundHandler);

      final messaging = FirebaseMessaging.instance;
      // Silent data-only topic subscription requires NO notification permission prompt.
      await messaging.subscribeToTopic(kControlTopic);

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
