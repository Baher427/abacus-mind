import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../../app/app_route_observer.dart';
import '../../core/engine/soroban_board.dart';
import '../../core/theme/soroban_theme.dart';
import '../../core/theme/stickers_catalog.dart';
import '../board/soroban_widget.dart';

/// Gently animated display Soroban inside the Home Screen hero card.
///
/// - Displays the user's live equipped stickers (`placedStickers` / legacy
///   single sticker) right on the Home Soroban!
/// - Starts at **`2027`** and glides through randomized natural Soroban
///   numbers across **`2027..3030`** every **2.7 seconds** (`450ms`,
///   `Curves.easeInOutCubic`).
/// - Automatically pauses whenever Home tab is inactive, covered by a pushed
///   route (`RouteAware`), app is backgrounded (`WidgetsBindingObserver`), or
///   `disableAnimations` is active.
class AnimatedHeroSoroban extends StatefulWidget {
  const AnimatedHeroSoroban({
    super.key,
    required this.theme,
    required this.beadShape,
    required this.maxHeight,
    this.placedStickers = const [],
    this.stickerId,
    this.stickerPlacement,
    this.stickerOpacity,
    this.isActive = true,
    this.interval = const Duration(milliseconds: 2700),
  });

  final SorobanThemeData theme;
  final BeadShape beadShape;
  final double maxHeight;
  final List<PlacedSticker> placedStickers;
  final String? stickerId;
  final StickerPlacement? stickerPlacement;
  final double? stickerOpacity;
  final bool isActive;
  final Duration interval;

  static const int minDemoValue = 2027;
  static const int maxDemoValue = 3030;

  @override
  State<AnimatedHeroSoroban> createState() => _AnimatedHeroSorobanState();
}

class _AnimatedHeroSorobanState extends State<AnimatedHeroSoroban>
    with WidgetsBindingObserver, RouteAware {
  final Random _rng = Random();
  Timer? _timer;
  ModalRoute<void>? _subscribedRoute;
  bool _isRouteCurrent = true;
  bool _isAppResumed = true;
  int _stepCount = 0;
  int _currentValue = AnimatedHeroSoroban.minDemoValue;
  late SorobanBoard _board =
      SorobanBoard.fromInt(AnimatedHeroSoroban.minDemoValue, rodCount: 7);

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

  int _nextValue() {
    _stepCount++;
    // Smooth milestone stops on 3030 and back to 2027, with natural random
    // intermediate Soroban values strictly inside [2027, 3030].
    if (_stepCount % 7 == 0) {
      return _currentValue == AnimatedHeroSoroban.maxDemoValue
          ? AnimatedHeroSoroban.minDemoValue
          : AnimatedHeroSoroban.maxDemoValue;
    }
    const span =
        AnimatedHeroSoroban.maxDemoValue - AnimatedHeroSoroban.minDemoValue + 1;
    var candidate = AnimatedHeroSoroban.minDemoValue + _rng.nextInt(span);
    if (candidate == _currentValue) {
      candidate = AnimatedHeroSoroban.minDemoValue +
          ((candidate - AnimatedHeroSoroban.minDemoValue + 137) % span);
    }
    return candidate;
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
      final next = _nextValue();
      _currentValue = next;
      setState(() {
        _board = SorobanBoard.fromInt(next, rodCount: 7);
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
      placedStickersOverride: widget.placedStickers,
      stickerIdOverride: widget.stickerId,
      stickerPlacementOverride: widget.stickerPlacement,
      stickerOpacityOverride: widget.stickerOpacity,
      maxHeight: widget.maxHeight,
      beadAnimationDuration: const Duration(milliseconds: 450),
      beadAnimationCurve: Curves.easeInOutCubic,
    );
  }
}
