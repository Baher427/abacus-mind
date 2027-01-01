import 'dart:math' as math;

import 'package:flutter/animation.dart';

import 'soroban_board.dart';

/// Direction a single bead travels relative to the central reckoning beam.
enum BeadMotionDirection { towardBeam, awayFromBeam }

/// One atomic single-bead motion scheduled sequentially inside a step timeline.
class BeadSubAction {
  const BeadSubAction({
    required this.rodIndex,
    required this.slot,
    required this.fromActive,
    required this.toActive,
    required this.direction,
    required this.startFraction,
    required this.endFraction,
    this.isCarryOrBorrow = false,
  });

  /// Left-based rod index (`0 .. rodCount - 1`).
  final int rodIndex;

  /// `0` = heaven bead (5), `1..4` = earth beads `0..3` (1s).
  final int slot;

  final bool fromActive;
  final bool toActive;
  final BeadMotionDirection direction;

  /// Normalized window inside `[0.0, 1.0]` of the parent step timeline.
  final double startFraction;
  final double endFraction;

  /// True when this sub-action belongs to a secondary rod changed during a
  /// carry or borrow cascade.
  final bool isCarryOrBorrow;

  bool get isHeaven => slot == 0;
  int get earthIndex => slot - 1;
}

/// Deterministic sampled state of all sequential bead motions at timeline `t`.
class BeadMotionSnapshot {
  const BeadMotionSnapshot({
    required this.fromBoard,
    required this.toBoard,
    required this.progress,
    required this.actions,
    required this.activeActionIndex,
    required this.activeActionProgress,
    required this.activeRodIndex,
    required this.slotProgresses,
  });

  final SorobanBoard fromBoard;
  final SorobanBoard toBoard;
  final double progress;
  final List<BeadSubAction> actions;
  final int? activeActionIndex;
  final double activeActionProgress;
  final int? activeRodIndex;
  final Map<int, double> slotProgresses;

  static int _slotKey(int rodIndex, int slot) => rodIndex * 8 + slot;

  /// Returns `0.0` before the bead moves, eased `0..1` while moving, and `1.0`
  /// once completed (or if the bead does not change in this step).
  double slotProgress(int rodIndex, int slot) {
    final val = slotProgresses[_slotKey(rodIndex, slot)];
    if (val != null) return val;
    final fromRod = fromBoard.rods[rodIndex];
    final toRod = toBoard.rods[rodIndex];
    final fromActive =
        slot == 0 ? fromRod.heavenActive : fromRod.isEarthBeadActive(slot - 1);
    final toActive =
        slot == 0 ? toRod.heavenActive : toRod.isEarthBeadActive(slot - 1);
    return fromActive == toActive ? 1.0 : 0.0;
  }

  /// Active color state for visual tinting — flips cleanly at midpoint (`0.5`).
  bool isSlotActiveVisual(int rodIndex, int slot) {
    final fromRod = fromBoard.rods[rodIndex];
    final toRod = toBoard.rods[rodIndex];
    final fromActive =
        slot == 0 ? fromRod.heavenActive : fromRod.isEarthBeadActive(slot - 1);
    final toActive =
        slot == 0 ? toRod.heavenActive : toRod.isEarthBeadActive(slot - 1);
    if (fromActive == toActive) return toActive;
    return slotProgress(rodIndex, slot) >= 0.5 ? toActive : fromActive;
  }

  bool isSlotMoving(int rodIndex, int slot) {
    final idx = activeActionIndex;
    if (idx == null || idx < 0 || idx >= actions.length) return false;
    final a = actions[idx];
    return a.rodIndex == rodIndex && a.slot == slot;
  }

  BeadSubAction? get activeAction {
    final idx = activeActionIndex;
    if (idx == null || idx < 0 || idx >= actions.length) return null;
    return actions[idx];
  }
}

/// Breaks any transition between two [SorobanBoard] states into collision-free,
/// pedagogically ordered individual bead moves packed across `[0.06, 0.88]`.
class BeadMotionPlan {
  const BeadMotionPlan({
    required this.fromBoard,
    required this.toBoard,
    required this.actions,
    this.curve = Curves.easeInOutCubic,
  });

  final SorobanBoard fromBoard;
  final SorobanBoard toBoard;
  final List<BeadSubAction> actions;
  final Curve curve;

  bool get hasMoves => actions.isNotEmpty;
  int get moveCount => actions.length;

  /// Builds a collision-free sequential motion plan for [step].
  factory BeadMotionPlan.fromTransition({
    required SorobanBoard fromBoard,
    required SorobanBoard toBoard,
    required SorobanStep step,
    Curve curve = Curves.easeInOutCubic,
  }) {
    if (fromBoard.rodCount != toBoard.rodCount) {
      return BeadMotionPlan(
        fromBoard: toBoard,
        toBoard: toBoard,
        actions: const [],
        curve: curve,
      );
    }

    final changedRods = <int>[];
    for (var r = 0; r < toBoard.rodCount; r++) {
      if (fromBoard.rods[r] != toBoard.rods[r]) {
        changedRods.add(r);
      }
    }
    if (changedRods.isEmpty) {
      return BeadMotionPlan(
        fromBoard: fromBoard,
        toBoard: toBoard,
        actions: const [],
        curve: curve,
      );
    }

    // Order rods pedagogically:
    // - Division 3-zone boards: left-to-right (Answer -> Divisor -> Remainder).
    // - Add/Sub/Mult: primary rod first, then carry/borrow cascade neighbors
    //   (right-to-left tie-breaker).
    final primaryRod = step.rodIndex;
    if (step.zones.isNotEmpty) {
      changedRods.sort((a, b) => a.compareTo(b));
    } else if (primaryRod >= 0 && primaryRod < toBoard.rodCount) {
      changedRods.sort((a, b) {
        if (a == primaryRod) return -1;
        if (b == primaryRod) return 1;
        final da = (a - primaryRod).abs();
        final db = (b - primaryRod).abs();
        if (da != db) return da.compareTo(db);
        return b.compareTo(a);
      });
    } else {
      changedRods.sort((a, b) => b.compareTo(a));
    }

    final raw = <({int rodIndex, int slot, bool fromActive, bool toActive, bool isCarry})>[];
    for (var i = 0; i < changedRods.length; i++) {
      final r = changedRods[i];
      final isCarry = changedRods.length > 1 && i > 0 && primaryRod >= 0;
      final fromRod = fromBoard.rods[r];
      final toRod = toBoard.rods[r];

      // Heaven bead moves first when toggled (e.g. 0->7: +5 then +1,+1; +4: +5 then -1).
      if (fromRod.heavenActive != toRod.heavenActive) {
        raw.add((
          rodIndex: r,
          slot: 0,
          fromActive: fromRod.heavenActive,
          toActive: toRod.heavenActive,
          isCarry: isCarry,
        ));
      }

      final fromEarth = fromRod.earthActiveCount;
      final toEarth = toRod.earthActiveCount;
      if (toEarth > fromEarth) {
        // Activating earth beads (moving UP toward beam): top-most inactive first.
        for (var e = fromEarth; e < toEarth; e++) {
          raw.add((
            rodIndex: r,
            slot: e + 1,
            fromActive: false,
            toActive: true,
            isCarry: isCarry,
          ));
        }
      } else if (toEarth < fromEarth) {
        // Deactivating earth beads (moving DOWN away from beam): bottom-most active first.
        for (var e = fromEarth - 1; e >= toEarth; e--) {
          raw.add((
            rodIndex: r,
            slot: e + 1,
            fromActive: true,
            toActive: false,
            isCarry: isCarry,
          ));
        }
      }
    }

    const windowStart = 0.06;
    const windowEnd = 0.88;
    final windowLen = windowEnd - windowStart;
    final n = raw.length;
    final gapRatio = n > 1 ? 0.10 : 0.0;
    final totalSlots = n + (n - 1) * gapRatio;
    final itemLen = windowLen / totalSlots;
    final gapLen = itemLen * gapRatio;

    final scheduled = <BeadSubAction>[];
    for (var i = 0; i < n; i++) {
      final item = raw[i];
      final start = windowStart + i * (itemLen + gapLen);
      final end = math.min(windowEnd, start + itemLen);
      final towardBeam = item.toActive;
      scheduled.add(
        BeadSubAction(
          rodIndex: item.rodIndex,
          slot: item.slot,
          fromActive: item.fromActive,
          toActive: item.toActive,
          direction: towardBeam
              ? BeadMotionDirection.towardBeam
              : BeadMotionDirection.awayFromBeam,
          startFraction: start,
          endFraction: end,
          isCarryOrBorrow: item.isCarry,
        ),
      );
    }

    return BeadMotionPlan(
      fromBoard: fromBoard,
      toBoard: toBoard,
      actions: List<BeadSubAction>.unmodifiable(scheduled),
      curve: curve,
    );
  }

  /// Pure deterministic sample of the entire step timeline at `t ∈ [0.0, 1.0]`.
  BeadMotionSnapshot sample(double t) {
    final clamped = t.clamp(0.0, 1.0);
    final slotProgresses = <int, double>{};
    int? activeIdx;
    double activeT = 0.0;
    int? activeRod;

    for (var i = 0; i < actions.length; i++) {
      final a = actions[i];
      final key = BeadMotionSnapshot._slotKey(a.rodIndex, a.slot);
      if (clamped <= a.startFraction) {
        slotProgresses[key] = 0.0;
        if (activeIdx == null && clamped < a.endFraction && actions.isNotEmpty) {
          // Highlight the very next upcoming bead softly during initial lead-in
          // or brief breathing gap between moves.
          if (i == 0 && clamped >= 0.0) {
            activeIdx = i;
            activeT = 0.0;
            activeRod = a.rodIndex;
          }
        }
      } else if (clamped >= a.endFraction) {
        slotProgresses[key] = 1.0;
      } else {
        final span = math.max(0.0001, a.endFraction - a.startFraction);
        final localT = ((clamped - a.startFraction) / span).clamp(0.0, 1.0);
        final eased = curve.transform(localT);
        slotProgresses[key] = eased;
        activeIdx = i;
        activeT = eased;
        activeRod = a.rodIndex;
      }
    }

    // During a breathing gap between two finished/upcoming actions, keep the
    // upcoming action highlighted with arrow ready at start position.
    if (activeIdx == null && actions.isNotEmpty && clamped < actions.last.endFraction) {
      for (var i = 0; i < actions.length; i++) {
        if (clamped < actions[i].startFraction) {
          activeIdx = i;
          activeT = 0.0;
          activeRod = actions[i].rodIndex;
          break;
        }
      }
    }

    return BeadMotionSnapshot(
      fromBoard: fromBoard,
      toBoard: toBoard,
      progress: clamped,
      actions: actions,
      activeActionIndex: activeIdx,
      activeActionProgress: activeT,
      activeRodIndex: activeRod,
      slotProgresses: slotProgresses,
    );
  }
}
