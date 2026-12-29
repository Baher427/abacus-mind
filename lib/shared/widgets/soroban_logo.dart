import 'package:flutter/material.dart';

/// Branded Abacus Mind emblem supporting both the full dark-navy framed badge
/// (`transparentMark: false`, ideal over light/colored themes) and the clean
/// transparent golden brain-soroban mark (`transparentMark: true`, ideal over
/// `#161E26` dark control & splash screens).
class SorobanLogo extends StatelessWidget {
  const SorobanLogo({
    super.key,
    this.size = 52,
    this.transparentMark = false,
  });

  final double size;
  final bool transparentMark;

  @override
  Widget build(BuildContext context) {
    if (transparentMark) {
      return Image.asset(
        'assets/images/abacus_mind_mark.png',
        width: size,
        height: size,
        fit: BoxFit.contain,
        filterQuality: FilterQuality.high,
      );
    }

    final radius = (size * 0.24).clamp(10.0, 20.0);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: const Color(0xFF161E26),
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(
          color: const Color(0x66E5B869),
          width: size >= 64 ? 1.4 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0B0F14).withValues(alpha: 0.35),
            blurRadius: size * 0.22,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius - 1),
        child: Image.asset(
          'assets/images/abacus_mind_logo.png',
          width: size,
          height: size,
          fit: BoxFit.cover,
          filterQuality: FilterQuality.high,
        ),
      ),
    );
  }
}

/// Alias matching the new Abacus Mind brand name.
typedef AbacusMindLogo = SorobanLogo;
