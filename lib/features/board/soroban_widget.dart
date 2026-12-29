import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/engine/soroban_rod.dart';
import '../../core/theme/soroban_theme.dart';
import '../../core/theme/stickers_catalog.dart';
import '../../shared/widgets/app_scope.dart';
import 'soroban_backdrop.dart';
import 'soroban_bead_sprite.dart';

export 'soroban_bead_sprite.dart' show beadSpriteAsset, kSorobanImageAssets;

class _BoardMetrics {
  const _BoardMetrics({
    required this.rodCount,
    required this.rodW,
    required this.boardInnerW,
    required this.boardInnerH,
    required this.heavenDeckH,
    required this.beamH,
    required this.beadH,
    required this.heavenTravel,
    required this.earthSlotGap,
    required this.earthDeckTop,
  });

  final int rodCount;
  final double rodW;
  final double boardInnerW;
  final double boardInnerH;
  final double heavenDeckH;
  final double beamH;
  final double beadH;
  final double heavenTravel;
  final double earthSlotGap;
  final double earthDeckTop;
}

class _PointerBeadSession {
  _PointerBeadSession({
    required this.rodIndex,
    required this.isHeaven,
    required this.earthIndex,
    required this.initiallyActive,
    required this.startLocal,
    required this.anchorY,
    required this.lastTime,
  }) : lastY = startLocal.dy;

  final int rodIndex;
  final bool isHeaven;
  final int earthIndex; // 0..3
  bool initiallyActive;
  final Offset startLocal;
  double anchorY;
  double liveDeltaY = 0.0;
  double velocityY = 0.0;
  Duration lastTime;
  double lastY;
  bool committedOnImpact = false;
}

/// High-performance 60–120 FPS Japanese Soroban board:
/// - **Zero `saveLayer`**: direct GPU-shader sprite tinting in [SorobanBeadSprite].
/// - **Isolated repaints**: static [SorobanBackdrop] sits in its own [RepaintBoundary],
///   and finger-drag motion updates only the beads overlay via [_dragTick].
/// - **Realistic continuous slide physics**: no tap-to-toggle, strict single-rod
///   finger lock, `>= 32%` / `240 px/s` auto-glide on release, `>= 90%` beam impact
///   commit with seamless pull-back, and multi-finger `_latestBoard` tracking.
class SorobanWidget extends StatefulWidget {
  const SorobanWidget({
    super.key,
    required this.board,
    required this.theme,
    this.beadShape = BeadShape.biconical,
    this.onBoardChanged,
    this.onBeadMoved,
    this.onBeadMovedDirection,
    this.onQuickClear,
    this.showPlaceValues = true,
    this.showRodDigits = true,
    this.highlightRods = const {},
    this.interactive = true,
    this.maxHeight = 460,
    this.compact = false,
    this.stickerIdOverride,
    this.stickerPlacementOverride,
    this.stickerOpacityOverride,
    this.placedStickersOverride,
    this.beadAnimationDuration = const Duration(milliseconds: 68),
    this.beadAnimationCurve = Curves.easeOutCubic,
  });

  final SorobanBoard board;
  final SorobanThemeData theme;
  final BeadShape beadShape;
  final ValueChanged<SorobanBoard>? onBoardChanged;
  final VoidCallback? onBeadMoved;
  final ValueChanged<bool>? onBeadMovedDirection;
  final VoidCallback? onQuickClear;
  final bool showPlaceValues;
  final bool showRodDigits;
  final Set<int> highlightRods;
  final bool interactive;
  final double maxHeight;
  final bool compact;
  final String? stickerIdOverride;
  final StickerPlacement? stickerPlacementOverride;
  final double? stickerOpacityOverride;
  final List<PlacedSticker>? placedStickersOverride;
  final Duration beadAnimationDuration;
  final Curve beadAnimationCurve;

  @override
  State<SorobanWidget> createState() => _SorobanWidgetState();
}

class _SorobanWidgetState extends State<SorobanWidget> {
  final Map<int, _PointerBeadSession> _sessions = {};
  final ValueNotifier<int> _dragTick = ValueNotifier<int>(0);
  _BoardMetrics? _metrics;
  late SorobanBoard _latestBoard;

  @override
  void initState() {
    super.initState();
    _latestBoard = widget.board;
  }

  @override
  void didUpdateWidget(covariant SorobanWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
    _latestBoard = widget.board;
    if (oldWidget.board.rodCount != widget.board.rodCount ||
        !widget.interactive) {
      _sessions.clear();
    }
  }

  @override
  void dispose() {
    _dragTick.dispose();
    super.dispose();
  }

  void _emit(SorobanBoard next, {bool movingUp = true}) {
    if (!widget.interactive || next == _latestBoard) return;
    _latestBoard = next;
    if (widget.onBeadMovedDirection != null) {
      widget.onBeadMovedDirection!(movingUp);
    } else {
      widget.onBeadMoved?.call();
    }
    widget.onBoardChanged?.call(next);
  }

  int _closestEarthIndex(double localY, SorobanRod rod, _BoardMetrics m) {
    var bestIdx = 0;
    var bestDist = double.infinity;
    for (var b = 0; b < 4; b++) {
      final top = m.earthDeckTop +
          b * m.beadH +
          (rod.isEarthBeadActive(b) ? 0.0 : m.earthSlotGap);
      final center = top + m.beadH / 2;
      final dist = (localY - center).abs();
      if (dist < bestDist) {
        bestDist = dist;
        bestIdx = b;
      }
    }
    return bestIdx;
  }

  void _commitSessionDirection(_PointerBeadSession session) {
    final movingUp = !session.initiallyActive;
    if (session.isHeaven) {
      _emit(
        _latestBoard.setHeaven(session.rodIndex, movingUp),
        movingUp: movingUp,
      );
    } else {
      final targetCount =
          movingUp ? (session.earthIndex + 1) : session.earthIndex;
      _emit(
        _latestBoard.setEarthCount(session.rodIndex, targetCount),
        movingUp: movingUp,
      );
    }
  }

  void _onPointerDown(PointerDownEvent e) {
    if (!widget.interactive) return;
    final m = _metrics;
    if (m == null) return;

    final local = e.localPosition;
    final rodIndex = (local.dx / m.rodW).floor().clamp(0, m.rodCount - 1);
    final rod = _latestBoard.rods[rodIndex];
    final isHeaven = local.dy < m.heavenDeckH + m.beamH * 0.45;
    final earthIndex = isHeaven ? 0 : _closestEarthIndex(local.dy, rod, m);
    final initiallyActive =
        isHeaven ? rod.heavenActive : rod.isEarthBeadActive(earthIndex);

    _sessions[e.pointer] = _PointerBeadSession(
      rodIndex: rodIndex,
      isHeaven: isHeaven,
      earthIndex: earthIndex,
      initiallyActive: initiallyActive,
      startLocal: local,
      anchorY: local.dy,
      lastTime: e.timeStamp,
    );
    _dragTick.value++;
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (!widget.interactive) return;
    final m = _metrics;
    final session = _sessions[e.pointer];
    if (m == null || session == null) return;

    final local = e.localPosition;
    final dtSec = (e.timeStamp - session.lastTime).inMicroseconds / 1e6;
    if (dtSec > 0.0005) {
      final instV = (local.dy - session.lastY) / dtSec;
      session.velocityY = session.velocityY * 0.4 + instV * 0.6;
    }
    session.lastY = local.dy;
    session.lastTime = e.timeStamp;

    // Strict single-rod finger lock: never disturb neighboring rods on horizontal drift.
    final dy = local.dy - session.anchorY;
    final travel = session.isHeaven ? m.heavenTravel : m.earthSlotGap;
    final double clampedDy;
    if (session.isHeaven) {
      clampedDy = session.initiallyActive
          ? dy.clamp(-travel, 0.0)
          : dy.clamp(0.0, travel);
    } else {
      clampedDy = session.initiallyActive
          ? dy.clamp(0.0, travel)
          : dy.clamp(-travel, 0.0);
    }

    final progress = travel > 0 ? (clampedDy.abs() / travel) : 0.0;
    if (progress >= 0.90) {
      _commitSessionDirection(session);
      session.initiallyActive = !session.initiallyActive;
      session.committedOnImpact = true;
      session.anchorY = local.dy;
      session.liveDeltaY = 0.0;
    } else {
      session.liveDeltaY = clampedDy;
      if (clampedDy.abs() > 1.0) {
        session.committedOnImpact = false;
      }
    }
    _dragTick.value++;
  }

  void _onPointerUp(PointerUpEvent e) {
    final session = _sessions.remove(e.pointer);
    final m = _metrics;
    if (session != null &&
        m != null &&
        widget.interactive &&
        session.liveDeltaY.abs() > 0.0) {
      final travel = session.isHeaven ? m.heavenTravel : m.earthSlotGap;
      final progress = travel > 0 ? (session.liveDeltaY.abs() / travel) : 0.0;
      final needsDownward = (session.isHeaven && !session.initiallyActive) ||
          (!session.isHeaven && session.initiallyActive);
      final flickInTargetDir = needsDownward
          ? (session.velocityY > 240.0 && session.liveDeltaY >= 5.0)
          : (session.velocityY < -240.0 && session.liveDeltaY <= -5.0);

      if (progress >= 0.32 || flickInTargetDir) {
        _commitSessionDirection(session);
      }
    }
    _dragTick.value++;
  }

  void _onPointerCancel(PointerCancelEvent e) {
    if (_sessions.remove(e.pointer) != null) {
      _dragTick.value++;
    }
  }

  ({bool isTouched, double liveDeltaY}) _beadTouchState(
    int rodIndex, {
    required bool isHeaven,
    int earthIndex = 0,
    required SorobanRod rod,
  }) {
    var touched = false;
    var deltaY = 0.0;
    for (final s in _sessions.values) {
      if (s.rodIndex != rodIndex) continue;
      if (s.isHeaven && isHeaven) {
        touched = true;
        deltaY = s.liveDeltaY;
        break;
      }
      if (!s.isHeaven && !isHeaven) {
        if (s.committedOnImpact && s.liveDeltaY == 0.0) {
          if (earthIndex == s.earthIndex) {
            touched = true;
            break;
          }
          continue;
        }
        if (!s.initiallyActive &&
            earthIndex >= rod.earthActiveCount &&
            earthIndex <= s.earthIndex) {
          touched = true;
          deltaY = s.liveDeltaY;
          break;
        }
        if (s.initiallyActive &&
            earthIndex >= s.earthIndex &&
            earthIndex < rod.earthActiveCount) {
          touched = true;
          deltaY = s.liveDeltaY;
          break;
        }
      }
    }
    return (isTouched: touched, liveDeltaY: deltaY);
  }

  @override
  Widget build(BuildContext context) {
    final board = widget.board;
    final theme = widget.theme;
    final compact = widget.compact;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final totalWidth = constraints.maxWidth.isFinite
              ? constraints.maxWidth
              : 480.0;
          final rodCount = board.rodCount;
          final framePad = compact ? 5.0 : (totalWidth < 460 ? 6.0 : 9.0);
          final boardInnerW = (totalWidth - framePad * 2).clamp(110.0, 1400.0);
          final rodW = boardInnerW / rodCount;

          final effectiveShowPlaces =
              widget.showPlaceValues && !compact && rodW >= 24.0;
          final effectiveShowDigits =
              widget.showRodDigits && !compact && rodW >= 20.0;
          final labelHeaderH = effectiveShowPlaces ? 14.0 : 0.0;
          final digitFooterH = effectiveShowDigits ? 17.0 : 0.0;
          final footerGap = effectiveShowDigits ? 3.0 : 0.0;

          final safeMaxH = widget.maxHeight < 84.0 ? 84.0 : widget.maxHeight;
          final availH = constraints.maxHeight.isFinite
              ? constraints.maxHeight.clamp(84.0, safeMaxH)
              : safeMaxH;
          final beadW = (rodW * 0.90).clamp(11.0, 76.0);
          final maxNaturalInnerH = (beadW * 0.58 * 5.20) / 0.70 + 18.0;
          final rawInnerH =
              availH - framePad * 2 - labelHeaderH - digitFooterH - footerGap;
          final boardInnerH = rawInnerH
              .clamp(
                64.0,
                compact
                    ? 420.0
                    : math.max(120.0, math.min(maxNaturalInnerH, 440.0)),
              )
              .toDouble();
          final beamH = (boardInnerH * 0.068).clamp(7.0, 17.0);
          final deckGap = boardInnerH - beamH;
          final heavenDeckH = deckGap * 0.30;
          final earthDeckH = deckGap * 0.70;
          final beadH = (earthDeckH / 5.05).clamp(8.5, beadW * 0.58);
          final heavenTravel = (heavenDeckH - beadH).clamp(3.0, 140.0);
          final earthSlotGap = (earthDeckH - beadH * 4).clamp(3.0, 180.0);
          final earthDeckTop = heavenDeckH + beamH;

          _metrics = _BoardMetrics(
            rodCount: rodCount,
            rodW: rodW,
            boardInnerW: boardInnerW,
            boardInnerH: boardInnerH,
            heavenDeckH: heavenDeckH,
            beamH: beamH,
            beadH: beadH,
            heavenTravel: heavenTravel,
            earthSlotGap: earthSlotGap,
            earthDeckTop: earthDeckTop,
          );

          final isGlass = widget.beadShape == BeadShape.glassCrystal;
          final spritePath = beadSpriteAsset(widget.beadShape);

          final beadsOverlay = RepaintBoundary(
            child: ValueListenableBuilder<int>(
              valueListenable: _dragTick,
              builder: (context, _, _) {
                final activeBoard = _latestBoard;
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    for (var r = 0; r < rodCount; r++) ...[
                      _buildHeavenBead(
                        rodIndex: r,
                        rod: activeBoard.rods[r],
                        rodW: rodW,
                        beadW: beadW,
                        beadH: beadH,
                        heavenTravel: heavenTravel,
                        isGlass: isGlass,
                        spritePath: spritePath,
                      ),
                      for (var b = 0; b < 4; b++)
                        _buildEarthBead(
                          rodIndex: r,
                          beadIndex: b,
                          rod: activeBoard.rods[r],
                          rodW: rodW,
                          beadW: beadW,
                          beadH: beadH,
                          earthDeckTop: earthDeckTop,
                          earthSlotGap: earthSlotGap,
                          isGlass: isGlass,
                          spritePath: spritePath,
                        ),
                    ],
                  ],
                );
              },
            ),
          );

          final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
          final resolvedStickers = widget.placedStickersOverride ??
              (compact
                  ? const <PlacedSticker>[]
                  : (scope?.notifier?.settings.placedStickers ??
                      const <PlacedSticker>[]));
          final resolvedStickerId = compact
              ? widget.stickerIdOverride
              : (widget.stickerIdOverride ??
                  scope?.notifier?.settings.activeStickerId);
          final resolvedPlacement = widget.stickerPlacementOverride ??
              scope?.notifier?.settings.stickerPlacement ??
              StickerPlacement.hidden;
          final resolvedOpacity = widget.stickerOpacityOverride ??
              scope?.notifier?.settings.stickerOpacity ??
              0.65;

          final playfield = SizedBox(
            width: boardInnerW,
            height: boardInnerH,
            child: Stack(
              fit: StackFit.expand,
              children: [
                SorobanBackdrop(
                  board: board,
                  theme: theme,
                  rodW: rodW,
                  boardInnerH: boardInnerH,
                  heavenDeckH: heavenDeckH,
                  beamH: beamH,
                  highlightRods: widget.highlightRods,
                  compact: compact,
                  stickerId: resolvedStickerId,
                  stickerPlacement: resolvedPlacement,
                  stickerOpacity: resolvedOpacity,
                  placedStickers: resolvedStickers,
                ),
                beadsOverlay,
              ],
            ),
          );

          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (effectiveShowPlaces)
                SizedBox(
                  height: labelHeaderH,
                  width: totalWidth,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: framePad),
                    child: Row(
                      children: List.generate(rodCount, (i) {
                        final isUnit = board.hasUnitDot(i);
                        return SizedBox(
                          width: rodW,
                          child: Center(
                            child: Text(
                              board.placeLabel(i),
                              style: TextStyle(
                                fontSize: rodW < 34 ? 8.0 : 9.5,
                                fontWeight:
                                    isUnit ? FontWeight.w800 : FontWeight.w600,
                                color: isUnit
                                    ? theme.primary
                                    : theme.isDark
                                        ? Colors.white60
                                        : Colors.black54,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.visible,
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              // Beveled outer frame.
              Container(
                width: totalWidth,
                height: boardInnerH + framePad * 2,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(compact ? 10 : 18),
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      Color.lerp(theme.frameInner, Colors.white, 0.08)!,
                      theme.frameOuter,
                      Color.lerp(theme.frameOuter, Colors.black, 0.28)!,
                    ],
                    stops: const [0.0, 0.52, 1.0],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black
                          .withValues(alpha: compact ? 0.16 : 0.30),
                      blurRadius: compact ? 6 : 14,
                      offset: Offset(0, compact ? 2.5 : 7),
                    ),
                  ],
                ),
                padding: EdgeInsets.all(framePad),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(compact ? 6 : 10),
                  child: widget.interactive
                      ? Listener(
                          behavior: HitTestBehavior.opaque,
                          onPointerDown: _onPointerDown,
                          onPointerMove: _onPointerMove,
                          onPointerUp: _onPointerUp,
                          onPointerCancel: _onPointerCancel,
                          child: playfield,
                        )
                      : IgnorePointer(child: playfield),
                ),
              ),
              if (effectiveShowDigits) ...[
                SizedBox(height: footerGap),
                SizedBox(
                  height: digitFooterH,
                  width: totalWidth,
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: framePad),
                    child: Row(
                      children: List.generate(rodCount, (i) {
                        final digit = board.rods[i].digitValue;
                        final highlighted = widget.highlightRods.contains(i);
                        return SizedBox(
                          width: rodW,
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                                vertical: 0.5,
                              ),
                              decoration: highlighted
                                  ? BoxDecoration(
                                      color: theme.activeGlow
                                          .withValues(alpha: 0.22),
                                      borderRadius: BorderRadius.circular(6),
                                    )
                                  : null,
                              child: Text(
                                '$digit',
                                style: TextStyle(
                                  fontSize: rodW < 30 ? 10.5 : 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: digit == 0
                                      ? (theme.isDark
                                          ? Colors.white38
                                          : Colors.black38)
                                      : theme.primary,
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ),
                  ),
                ),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget _buildHeavenBead({
    required int rodIndex,
    required SorobanRod rod,
    required double rodW,
    required double beadW,
    required double beadH,
    required double heavenTravel,
    required bool isGlass,
    required String spritePath,
  }) {
    final touch = _beadTouchState(rodIndex, isHeaven: true, rod: rod);
    final baseTop = rod.heavenActive ? heavenTravel : 0.0;
    final top = (baseTop + touch.liveDeltaY).clamp(0.0, heavenTravel);
    final left = rodIndex * rodW + (rodW - beadW) / 2;
    final theme = widget.theme;

    return AnimatedPositioned(
      duration: touch.liveDeltaY != 0.0
          ? Duration.zero
          : widget.beadAnimationDuration,
      curve: widget.beadAnimationCurve,
      left: left,
      top: top,
      width: beadW,
      height: beadH,
      child: KeyedSubtree(
        key: Key('soroban_heaven_$rodIndex'),
        child: SorobanBeadSprite(
          assetPath: spritePath,
          inactiveColor: theme.inactiveHeavenTint,
          activeColor: theme.activeHeavenBead,
          touchColor: theme.touchBeadColor,
          neonActiveCore: theme.neonActiveCore,
          isActive: rod.heavenActive,
          isTouched: touch.isTouched,
          isGlass: isGlass,
          compact: widget.compact,
        ),
      ),
    );
  }

  Widget _buildEarthBead({
    required int rodIndex,
    required int beadIndex,
    required SorobanRod rod,
    required double rodW,
    required double beadW,
    required double beadH,
    required double earthDeckTop,
    required double earthSlotGap,
    required bool isGlass,
    required String spritePath,
  }) {
    final isActive = rod.isEarthBeadActive(beadIndex);
    final touch = _beadTouchState(
      rodIndex,
      isHeaven: false,
      earthIndex: beadIndex,
      rod: rod,
    );
    final minTop = earthDeckTop + beadIndex * beadH;
    final maxTop = minTop + earthSlotGap;
    final baseTop = isActive ? minTop : maxTop;
    final top = (baseTop + touch.liveDeltaY).clamp(minTop, maxTop);
    final left = rodIndex * rodW + (rodW - beadW) / 2;
    final theme = widget.theme;

    return AnimatedPositioned(
      duration: touch.liveDeltaY != 0.0
          ? Duration.zero
          : widget.beadAnimationDuration,
      curve: widget.beadAnimationCurve,
      left: left,
      top: top,
      width: beadW,
      height: beadH,
      child: KeyedSubtree(
        key: Key('soroban_earth_${rodIndex}_$beadIndex'),
        child: SorobanBeadSprite(
          assetPath: spritePath,
          inactiveColor: theme.inactiveEarthTint(beadIndex),
          activeColor: theme.activeEarthTint(beadIndex),
          touchColor: theme.touchBeadColor,
          neonActiveCore: theme.neonActiveCore,
          isActive: isActive,
          isTouched: touch.isTouched,
          isGlass: isGlass,
          compact: widget.compact,
        ),
      ),
    );
  }
}
