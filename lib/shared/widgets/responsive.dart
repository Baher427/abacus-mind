import 'package:flutter/material.dart';

/// Shared adaptive sizing metrics driven by actual window `MediaQuery.sizeOf`.
class ResponsiveMetrics {
  const ResponsiveMetrics({
    required this.width,
    required this.height,
    required this.textScale,
  });

  factory ResponsiveMetrics.of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final scale = MediaQuery.textScalerOf(context).scale(1.0).clamp(0.85, 1.35);
    return ResponsiveMetrics(
      width: size.width,
      height: size.height,
      textScale: scale,
    );
  }

  final double width;
  final double height;
  final double textScale;

  bool get isCompact => width < 380;
  bool get isTablet => width >= 640;

  double get contentMaxWidth => width >= 900 ? 920.0 : 780.0;
  double get horizontalPadding => isCompact ? 12.0 : (isTablet ? 24.0 : 18.0);
  double get sorobanMaxHeight => (height * 0.78).clamp(280.0, 580.0);
  int get utilityGridColumns => isTablet ? 4 : 2;
  double get utilityTileExtent => (108.0 * textScale).clamp(102.0, 152.0);
  int get themeGridColumns => width >= 680 ? 2 : 1;
}

/// Centers content on tablets/wide screens without overflowing on small phones.
class AdaptivePageContainer extends StatelessWidget {
  const AdaptivePageContainer({
    super.key,
    required this.child,
    this.maxWidth = 780.0,
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
