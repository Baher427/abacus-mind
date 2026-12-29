/// High-level material category shown as 3 organized tabs in Themes & Beads.
enum MaterialCategory {
  /// Natural turned hardwood (7 colors + 3 selectable wood shapes).
  wood,

  /// Translucent jewel crystal glass (7 luminous colors).
  glass,

  /// Sleek satin-glazed porcelain/ceramic (7 colors).
  ceramic,
}

/// Selectable 3D bead profiles.
enum BeadShape {
  /// Traditional Japanese sharp double-cone wood (Kaku-dama).
  biconical,

  /// Smooth rounded wooden oval (Maru-dama).
  roundedWood,

  /// Soft tactile painted beechwood bead for kids.
  kidsMontessori,

  /// Translucent refractive jewel-glass crystal bead.
  glassCrystal,

  /// Sleek satin-glazed porcelain/ceramic bead.
  modernCeramic,
}

/// Horizontal edge where the vertical question rail docks in landscape mode.
enum QuestionSide {
  /// Docked along the right screen edge (default).
  right,

  /// Docked along the left screen edge.
  left,
}

BeadShape beadShapeFromName(String? name) {
  for (final shape in BeadShape.values) {
    if (shape.name == name) return shape;
  }
  return BeadShape.biconical;
}

QuestionSide questionSideFromName(String? name) {
  if (name == 'left') return QuestionSide.left;
  return QuestionSide.right;
}
