import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/theme/soroban_theme.dart';
import '../../shared/widgets/app_scope.dart';
import '../board/soroban_widget.dart';

/// Unified preview board state shared across ALL theme tabs, Custom Studio,
/// and Full-Screen Pro Dark Studio so the abacus never jumps between views.
const int kUnifiedPreviewBoardValue = 2026;
const int kUnifiedPreviewRodCount = 7;

/// Interactive 7-rod live hero preview stage docked atop the Themes gallery so
/// users can slide beads, test dry wooden clicks, and verify contrast live.
class LiveThemeStage extends StatefulWidget {
  const LiveThemeStage({
    super.key,
    required this.theme,
    required this.beadShape,
    required this.hintText,
    required this.onBeadMovedDirection,
  });

  final SorobanThemeData theme;
  final BeadShape beadShape;
  final String hintText;
  final ValueChanged<bool> onBeadMovedDirection;

  @override
  State<LiveThemeStage> createState() => _LiveThemeStageState();
}

class _LiveThemeStageState extends State<LiveThemeStage> {
  SorobanBoard _board = SorobanBoard.fromInt(
    kUnifiedPreviewBoardValue,
    rodCount: kUnifiedPreviewRodCount,
  );

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final theme = widget.theme;
    final catLabel = switch (theme.materialCategory) {
      MaterialCategory.wood => 'WOOD',
      MaterialCategory.glass => 'GLASS',
      MaterialCategory.ceramic => 'CERAMIC',
    };

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 6),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            theme.surfaceColor,
            Color.lerp(
              theme.surfaceColor,
              theme.primary,
              theme.isDark ? 0.14 : 0.06,
            )!,
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: theme.primary.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: theme.primary.withValues(alpha: theme.isDark ? 0.18 : 0.10),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: theme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: theme.primary.withValues(alpha: 0.38),
                  ),
                ),
                child: Text(
                  catLabel,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                    color: theme.primary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  theme.name,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              _StateDots(theme: theme),
              const SizedBox(width: 8),
              Material(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(999),
                child: InkWell(
                  borderRadius: BorderRadius.circular(999),
                  onTap: () => setState(
                    () => _board = SorobanBoard.empty(
                      rodCount: kUnifiedPreviewRodCount,
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(5),
                    child: Icon(
                      LucideIcons.rotateCcw,
                      size: 13.5,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: AspectRatio(
                aspectRatio: 16 / 6.7,
                child: SorobanWidget(
                  board: _board,
                  theme: theme,
                  beadShape: widget.beadShape,
                  interactive: true,
                  compact: true,
                  showPlaceValues: false,
                  showRodDigits: false,
                  placedStickersOverride:
                      AppScope.of(context).settings.placedStickers,
                  stickerIdOverride:
                      AppScope.of(context).settings.placedStickers.isEmpty
                          ? AppScope.of(context).settings.activeStickerId
                          : null,
                  stickerPlacementOverride:
                      AppScope.of(context).settings.stickerPlacement,
                  stickerOpacityOverride:
                      AppScope.of(context).settings.stickerOpacity,
                  onBeadMovedDirection: widget.onBeadMovedDirection,
                  onBoardChanged: (next) => setState(() => _board = next),
                  maxHeight: 158,
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.hintText,
            style: TextStyle(
              fontSize: 10.5,
              color: cs.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

class _StateDots extends StatelessWidget {
  const _StateDots({required this.theme});

  final SorobanThemeData theme;

  @override
  Widget build(BuildContext context) {
    Widget dot(Color color) => Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: color,
            border: Border.all(
              color: Colors.black.withValues(alpha: 0.22),
              width: 0.8,
            ),
          ),
        );

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        dot(theme.earthBeadTop),
        const SizedBox(width: 3),
        dot(theme.touchBeadColor),
        const SizedBox(width: 3),
        dot(theme.activeEarthBead),
      ],
    );
  }
}
