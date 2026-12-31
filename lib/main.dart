import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/app.dart';
import 'core/control/control_controller.dart';
import 'core/control/control_storage.dart';
import 'core/control/fcm_control_handler.dart';
import 'core/persistence/app_storage.dart';
import 'features/board/soroban_bead_cache.dart';
import 'state/app_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FcmControlService.ensureCoreInitialized();
  await SystemChrome.setPreferredOrientations(const [
    DeviceOrientation.portraitUp,
  ]);
  final storage = await AppStorage.create();
  try {
    await SorobanBeadImageCache.warmUp();
  } catch (_) {
    // Fallback gracefully if headless or asset unavailable.
  }
  final controller = AppController(storage);
  final controlStorage = await ControlStorage.create();
  final controlController = AppControlController(storage: controlStorage);
  await controlController.initialize();
  runApp(
    AbacusMindApp(
      controller: controller,
      controlController: controlController,
      enableOnboarding: true,
    ),
  );
}
