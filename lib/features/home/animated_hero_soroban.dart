import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app_route_observer.dart';
import '../../core/engine/soroban_board.dart';
import '../../core/theme/soroban_theme.dart';
import '../board/soroban_widget.dart';

/// Gently animated display Soroban inside the Home Screen hero card.
///
/// - Advances through natural sequential arithmetic values every **2.7 seconds**
///   (upper heaven beads & lower earth beads gliding with `Curves.easeInOutCubic`,
///   `450ms` per move).
/// - Automatically pauses whenever:
///   1. The Home tab is not active (`isActive == false`).
///   2. Another route is pushed over the Home route (`RouteAware`).
///   3. The app moves to the background (`WidgetsBindingObserver`).
///   4. Accessibility `disableAnimations` is active.
/// - Disposes its finite [Timer] and observers cleanly to prevent leaks and
///   keep `pumpAndSettle()` in widget tests fast and deterministic.
class AnimatedHeroSoroban extends StatefulWidget {
  const AnimatedHeroSoroban({
    super.key,
    required this.theme,
    required this.beadShape,
    required this.maxHeight,
    this.isActive = true,
    this.interval = const Duration(milliseconds: 2700),
  });

  final SorobanThemeData theme;
  final BeadShape beadShape;
  final double maxHeight;
  final bool isActive;
  final Duration interval;

  /// Smooth sequential arithmetic values engaging both heaven and earth beads.
  static const List<int> demoSequence = [
    2026,
    2031,
    2131,
    2631,
    2674,
    7674,
    7254,
    5204,
    2026,
  ];

  @override
  State<AnimatedHeroSoroban> createState() => _AnimatedHeroSorobanState();
}

class _AnimatedHeroSorobanState extends State<AnimatedHeroSoroban>
    with WidgetsBindingObserver, RouteAware {
  Timer? _timer;
  ModalRoute<void>? _subscribedRoute;
  bool _isRouteCurrent = true;
  bool _isAppResumed = true;
  int _seqIndex = 0;
  late SorobanBoard _board =
      SorobanBoard.fromInt(AnimatedHeroSoroban.demoSequence.first, rodCount: 7);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final route = ModalRoute.of(context);
    if (route != _subscribedRoute) {
      if (_subscribedRoute != null) {
        appRouteObserver.unsubscribe(this);
      }
      _subscribedRoute = route;
      if (route != null) {
        appRouteObserver.subscribe(this, route);
        _isRouteCurrent = route.isCurrent;
      }
    }
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant AnimatedHeroSoroban oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.isActive != widget.isActive ||
        oldWidget.interval != widget.interval) {
      _syncTimer();
    }
  }

  @override
  void didPushNext() {
    _isRouteCurrent = false;
    _syncTimer();
  }

  @override
  void didPopNext() {
    _isRouteCurrent = true;
    _syncTimer();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _isAppResumed = state == AppLifecycleState.resumed;
    _syncTimer();
  }

  bool get _shouldRun {
    if (!mounted) return false;
    final disableAnims =
        MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return widget.isActive && _isRouteCurrent && _isAppResumed && !disableAnims;
  }

  void _syncTimer() {
    if (_shouldRun) {
      _scheduleNext();
    } else {
      _timer?.cancel();
      _timer = null;
    }
  }

  void _scheduleNext() {
    _timer?.cancel();
    _timer = Timer(widget.interval, () {
      if (!mounted || !_shouldRun) return;
      _seqIndex = (_seqIndex + 1) % AnimatedHeroSoroban.demoSequence.length;
      setState(() {
        _board = SorobanBoard.fromInt(
          AnimatedHeroSoroban.demoSequence[_seqIndex],
          rodCount: 7,
        );
      });
      _scheduleNext();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _timer = null;
    if (_subscribedRoute != null) {
      appRouteObserver.unsubscribe(this);
    }
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SorobanWidget(
      key: const Key('animated_hero_soroban'),
      board: _board,
      theme: widget.theme,
      beadShape: widget.beadShape,
      interactive: false,
      compact: true,
      showPlaceValues: false,
      showRodDigits: false,
      maxHeight: widget.maxHeight,
      beadAnimationDuration: const Duration(milliseconds: 450),
      beadAnimationCurve: Curves.easeInOutCubic,
    );
  }
}
