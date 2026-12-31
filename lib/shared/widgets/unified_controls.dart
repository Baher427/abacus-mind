import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/engine/soroban_problem_generator.dart';
import '../../l10n/app_localizations.dart';
import 'responsive.dart';

/// Consistent section label with optional leading icon, scaling cleanly
/// across narrow phones and enlarged system fonts.
class UnifiedSectionHeader extends StatelessWidget {
  const UnifiedSectionHeader({
    super.key,
    required this.title,
    this.icon,
    this.padding = const EdgeInsets.fromLTRB(4, 14, 4, 6),
  });

  final String title;
  final IconData? icon;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: padding,
      child: Row(
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: cs.primary),
            const SizedBox(width: 6),
          ],
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
                color: cs.primary,
                letterSpacing: 0.2,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Consistent Material 3 settings/setup card adapting inner padding from
/// [ResponsiveMetrics]. Set [raw] to `true` for stacked `ListTile`/`Divider`
/// layouts.
class UnifiedSettingsCard extends StatelessWidget {
  const UnifiedSettingsCard({
    super.key,
    required this.child,
    this.margin,
    this.padding,
    this.raw = false,
  });

  final Widget child;
  final EdgeInsetsGeometry? margin;
  final EdgeInsetsGeometry? padding;
  final bool raw;

  @override
  Widget build(BuildContext context) {
    final rm = ResponsiveMetrics.of(context);
    return Card(
      margin: margin ?? EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: raw
          ? child
          : Padding(
              padding: padding ?? EdgeInsets.all(rm.cardPadding),
              child: child,
            ),
    );
  }
}

/// Unified dropdown field styled strictly via the global `inputDecorationTheme`
/// with consistent rounded popup menu geometry.
class UnifiedDropdownField<T> extends StatelessWidget {
  const UnifiedDropdownField({
    super.key,
    this.fieldKey,
    required this.value,
    required this.label,
    this.helperText,
    this.prefixIcon,
    required this.items,
    required this.onChanged,
  });

  final Key? fieldKey;
  final T value;
  final String label;
  final String? helperText;
  final IconData? prefixIcon;
  final List<DropdownMenuItem<T>> items;
  final ValueChanged<T?> onChanged;

  /// Helper producing a single-line ellipsis-safe dropdown item.
  static DropdownMenuItem<E> textItem<E>(E value, String text) {
    return DropdownMenuItem<E>(
      value: value,
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<T>(
      key: fieldKey,
      initialValue: value,
      isExpanded: true,
      borderRadius: BorderRadius.circular(16),
      menuMaxHeight: 360,
      decoration: InputDecoration(
        labelText: label,
        helperText: helperText,
        helperMaxLines: 2,
        prefixIcon: prefixIcon != null ? Icon(prefixIcon, size: 19) : null,
      ),
      items: items,
      onChanged: onChanged,
    );
  }
}

/// Full-width responsive `SegmentedButton` wrapper that automatically hides the
/// checkmark icon on compact widths / enlarged font scales / 3+ segments so
/// labels stay crisp and never overflow.
class UnifiedSegmentedControl<T> extends StatelessWidget {
  const UnifiedSegmentedControl({
    super.key,
    this.controlKey,
    required this.segments,
    required this.selected,
    required this.onSelectionChanged,
    this.compact = false,
  });

  final Key? controlKey;
  final List<ButtonSegment<T>> segments;
  final Set<T> selected;
  final ValueChanged<Set<T>> onSelectionChanged;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final rm = ResponsiveMetrics.of(context);
    final hideIcon = rm.isCompact || rm.textScale > 1.15 || segments.length >= 3;
    return SizedBox(
      width: double.infinity,
      child: SegmentedButton<T>(
        key: controlKey,
        showSelectedIcon: !hideIcon,
        style: compact
            ? SegmentedButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              )
            : null,
        segments: segments.map((s) {
          return ButtonSegment<T>(
            value: s.value,
            enabled: s.enabled,
            tooltip: s.tooltip,
            icon: s.icon,
            label: s.label == null
                ? null
                : FittedBox(
                    fit: BoxFit.scaleDown,
                    child: s.label!,
                  ),
          );
        }).toList(),
        selected: selected,
        onSelectionChanged: onSelectionChanged,
      ),
    );
  }
}

/// Shared 3-mode operation selector (`Add/Sub Rules`, `Multiply`, `Divide`)
/// reused identically across Flash, Challenge, and Relax setup screens.
class UnifiedOperationSelector extends StatelessWidget {
  const UnifiedOperationSelector({
    super.key,
    required this.selected,
    required this.onChanged,
    this.rulesKey,
    this.multKey,
    this.divKey,
  });

  final SorobanOperation selected;
  final ValueChanged<SorobanOperation> onChanged;
  final Key? rulesKey;
  final Key? multKey;
  final Key? divKey;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return UnifiedSegmentedControl<SorobanOperation>(
      segments: [
        ButtonSegment(
          value: SorobanOperation.verticalChain,
          label: Text(
            l10n.opGroupAddSubRules,
            key: rulesKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ButtonSegment(
          value: SorobanOperation.multiplication1Digit,
          label: Text(
            l10n.opGroupMultiply,
            key: multKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        ButtonSegment(
          value: SorobanOperation.division,
          label: Text(
            l10n.opGroupDivide,
            key: divKey,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
      selected: {selected},
      onSelectionChanged: (sel) => onChanged(sel.first),
    );
  }
}

/// Shared custom digit-count selector for Multiplication (`1..5 × 1..5`) and
/// Division (`1..6 ÷ 1..5` + optional terminating decimals).
class UnifiedMultDivSection extends StatelessWidget {
  const UnifiedMultDivSection({
    super.key,
    required this.isDivision,
    required this.config,
    required this.onChanged,
    this.keyPrefix,
    this.decimalsSwitchKey,
  });

  final bool isDivision;
  final MultDivConfig config;
  final ValueChanged<MultDivConfig> onChanged;

  /// Optional prefix producing keys like `${keyPrefix}_d1_2` / `${keyPrefix}_d2_1`.
  final String? keyPrefix;
  final Key? decimalsSwitchKey;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final firstMax = isDivision ? 6 : 5;
    final firstValue =
        isDivision ? config.divDividendDigits : config.multFirstDigits;
    final secondValue =
        isDivision ? config.divDivisorDigits : config.multSecondDigits;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isDivision ? l10n.divDividendDigitsLabel : l10n.multFirstDigitsLabel,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var d = 1; d <= firstMax; d++)
              ChoiceChip(
                key: keyPrefix != null ? Key('${keyPrefix}_d1_$d') : null,
                label: Text('$d'),
                selected: firstValue == d,
                onSelected: (_) => onChanged(
                  isDivision
                      ? config.copyWith(divDividendDigits: d)
                      : config.copyWith(multFirstDigits: d),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          isDivision ? l10n.divDivisorDigitsLabel : l10n.multSecondDigitsLabel,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (var d = 1; d <= 5; d++)
              ChoiceChip(
                key: keyPrefix != null ? Key('${keyPrefix}_d2_$d') : null,
                label: Text('$d'),
                selected: secondValue == d,
                onSelected: (_) => onChanged(
                  isDivision
                      ? config.copyWith(divDivisorDigits: d)
                      : config.copyWith(multSecondDigits: d),
                ),
              ),
          ],
        ),
        if (isDivision) ...[
          const SizedBox(height: 10),
          SwitchListTile(
            key: decimalsSwitchKey,
            contentPadding: EdgeInsets.zero,
            secondary: const Icon(LucideIcons.percent, size: 19),
            title: Text(l10n.divAllowDecimalsTitle),
            subtitle: Text(l10n.divAllowDecimalsSubtitle),
            value: config.divAllowDecimals,
            onChanged: (v) => onChanged(config.copyWith(divAllowDecimals: v)),
          ),
        ],
      ],
    );
  }
}

/// Full-width primary action button with minimum height scaling automatically
/// for enlarged system fonts so multi-line labels never clip.
class UnifiedPrimaryButton extends StatelessWidget {
  const UnifiedPrimaryButton({
    super.key,
    this.buttonKey,
    required this.onPressed,
    required this.icon,
    required this.label,
  });

  final Key? buttonKey;
  final VoidCallback? onPressed;
  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final rm = ResponsiveMetrics.of(context);
    return ConstrainedBox(
      constraints: BoxConstraints(
        minWidth: double.infinity,
        minHeight: rm.primaryButtonHeight,
      ),
      child: FilledButton.icon(
        key: buttonKey,
        onPressed: onPressed,
        icon: Icon(icon, size: 18),
        label: Text(
          label,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

/// Unified stepper + slider matching the Exam Studio "عدد الطوابق" visual style:
/// icon + label/current value + filledTonal `−` / `+` buttons + smooth `Slider`.
class UnifiedStepperSlider extends StatelessWidget {
  const UnifiedStepperSlider({
    super.key,
    required this.icon,
    required this.label,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
    this.minusKey,
    this.plusKey,
    this.sliderKey,
  });

  final IconData icon;
  final String label;
  final String valueLabel;
  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;
  final Key? minusKey;
  final Key? plusKey;
  final Key? sliderKey;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final clamped = value.clamp(min, max);
    final divisions = max > min ? (max - min) : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Icon(icon, size: 17, color: cs.primary),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                '$label: $valueLabel',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton.filledTonal(
              key: minusKey,
              visualDensity: VisualDensity.compact,
              onPressed: clamped > min ? () => onChanged(clamped - 1) : null,
              icon: const Icon(LucideIcons.minus, size: 16),
            ),
            IconButton.filledTonal(
              key: plusKey,
              visualDensity: VisualDensity.compact,
              onPressed: clamped < max ? () => onChanged(clamped + 1) : null,
              icon: const Icon(LucideIcons.plus, size: 16),
            ),
          ],
        ),
        Slider(
          key: sliderKey,
          min: min.toDouble(),
          max: max.toDouble(),
          divisions: divisions,
          value: clamped.toDouble(),
          label: valueLabel,
          onChanged: (v) {
            final next = v.round().clamp(min, max);
            if (next != clamped) onChanged(next);
          },
        ),
      ],
    );
  }
}
