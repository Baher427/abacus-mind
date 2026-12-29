/// Immutable model of a single Japanese Soroban (abacus) rod.
///
/// Each rod contains:
/// - 1 upper (heaven) bead worth 5 when pushed down to the reckoning beam.
/// - 4 lower (earth) beads worth 1 each when pushed up to the reckoning beam.
class SorobanRod {
  const SorobanRod({
    this.heavenActive = false,
    this.earthActiveCount = 0,
  }) : assert(
          earthActiveCount >= 0 && earthActiveCount <= 4,
          'earthActiveCount must be between 0 and 4',
        );

  /// Creates a rod representing a decimal digit `0..9`.
  factory SorobanRod.fromDigit(int digit) {
    if (digit < 0 || digit > 9) {
      throw RangeError.range(digit, 0, 9, 'digit');
    }
    return SorobanRod(
      heavenActive: digit >= 5,
      earthActiveCount: digit % 5,
    );
  }

  /// Whether the upper (heaven, value 5) bead touches the reckoning beam.
  final bool heavenActive;

  /// Number of lower (earth, value 1 each) beads touching the reckoning beam.
  final int earthActiveCount;

  /// Numeric digit represented by this rod (`0..9`).
  int get digitValue => (heavenActive ? 5 : 0) + earthActiveCount;

  /// Whether the earth bead at [beadIndex] (`0` = closest to beam, `3` = bottom)
  /// is currently active (pushed up toward the reckoning beam).
  bool isEarthBeadActive(int beadIndex) {
    if (beadIndex < 0 || beadIndex > 3) {
      throw RangeError.range(beadIndex, 0, 3, 'beadIndex');
    }
    return beadIndex < earthActiveCount;
  }

  /// Toggles the heaven bead between inactive (top) and active (at beam).
  SorobanRod toggleHeaven() => SorobanRod(
        heavenActive: !heavenActive,
        earthActiveCount: earthActiveCount,
      );

  /// Explicitly sets the heaven bead state.
  SorobanRod setHeaven(bool active) => SorobanRod(
        heavenActive: active,
        earthActiveCount: earthActiveCount,
      );

  /// Authentic soroban earth-bead interaction.
  ///
  /// [beadIndex] is `0` for the top earth bead (nearest the reckoning beam)
  /// through `3` for the bottom earth bead.
  /// - If the tapped bead is already active, it and every active bead below it
  ///   slide away from the beam (`earthActiveCount = beadIndex`).
  /// - If the tapped bead is inactive, it and every inactive bead above it
  ///   slide up to the beam (`earthActiveCount = beadIndex + 1`).
  SorobanRod tapEarthBead(int beadIndex) {
    if (beadIndex < 0 || beadIndex > 3) {
      throw RangeError.range(beadIndex, 0, 3, 'beadIndex');
    }
    final nextCount =
        beadIndex < earthActiveCount ? beadIndex : beadIndex + 1;
    return SorobanRod(
      heavenActive: heavenActive,
      earthActiveCount: nextCount,
    );
  }

  /// Explicitly sets active earth bead count (`0..4`).
  SorobanRod setEarthCount(int count) {
    if (count < 0 || count > 4) {
      throw RangeError.range(count, 0, 4, 'count');
    }
    return SorobanRod(
      heavenActive: heavenActive,
      earthActiveCount: count,
    );
  }

  /// Resets the rod to zero (all beads away from the reckoning beam).
  SorobanRod reset() => const SorobanRod();

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SorobanRod &&
          other.heavenActive == heavenActive &&
          other.earthActiveCount == earthActiveCount);

  @override
  int get hashCode => Object.hash(heavenActive, earthActiveCount);

  @override
  String toString() => 'SorobanRod(digit: $digitValue, '
      'heaven: $heavenActive, earth: $earthActiveCount)';
}
