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

/// Zero-`saveLayer`, zero-blur photorealistic 3D bead sprite engineered for
/// 60–120 FPS even on older Android GPUs (Mali / Adreno):
/// - Direct GPU-shader tinting via `Image.asset(color:, colorBlendMode:)`
/// - Zero-blur `RadialGradient` cast shadow replacing 65 expensive `BoxShadow` blurs
/// - Lightweight GPU `Transform.scale` instead of 65 `AnimatedScale` controllers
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

    final shadowAlpha = isGlass ? 0.22 : (compact ? 0.24 : 0.34);

    final core = Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        // Zero-blur physical drop shadow directly behind the bead.
        Positioned(
          left: compact ? 1 : 2,
          right: compact ? 1 : 2,
          top: compact ? 2 : 3.5,
          bottom: compact ? -2 : -3.5,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [
                    Colors.black.withValues(alpha: shadowAlpha),
                    Colors.black.withValues(alpha: shadowAlpha * 0.48),
                    Colors.transparent,
                  ],
                  stops: const [0.0, 0.62, 1.0],
                ),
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
          filterQuality: FilterQuality.low,
          gaplessPlayback: true,
        ),
      ],
    );

    if (!isTouched) return core;
    return Transform.scale(scale: 1.03, child: core);
  }
}
