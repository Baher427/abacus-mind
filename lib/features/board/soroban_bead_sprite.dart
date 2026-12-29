import 'package:flutter/material.dart';

import '../../core/theme/bead_shape.dart';

/// Maps a [BeadShape] to its photorealistic 3D lathe-rendered RGBA sprite.
String beadSpriteAsset(BeadShape shape) {
  switch (shape) {
    case BeadShape.biconical:
      return 'assets/images/bead_biconical.png';
    case BeadShape.roundedWood:
      return 'assets/images/bead_round.png';
    case BeadShape.kidsMontessori:
      return 'assets/images/bead_kids.png';
    case BeadShape.glassCrystal:
      return 'assets/images/bead_glass.png';
    case BeadShape.modernCeramic:
      return 'assets/images/bead_ceramic.png';
  }
}

/// All bundled image assets used by the Soroban board (for startup precaching).
const List<String> kSorobanImageAssets = [
  'assets/images/bead_biconical.png',
  'assets/images/bead_round.png',
  'assets/images/bead_kids.png',
  'assets/images/bead_glass.png',
  'assets/images/bead_ceramic.png',
  'assets/images/wood_texture.jpg',
];

/// Zero-`saveLayer` photorealistic 3D bead sprite.
///
/// Uses direct GPU shader tinting via `Image.asset(color:, colorBlendMode:)`
/// instead of `ColorFiltered`, eliminating 65–175 offscreen render-target
/// switches per frame on Android devices while keeping crisp 3-state colors.
class SorobanBeadSprite extends StatelessWidget {
  const SorobanBeadSprite({
    super.key,
    required this.assetPath,
    required this.inactiveColor,
    required this.activeColor,
    required this.touchColor,
    required this.neonActiveCore,
    required this.isActive,
    required this.isTouched,
    required this.isGlass,
    required this.compact,
  });

  final String assetPath;
  final Color inactiveColor;
  final Color activeColor;
  final Color touchColor;
  final bool neonActiveCore;
  final bool isActive;
  final bool isTouched;
  final bool isGlass;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final Color tint;
    if (isTouched) {
      tint = Color.lerp(touchColor, activeColor, 0.08)!;
    } else if (isActive) {
      tint = neonActiveCore
          ? Color.lerp(activeColor, Colors.white, 0.16)!
          : Color.lerp(activeColor, Colors.white, isGlass ? 0.10 : 0.12)!;
    } else {
      tint = inactiveColor;
    }

    return AnimatedScale(
      duration: const Duration(milliseconds: 45),
      curve: Curves.easeOutCubic,
      scale: isTouched ? 1.03 : 1.0,
      child: Stack(
        fit: StackFit.expand,
        clipBehavior: Clip.none,
        children: [
          // Tight dark physical cast shadow directly behind the bead (zero colored halo).
          Positioned(
            left: compact ? 2 : 4,
            right: compact ? 2 : 4,
            top: compact ? 2.5 : 4.5,
            bottom: compact ? -1.5 : -2.5,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(
                        alpha: isGlass ? 0.20 : (compact ? 0.24 : 0.32),
                      ),
                      blurRadius: compact ? 2.5 : 4.5,
                      spreadRadius: -2,
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Direct GPU-shader tinted sprite (0 saveLayer, matches AssetPrecacher key).
          Image.asset(
            assetPath,
            fit: BoxFit.fill,
            color: tint,
            colorBlendMode: BlendMode.modulate,
            filterQuality: FilterQuality.medium,
            gaplessPlayback: true,
          ),
        ],
      ),
    );
  }
}
