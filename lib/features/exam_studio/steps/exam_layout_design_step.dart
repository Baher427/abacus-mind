import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../core/exam/exam_models.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/responsive.dart';
import '../../../shared/widgets/unified_controls.dart';
import '../exam_l10n_helpers.dart';
import '../exam_studio_controller.dart';

/// Step 4: Auto-calibrated A4 print layout + 100% localized styling & logo controls
/// (zero manual margin/spacing sliders that could break print alignment).
class ExamLayoutDesignStep extends StatefulWidget {
  const ExamLayoutDesignStep({super.key, required this.controller});

  final ExamStudioController controller;

  @override
  State<ExamLayoutDesignStep> createState() => _ExamLayoutDesignStepState();
}

class _ExamLayoutDesignStepState extends State<ExamLayoutDesignStep> {
  static const _accentPalette = [
    0xFF141A28,
    0xFF1D8A77,
    0xFFB87D14,
    0xFF1F3A5F,
    0xFF334155,
    0xFF7C2D12,
  ];

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final rm = ResponsiveMetrics.of(context);
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final layout = widget.controller.config.layout;
    final style = widget.controller.config.style;
    final meta = widget.controller.config.metadata;
    final safeLogoPlacement = style.logoPlacement == ExamLogoPlacement.none
        ? (isArabic ? ExamLogoPlacement.topRight : ExamLogoPlacement.topLeft)
        : style.logoPlacement;

    void setLayout(ExamLayoutConfig next) =>
        widget.controller.updateLayout(next);
    void setStyle(ExamStyleConfig next) => widget.controller.updateStyle(next);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        rm.horizontalPadding,
        10,
        rm.horizontalPadding,
        24,
      ),
      children: [
        // Automatic A4 calibration info banner
        Container(
          margin: EdgeInsets.only(bottom: rm.sectionGap),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: cs.primaryContainer.withValues(alpha: 0.55),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(LucideIcons.sparkles, size: 18, color: cs.primary),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  isArabic
                      ? 'الهوامش وعرض الأعمدة والمسافات وحجم الخط تُضبط تلقائياً لتناسب طباعة A4 بدقة دون أي تزاحم.'
                      : 'Margins, column widths, spacing, and font sizes are automatically balanced for crisp A4 printing.',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),

        UnifiedSettingsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                l10n.examOrientation,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              UnifiedSegmentedControl<ExamPageOrientation>(
                segments: [
                  ButtonSegment(
                    value: ExamPageOrientation.portrait,
                    label: Text(
                      isArabic ? 'عمودي A4' : 'Portrait A4',
                    ),
                  ),
                  ButtonSegment(
                    value: ExamPageOrientation.landscape,
                    label: Text(
                      isArabic ? 'أفقي A4' : 'Landscape A4',
                    ),
                  ),
                ],
                selected: {layout.orientation},
                onSelectionChanged: (sel) =>
                    setLayout(layout.copyWith(orientation: sel.first)),
              ),
              const SizedBox(height: 14),
              UnifiedDropdownField<ExamAnswerBoxStyle>(
                value: layout.answerBoxStyle,
                label: l10n.examAnswerBoxStyle,
                prefixIcon: LucideIcons.square,
                items: ExamAnswerBoxStyle.values
                    .map(
                      (a) => UnifiedDropdownField.textItem(
                        a,
                        examAnswerBoxLabel(a, isArabic),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) {
                    setLayout(layout.copyWith(answerBoxStyle: v));
                  }
                },
              ),
              const SizedBox(height: 12),
              UnifiedDropdownField<ExamHeaderStyle>(
                value: style.headerStyle,
                label: isArabic ? 'شكل الترويسة' : 'Header Style',
                prefixIcon: LucideIcons.layoutTemplate,
                items: ExamHeaderStyle.values
                    .map(
                      (h) => UnifiedDropdownField.textItem(
                        h,
                        examHeaderStyleLabel(h, isArabic),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setStyle(style.copyWith(headerStyle: v));
                },
              ),
              const SizedBox(height: 12),
              UnifiedDropdownField<ExamBorderStyle>(
                value: style.borderStyle,
                label: isArabic ? 'شكل الحدود' : 'Border Style',
                prefixIcon: LucideIcons.frame,
                items: ExamBorderStyle.values
                    .map(
                      (b) => UnifiedDropdownField.textItem(
                        b,
                        examBorderStyleLabel(b, isArabic),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setStyle(style.copyWith(borderStyle: v));
                },
              ),
              const SizedBox(height: 12),
              UnifiedDropdownField<ExamNumberingStyle>(
                value: style.numberingStyle,
                label: isArabic ? 'شكل الترقيم' : 'Numbering Style',
                prefixIcon: LucideIcons.listOrdered,
                items: ExamNumberingStyle.values
                    .map(
                      (n) => UnifiedDropdownField.textItem(
                        n,
                        examNumberingStyleLabel(n, meta.numeralStyle),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setStyle(style.copyWith(numberingStyle: v));
                },
              ),
              const SizedBox(height: 14),
              Text(
                isArabic ? 'لون التنسيق' : 'Accent Color',
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final hex in _accentPalette)
                    InkWell(
                      borderRadius: BorderRadius.circular(999),
                      onTap: () =>
                          setStyle(style.copyWith(accentColorValue: hex)),
                      child: Container(
                        width: 30,
                        height: 30,
                        decoration: BoxDecoration(
                          color: Color(hex),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: style.accentColorValue == hex
                                ? cs.onSurface
                                : Colors.transparent,
                            width: 2.4,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        SizedBox(height: rm.sectionGap),
        UnifiedSettingsCard(
          raw: true,
          child: Column(
            children: [
              SwitchListTile(
                title: Text(l10n.examShowScoreBox),
                value: style.showScoreBox,
                onChanged: (v) => setStyle(style.copyWith(showScoreBox: v)),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: Text(l10n.examShowPageNumbers),
                subtitle: Text(
                  isArabic ? 'رقم فقط في منتصف أسفل الصفحة (1، 2، 3)' : 'Centered bare page number only',
                ),
                value: layout.showPageNumbers,
                onChanged: (v) =>
                    setLayout(layout.copyWith(showPageNumbers: v)),
              ),
              const Divider(height: 1),
              SwitchListTile(
                title: Text(l10n.examShowBorders),
                value: layout.showBorders,
                onChanged: (v) => setLayout(layout.copyWith(showBorders: v)),
              ),
              const Divider(height: 1),
              Padding(
                padding: EdgeInsets.fromLTRB(
                  rm.cardPadding,
                  12,
                  rm.cardPadding,
                  14,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(LucideIcons.shieldCheck, size: 17, color: cs.primary),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            isArabic
                                ? 'شعار Abacus Mind الرسمي يظهر إلزامياً على جميع أوراق الامتحان.'
                                : 'The official Abacus Mind logo is always included on every exam sheet.',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    UnifiedDropdownField<ExamLogoPlacement>(
                      fieldKey: const Key('exam_logo_placement_dropdown'),
                      value: safeLogoPlacement,
                      label: l10n.examLogoPlacement,
                      prefixIcon: LucideIcons.image,
                      items: ExamLogoPlacement.values
                          .where((p) => p != ExamLogoPlacement.none)
                          .map(
                            (p) => UnifiedDropdownField.textItem(
                              p,
                              examLogoPlacementLabel(p, isArabic),
                            ),
                          )
                          .toList(),
                      onChanged: (v) {
                        if (v != null) {
                          setStyle(style.copyWith(logoPlacement: v));
                        }
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
