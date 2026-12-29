import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Forces Landscape orientation while one or more Soroban play/sandbox screens
/// are active, and restores Portrait ONLY when the last guarded screen disposes.
///
/// Reference counting prevents a brief Portrait flash during `pushReplacement`
/// or overlapping route transitions.
class LandscapeGuard extends StatefulWidget {
  const LandscapeGuard({super.key, required this.child});

  final Widget child;

  /// Whether any Landscape-guarded screen is currently mounted.
  static bool get hasActiveGuard => _LandscapeGuardState._activeCount > 0;

  /// Exposed for unit/widget tests verifying overlapping guard lifecycles.
  @visibleForTesting
  static int get debugActiveCount => _LandscapeGuardState._activeCount;

  @override
  State<LandscapeGuard> createState() => _LandscapeGuardState();
}

class _LandscapeGuardState extends State<LandscapeGuard> {
  static int _activeCount = 0;

  @override
  void initState() {
    super.initState();
    _activeCount++;
    SystemChrome.setPreferredOrientations(const [
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  @override
  void dispose() {
    _activeCount = (_activeCount - 1).clamp(0, 999);
    if (_activeCount == 0) {
      SystemChrome.setPreferredOrientations(const [
        DeviceOrientation.portraitUp,
      ]);
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
