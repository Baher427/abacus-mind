import 'package:flutter/material.dart';

import '../../core/engine/soroban_rule_engine.dart';
import '../../l10n/app_localizations.dart';
import 'l10n_helpers.dart';

/// Shared rule & digit selector built with clean M3 dropdowns:
/// - **Digits Dropdown** (`Ones 1` → `Millions 7`) + Fixed/Mixed toggle
/// - **Calculation Rule Dropdown** (`Direct Only`, `Small Friends 5`,
///   `Big Friends 10`, `All Rules`)
/// - Independent **`+` (Add)** and **`−` (Subtract)** friend selectors
///   so users can drill even a single rule like `+4`, `−3`, `+9`, or `−7`.
class RuleConfigSection extends StatelessWidget {
  const RuleConfigSection({
    super.key,
    required this.config,
    required this.onChanged,
    this.showOperationsToggle = true,
  });

  final SorobanRuleConfig config;
  final ValueChanged<SorobanRuleConfig> onChanged;
  final bool showOperationsToggle;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Digits Dropdown (1..7 Millions) + Fixed vs Mixed toggle
        DropdownButtonFormField<int>(
          key: const Key('rule_digits_dropdown'),
          initialValue: config.digits.clamp(1, 7),
          isExpanded: true,
          decoration: InputDecoration(
            labelText: l10n.digitsLabel,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          ),
          items: List.generate(7, (idx) {
            final d = idx + 1;
            return DropdownMenuItem(
              value: d,
              child: Text(localizedPlaceDigitsLabel(l10n, d)),
            );
          }),
          onChanged: (v) {
            if (v != null) onChanged(config.copyWith(digits: v));
          },
        ),
        const SizedBox(height: 10),
        SegmentedButton<bool>(
          style: SegmentedButton.styleFrom(
            visualDensity: VisualDensity.compact,
          ),
          segments: [
            ButtonSegment(
              value: false,
              label: Text(
                l10n.digitsFixed,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            ButtonSegment(
              value: true,
              label: Text(
                l10n.digitsMixed,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
          selected: {config.mixedDigits},
          onSelectionChanged: (sel) =>
              onChanged(config.copyWith(mixedDigits: sel.first)),
        ),
        if (showOperationsToggle) ...[
          const SizedBox(height: 10),
          SegmentedButton<bool>(
            style: SegmentedButton.styleFrom(
              visualDensity: VisualDensity.compact,
            ),
            segments: [
              ButtonSegment(
                value: false,
                label: Text(
                  l10n.opAddOnly,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              ButtonSegment(
                value: true,
                label: Text(
                  l10n.opAddSub,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
            selected: {config.allowSubtraction},
            onSelectionChanged: (sel) =>
                onChanged(config.copyWith(allowSubtraction: sel.first)),
          ),
        ],
        const SizedBox(height: 14),
        // Calculation Rule Dropdown
        DropdownButtonFormField<SorobanRuleMode>(
          key: const Key('rule_mode_dropdown'),
          initialValue: config.ruleMode,
          isExpanded: true,
          decoration: InputDecoration(
            labelText: l10n.ruleModeLabel,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          ),
          items: SorobanRuleMode.values
              .map(
                (m) => DropdownMenuItem(
                  value: m,
                  child: Text(localizedRuleModeName(l10n, m)),
                ),
              )
              .toList(),
          onChanged: (v) {
            if (v != null) onChanged(config.copyWith(ruleMode: v));
          },
        ),
        if (config.ruleMode == SorobanRuleMode.smallFriends5) ...[
          const SizedBox(height: 12),
          _FriendSignRow(
            label: l10n.addFriendsLabel,
            sign: '+',
            maxDigit: 4,
            selected: config.smallFriendsAdd,
            otherSelected: config.smallFriendsSub,
            allLabel: l10n.selectAll,
            accent: const Color(0xFF2E7D32),
            onChanged: (next) =>
                onChanged(config.copyWith(smallFriendsAdd: next)),
          ),
          if (config.allowSubtraction) ...[
            const SizedBox(height: 8),
            _FriendSignRow(
              label: l10n.subFriendsLabel,
              sign: '−',
              maxDigit: 4,
              selected: config.smallFriendsSub,
              otherSelected: config.smallFriendsAdd,
              allLabel: l10n.selectAll,
              accent: const Color(0xFFC62828),
              onChanged: (next) =>
                  onChanged(config.copyWith(smallFriendsSub: next)),
            ),
          ],
        ],
        if (config.ruleMode == SorobanRuleMode.bigFriends10) ...[
          const SizedBox(height: 12),
          _FriendSignRow(
            label: l10n.addFriendsLabel,
            sign: '+',
            maxDigit: 9,
            selected: config.bigFriendsAdd,
            otherSelected: config.bigFriendsSub,
            allLabel: l10n.selectAll,
            accent: const Color(0xFF2E7D32),
            onChanged: (next) =>
                onChanged(config.copyWith(bigFriendsAdd: next)),
          ),
          if (config.allowSubtraction) ...[
            const SizedBox(height: 8),
            _FriendSignRow(
              label: l10n.subFriendsLabel,
              sign: '−',
              maxDigit: 9,
              selected: config.bigFriendsSub,
              otherSelected: config.bigFriendsAdd,
              allLabel: l10n.selectAll,
              accent: const Color(0xFFC62828),
              onChanged: (next) =>
                  onChanged(config.copyWith(bigFriendsSub: next)),
            ),
          ],
          const SizedBox(height: 4),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            activeColor: cs.primary,
            title: Text(l10n.combo510Label),
            value: config.includeCombo510,
            onChanged: (v) =>
                onChanged(config.copyWith(includeCombo510: v ?? true)),
          ),
        ],
        if (SorobanRuleEngine.exceedsStrictDirectAddOnlyCeiling(config)) ...[
          const SizedBox(height: 10),
          Container(
            key: const Key('direct_add_only_ceiling_banner'),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.tertiaryContainer.withValues(alpha: 0.7),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: cs.tertiary.withValues(alpha: 0.45)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.directAddOnlyCeilingNote,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: cs.onTertiaryContainer,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    ActionChip(
                      label: Text(l10n.enableSubtractionAction),
                      onPressed: () =>
                          onChanged(config.copyWith(allowSubtraction: true)),
                    ),
                    ActionChip(
                      label: Text(l10n.clampToFiveRowsAction),
                      onPressed: () => onChanged(
                        config.copyWith(
                          rowCount: SorobanRuleEngine.maxStrictDirectAddOnlyRows,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _FriendSignRow extends StatelessWidget {
  const _FriendSignRow({
    required this.label,
    required this.sign,
    required this.maxDigit,
    required this.selected,
    required this.otherSelected,
    required this.allLabel,
    required this.accent,
    required this.onChanged,
  });

  final String label;
  final String sign;
  final int maxDigit;
  final Set<int> selected;
  final Set<int> otherSelected;
  final String allLabel;
  final Color accent;
  final ValueChanged<Set<int>> onChanged;

  @override
  Widget build(BuildContext context) {
    final fullSet = {for (var i = 1; i <= maxDigit; i++) i};
    final isAll = selected.length == maxDigit;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: accent,
              ),
            ),
            const Spacer(),
            TextButton(
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                minimumSize: const Size(0, 26),
              ),
              onPressed: () => onChanged(isAll ? {1} : fullSet),
              child: Text(
                allLabel,
                style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 5,
          runSpacing: 5,
          children: List.generate(maxDigit, (idx) {
            final d = idx + 1;
            final isOn = selected.contains(d);
            return FilterChip(
              key: Key('friend_${sign == '+' ? 'add' : 'sub'}_$d'),
              visualDensity: VisualDensity.compact,
              selectedColor: accent.withValues(alpha: 0.18),
              checkmarkColor: accent,
              label: Text(
                '$sign$d',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: isOn ? accent : null,
                ),
              ),
              selected: isOn,
              onSelected: (val) {
                final next = {...selected};
                if (val) {
                  next.add(d);
                } else if (next.length > 1 || otherSelected.isNotEmpty) {
                  next.remove(d);
                }
                onChanged(next);
              },
            );
          }),
        ),
      ],
    );
  }
}
