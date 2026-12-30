import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

/// Ergonomic full-width bottom-docked numeric keyboard matching real phone/tablet
/// input keyboards. Always anchors cleanly at the bottom inside `SafeArea`,
/// spans full width on phones, and stays comfortably proportioned (up to `540px`)
/// on tablets while adapting smoothly to short screens and enlarged system fonts.
class NumericBottomKeyboard extends StatelessWidget {
  const NumericBottomKeyboard({
    super.key,
    required this.value,
    required this.promptLabel,
    required this.submitLabel,
    required this.accentColor,
    required this.surfaceColor,
    required this.foregroundColor,
    required this.buttonForegroundColor,
    required this.utilityBackgroundColor,
    required this.onKeyPressed,
    this.allowDecimal = false,
  });

  final String value;
  final String promptLabel;
  final String submitLabel;
  final Color accentColor;
  final Color surfaceColor;
  final Color foregroundColor;
  final Color buttonForegroundColor;
  final Color utilityBackgroundColor;
  final ValueChanged<String> onKeyPressed;
  final bool allowDecimal;

  void _press(String key) {
    HapticFeedback.selectionClick();
    onKeyPressed(key);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final availH = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : MediaQuery.sizeOf(context).height;
        // Scale key heights gracefully so even 320x568 / landscape fits with zero overflow.
        final double keyH;
        if (availH < 430) {
          keyH = 40.0;
        } else if (availH < 560) {
          keyH = 46.0;
        } else if (availH >= 860) {
          keyH = 64.0;
        } else {
          keyH = 54.0;
        }
        final vGap = availH < 460 ? 5.0 : 7.0;
        final panelPadV = availH < 460 ? 8.0 : 10.0;

        return Column(
          children: [
            // Upper display stage
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        promptLabel,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: foregroundColor.withValues(alpha: 0.72),
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        width: double.infinity,
                        constraints: const BoxConstraints(maxWidth: 420),
                        padding: EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: availH < 460 ? 10 : 16,
                        ),
                        decoration: BoxDecoration(
                          color: surfaceColor,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: accentColor.withValues(alpha: 0.55),
                            width: 1.5,
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            value.isEmpty ? '—' : value,
                            key: const Key('flash_keypad_display'),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: value.isEmpty
                                  ? foregroundColor.withValues(alpha: 0.25)
                                  : accentColor,
                              fontSize: 38,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 1.5,
                              fontFeatures: const [FontFeature.tabularFigures()],
                            ),
                            maxLines: 1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            // Bottom-docked real keyboard panel
            Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: surfaceColor.withValues(alpha: 0.96),
                borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(22)),
                border: Border(
                  top: BorderSide(
                    color: foregroundColor.withValues(alpha: 0.12),
                  ),
                ),
              ),
              padding: EdgeInsets.fromLTRB(10, panelPadV, 10, panelPadV),
              child: SafeArea(
                top: false,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 540),
                    child: Directionality(
                      textDirection: TextDirection.ltr,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final row in [
                            const ['1', '2', '3'],
                            const ['4', '5', '6'],
                            const ['7', '8', '9'],
                            allowDecimal
                                ? const ['clear', '.', '0', 'del']
                                : const ['clear', '0', 'del'],
                          ])
                            Padding(
                              padding: EdgeInsets.only(bottom: vGap),
                              child: Row(
                                children: row.map((k) {
                                  final isUtil = k == 'clear' || k == 'del';
                                  return Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      child: SizedBox(
                                        height: keyH,
                                        child: Material(
                                          color: isUtil
                                              ? utilityBackgroundColor
                                              : foregroundColor.withValues(
                                                  alpha: 0.08,
                                                ),
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          child: InkWell(
                                            key: Key('flash_key_$k'),
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            onTap: () => _press(k),
                                            child: Center(
                                              child: k == 'del'
                                                  ? Icon(
                                                      LucideIcons.delete,
                                                      size: 22,
                                                      color: foregroundColor,
                                                    )
                                                  : FittedBox(
                                                      fit: BoxFit.scaleDown,
                                                      child: Text(
                                                        k == 'clear' ? 'C' : k,
                                                        style: TextStyle(
                                                          color:
                                                              foregroundColor,
                                                          fontSize: k == 'clear'
                                                              ? 20
                                                              : 25,
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          fontFeatures: const [
                                                            FontFeature
                                                                .tabularFigures(),
                                                          ],
                                                        ),
                                                      ),
                                                    ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  );
                                }).toList(),
                              ),
                            ),
                          const SizedBox(height: 2),
                          SizedBox(
                            width: double.infinity,
                            height: keyH.clamp(42.0, 56.0),
                            child: FilledButton.icon(
                              key: const Key('flash_submit_button'),
                              style: FilledButton.styleFrom(
                                minimumSize: Size(0, keyH.clamp(42.0, 56.0)),
                                backgroundColor: accentColor,
                                foregroundColor: buttonForegroundColor,
                                disabledBackgroundColor:
                                    accentColor.withValues(alpha: 0.30),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                              onPressed: value.isEmpty
                                  ? null
                                  : () => _press('submit'),
                              icon: const Icon(LucideIcons.check, size: 20),
                              label: Text(
                                submitLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 16.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}
