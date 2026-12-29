import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/theme/soroban_theme.dart';

/// Ultra-compact contextual `0` quick-clear button (`24dp` tall) placed cleanly
/// in the top HUD bar (never overlapping any bead or rod).
class QuickClearButton extends StatelessWidget {
  const QuickClearButton({
    super.key,
    required this.visible,
    required this.theme,
    required this.onPressed,
    this.tooltip = 'Clear to 0',
  });

  final bool visible;
  final SorobanThemeData theme;
  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return AnimatedSize(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      child: visible
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: AnimatedScale(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOutBack,
                scale: visible ? 1.0 : 0.0,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 130),
                  opacity: visible ? 1.0 : 0.0,
                  child: Tooltip(
                    message: tooltip,
                    child: Material(
                      color: theme.frameOuter,
                      elevation: 1.5,
                      shape: const StadiumBorder(),
                      child: InkWell(
                        key: const Key('floating_clear_button'),
                        customBorder: const StadiumBorder(),
                        onTap: onPressed,
                        child: Container(
                          height: 24,
                          padding: const EdgeInsets.symmetric(horizontal: 7),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: theme.activeGlow.withValues(alpha: 0.85),
                              width: 1.2,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                LucideIcons.rotateCcw,
                                size: 11.5,
                                color: theme.unitDotColor,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                '0',
                                style: TextStyle(
                                  color: theme.unitDotColor,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}

/// Ultra-compact contextual Undo (`↶`) button (`24dp` tall) matching
/// [QuickClearButton]. Appears smoothly whenever undo history is non-empty.
class QuickUndoButton extends StatelessWidget {
  const QuickUndoButton({
    super.key,
    required this.visible,
    required this.theme,
    required this.onPressed,
    this.tooltip = 'Undo',
  });

  final bool visible;
  final SorobanThemeData theme;
  final VoidCallback onPressed;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedSize(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      child: visible
          ? Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: AnimatedScale(
                duration: const Duration(milliseconds: 160),
                curve: Curves.easeOutBack,
                scale: visible ? 1.0 : 0.0,
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 130),
                  opacity: visible ? 1.0 : 0.0,
                  child: Tooltip(
                    message: tooltip,
                    child: Material(
                      color: cs.surface,
                      elevation: 1,
                      shape: const StadiumBorder(),
                      child: InkWell(
                        key: const Key('undo_step_button'),
                        customBorder: const StadiumBorder(),
                        onTap: onPressed,
                        child: Container(
                          height: 24,
                          padding: const EdgeInsets.symmetric(horizontal: 7),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: theme.primary.withValues(alpha: 0.72),
                              width: 1.2,
                            ),
                          ),
                          child: Icon(
                            LucideIcons.undo2,
                            size: 13.5,
                            color: theme.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            )
          : const SizedBox.shrink(),
    );
  }
}
