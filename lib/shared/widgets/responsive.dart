import 'package:flutter/material.dart';

/// Shared adaptive sizing metrics driven by actual window `MediaQuery.sizeOf`
/// and system text scale factor (clamped gracefully across tiny/enlarged fonts).
class ResponsiveMetrics {
  const ResponsiveMetrics({
    required this.width,
    required this.height,
    required this.textScale,
  });

  factory ResponsiveMetrics.of(BuildContext context) {
    final size = MediaQuery.sizeOf(context);
    final scale = MediaQuery.textScalerOf(context).scale(1.0).clamp(0.80, 1.35);
    return ResponsiveMetrics(
      width: size.width,
      height: size.height,
      textScale: scale,
    );
  }

  final double width;
  final double height;
  final double textScale;

  bool get isVeryCompact => width < 350;
  bool get isCompact => width < 390;
  bool get isTablet => width >= 640;
  bool get isLargeTablet => width >= 960;
  bool get isShortHeight => height < 620;

  double get contentMaxWidth =>
      width >= 1000 ? 960.0 : (width >= 640 ? 780.0 : double.infinity);

  double get horizontalPadding =>
      isVeryCompact ? 10.0 : (isCompact ? 14.0 : (isTablet ? 24.0 : 16.0));

  double get cardPadding => isVeryCompact ? 12.0 : (isTablet ? 18.0 : 14.0);

  double get sectionGap => isCompact ? 10.0 : 12.0;

  double get primaryButtonHeight =>
      (48.0 + (textScale - 1.0).clamp(0.0, 0.4) * 16.0).clamp(48.0, 58.0);

  double get navBarHeight =>
      (62.0 + (textScale - 1.0).clamp(0.0, 0.4) * 16.0).clamp(60.0, 74.0);

  double get tabBarHeight => (42.0 * textScale).clamp(42.0, 54.0);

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
    this.maxWidth,
  });

  final Widget child;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    final limit = maxWidth ?? ResponsiveMetrics.of(context).contentMaxWidth;
    if (!limit.isFinite) return child;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: limit),
        child: child,
      ),
    );
  }
}
