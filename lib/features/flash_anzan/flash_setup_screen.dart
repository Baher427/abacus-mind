import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/engine/soroban_rule_engine.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/l10n_helpers.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/rule_config_section.dart';
import '../../shared/widgets/unified_controls.dart';
import 'flash_play_screen.dart';

/// Persisted Flash Anzan setup screen split cleanly into **2 dedicated tabs**:
/// - **Training** (`تدريب`): mental calculation flow (`?` -> tap reveal -> hold 2s next).
/// - **Challenge** (`تحدي`): interactive answer mode (bottom-docked keyboard or Soroban).
/// Supports **Add/Sub Rules**, **Multiplication (`1..5 × 1..5`)**, and **Division
/// (`1..6 ÷ 1..5` + optional terminating decimals)** across both modes.
class FlashSetupScreen extends StatefulWidget {
  const FlashSetupScreen({super.key, this.isTab = false});

  final bool isTab;

  @override
  State<FlashSetupScreen> createState() => _FlashSetupScreenState();
}

class _FlashSetupScreenState extends State<FlashSetupScreen>
    with SingleTickerProviderStateMixin {
  static const _countOptions = [3, 5, 7, 10, 12, 15, 20, 25, 30];
  static const _sessionSizeOptions = [5, 10, 15, 20, 30, 50];

  late TabController _tabController;
  bool _syncedInitialTab = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(_onTabSelected);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_syncedInitialTab) {
      _syncedInitialTab = true;
      final mode = AppScope.of(context).flashConfig.playMode;
      final targetIdx = mode == FlashPlayMode.training ? 0 : 1;
      if (_tabController.index != targetIdx) {
        _tabController.index = targetIdx;
      }
    }
  }

  void _onTabSelected() {
    if (_tabController.indexIsChanging || !mounted) return;
    final controller = AppScope.of(context);
    final nextMode = _tabController.index == 0
        ? FlashPlayMode.training
        : FlashPlayMode.challenge;
    if (controller.flashConfig.playMode != nextMode) {
      controller.updateFlashConfig(
        controller.flashConfig.copyWith(playMode: nextMode),
      );
    }
  }

  @override
  void dispose() {
    _tabController.removeListener(_onTabSelected);
    _tabController.dispose();
    super.dispose();
  }

  void _start(BuildContext context, FlashPlayMode mode) {
    final base = AppScope.of(context).flashConfig;
    final config = base.copyWith(playMode: mode);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => FlashPlayScreen(initialConfig: config),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final rm = ResponsiveMetrics.of(context);

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.isTab,
        title: Text(l10n.flashTitle),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(rm.tabBarHeight + 8),
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              rm.horizontalPadding,
              0,
              rm.horizontalPadding,
              8,
            ),
            child: Container(
              height: rm.tabBarHeight,
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(14),
              ),
              child: TabBar(
                controller: _tabController,
                dividerColor: Colors.transparent,
                indicatorSize: TabBarIndicatorSize.tab,
                indicator: BoxDecoration(
                  color: cs.primary,
                  borderRadius: BorderRadius.circular(12),
                ),
                labelColor: cs.onPrimary,
                unselectedLabelColor: cs.onSurfaceVariant,
                labelStyle: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
                tabs: [
                  Tab(
                    key: const Key('flash_tab_training'),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(LucideIcons.eye, size: 15),
                          const SizedBox(width: 6),
                          Text(l10n.flashTabTraining, maxLines: 1),
                        ],
                      ),
                    ),
                  ),
                  Tab(
                    key: const Key('flash_tab_challenge'),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(LucideIcons.trophy, size: 15),
                          const SizedBox(width: 6),
                          Text(l10n.flashTabChallenge, maxLines: 1),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        // Keep root horizontal swipe exclusively for AppShellScreen.
        physics: const NeverScrollableScrollPhysics(),
        children: [
          _buildModePane(context, FlashPlayMode.training),
          _buildModePane(context, FlashPlayMode.challenge),
        ],
      ),
    );
  }

  Widget _buildModePane(BuildContext context, FlashPlayMode mode) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final rm = ResponsiveMetrics.of(context);
    final cfg = controller.flashConfig;
    final rule = cfg.ruleConfig;
    final op = cfg.operation;
    final cs = Theme.of(context).colorScheme;
    final palette = FlashPaletteTokens.forPreset(cfg.colorPreset);
    final isTraining = mode == FlashPlayMode.training;
    final isRules = op == SorobanOperation.verticalChain;
    final isDiv = op == SorobanOperation.division;

    void update(FlashSessionConfig next) => controller.updateFlashConfig(next);

    final sessionDropdownValue = cfg.endlessSession ? 0 : rule.questionCount;
    final safeSessionValue =
        (sessionDropdownValue == 0 ||
                _sessionSizeOptions.contains(sessionDropdownValue))
            ? sessionDropdownValue
            : 10;

    return AdaptivePageContainer(
      child: ListView(
        padding: EdgeInsets.fromLTRB(
          rm.horizontalPadding,
          10,
          rm.horizontalPadding,
          28,
        ),
        children: [
          // Mode hint card explaining Training vs Challenge briefly.
          Container(
            margin: EdgeInsets.only(bottom: rm.sectionGap),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: cs.primaryContainer.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              children: [
                Icon(
                  isTraining ? LucideIcons.eye : LucideIcons.keyboard,
                  size: 18,
                  color: cs.primary,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    isTraining
                        ? l10n.flashTrainingModeHint
                        : l10n.flashChallengeModeHint,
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

          // Unified operation selector: Add/Sub Rules | Multiply | Divide
          Padding(
            padding: EdgeInsets.only(bottom: rm.sectionGap),
            child: UnifiedOperationSelector(
              selected: op,
              rulesKey: Key('flash_op_rules_${mode.name}'),
              multKey: Key('flash_op_mult_${mode.name}'),
              divKey: Key('flash_op_div_${mode.name}'),
              onChanged: (nextOp) => update(cfg.copyWith(operation: nextOp)),
            ),
          ),

          // Operation-specific configuration card
          UnifiedSettingsCard(
            child: isRules
                ? RuleConfigSection(
                    config: rule,
                    onChanged: (nextRule) =>
                        update(cfg.copyWith(ruleConfig: nextRule)),
                  )
                : UnifiedMultDivSection(
                    isDivision: isDiv,
                    config: cfg.multDivConfig,
                    keyPrefix: isDiv
                        ? 'flash_div_${mode.name}'
                        : 'flash_mult_${mode.name}',
                    decimalsSwitchKey:
                        Key('flash_div_decimals_switch_${mode.name}'),
                    onChanged: (nextMd) =>
                        update(cfg.copyWith(multDivConfig: nextMd)),
                  ),
          ),
          SizedBox(height: rm.sectionGap),

          // Timing & session configuration card
          UnifiedSettingsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isRules) ...[
                  UnifiedDropdownField<int>(
                    fieldKey: ValueKey('flash_count_dropdown_${mode.name}'),
                    value: _countOptions.contains(rule.rowCount)
                        ? rule.rowCount
                        : 5,
                    label: l10n.flashCountLabel,
                    prefixIcon: LucideIcons.listOrdered,
                    items: _countOptions
                        .map((c) => UnifiedDropdownField.textItem(c, '$c'))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) {
                        update(
                          cfg.copyWith(ruleConfig: rule.copyWith(rowCount: v)),
                        );
                      }
                    },
                  ),
                  const SizedBox(height: 14),
                ],
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        l10n.flashSpeedLabel,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      l10n.flashSpeedValue(
                        (cfg.speedMs / 1000).toStringAsFixed(2),
                      ),
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                        color: cs.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
                Slider(
                  min: 150,
                  max: 3000,
                  divisions: 57,
                  value: cfg.speedMs.toDouble().clamp(150, 3000),
                  label: '${(cfg.speedMs / 1000).toStringAsFixed(2)}s',
                  onChanged: (v) => update(
                    cfg.copyWith(speedMs: (v / 50).round() * 50),
                  ),
                ),
                const SizedBox(height: 8),
                UnifiedDropdownField<int>(
                  fieldKey: ValueKey('flash_session_dropdown_${mode.name}'),
                  value: safeSessionValue,
                  label: l10n.sessionTypeLabel,
                  prefixIcon: LucideIcons.repeat,
                  items: [
                    UnifiedDropdownField.textItem(0, l10n.sessionEndless),
                    for (final c in _sessionSizeOptions)
                      UnifiedDropdownField.textItem(
                        c,
                        '${l10n.sessionFixed}: $c',
                      ),
                  ],
                  onChanged: (v) {
                    if (v == null) return;
                    if (v == 0) {
                      update(cfg.copyWith(endlessSession: true));
                    } else {
                      update(
                        cfg.copyWith(
                          endlessSession: false,
                          ruleConfig: rule.copyWith(questionCount: v),
                        ),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          SizedBox(height: rm.sectionGap),

          // Display, color palette & audio card
          UnifiedSettingsCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isTraining) ...[
                  Text(
                    l10n.flashInputLabel,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  UnifiedSegmentedControl<FlashInputMode>(
                    segments: [
                      ButtonSegment(
                        value: FlashInputMode.keypad,
                        icon: const Icon(LucideIcons.keyboard, size: 16),
                        label: Text(
                          l10n.inputKeypad,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      ButtonSegment(
                        value: FlashInputMode.soroban,
                        icon: const Icon(LucideIcons.grid3x3, size: 16),
                        label: Text(
                          l10n.inputSoroban,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                    selected: {cfg.inputMode},
                    onSelectionChanged: (sel) =>
                        update(cfg.copyWith(inputMode: sel.first)),
                  ),
                  const SizedBox(height: 14),
                ],
                Text(
                  l10n.flashColorLabel,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  key: ValueKey('flash_color_preview_box_${mode.name}'),
                  width: double.infinity,
                  height: 68,
                  decoration: BoxDecoration(
                    color: Color(palette.stageBgArgb),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: Color(palette.numberArgb).withValues(alpha: 0.45),
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        child: Text(
                          '482',
                          style: TextStyle(
                            color: Color(palette.numberArgb),
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 2,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: FlashColorPreset.values.map((preset) {
                    final pTokens = FlashPaletteTokens.forPreset(preset);
                    final selected = cfg.colorPreset == preset;
                    return ChoiceChip(
                      key: Key('flash_palette_${preset.name}'),
                      selected: selected,
                      avatar: CircleAvatar(
                        radius: 7,
                        backgroundColor: Color(pTokens.numberArgb),
                      ),
                      label: Text(
                        localizedFlashColorName(l10n, preset),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onSelected: (_) =>
                          update(cfg.copyWith(colorPreset: preset)),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 14),
                UnifiedDropdownField<FlashAnimationStyle>(
                  fieldKey: ValueKey('flash_animation_dropdown_${mode.name}'),
                  value: cfg.animationStyle,
                  label: l10n.flashAnimationLabel,
                  prefixIcon: LucideIcons.sparkles,
                  items: FlashAnimationStyle.values
                      .map(
                        (style) => UnifiedDropdownField.textItem(
                          style,
                          localizedFlashAnimationName(l10n, style),
                        ),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) {
                      update(cfg.copyWith(animationStyle: v));
                    }
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: UnifiedDropdownField<FlashSoundProfile>(
                        fieldKey: ValueKey(
                          'flash_sound_profile_dropdown_${mode.name}',
                        ),
                        value: cfg.soundProfile,
                        label: l10n.flashSoundProfileLabel,
                        prefixIcon: LucideIcons.volume2,
                        items: FlashSoundProfile.values
                            .map(
                              (p) => UnifiedDropdownField.textItem(
                                p,
                                localizedFlashSoundName(l10n, p),
                              ),
                            )
                            .toList(),
                        onChanged: (v) {
                          if (v == null) return;
                          update(
                            cfg.copyWith(
                              soundProfile: v,
                              tickSound: v != FlashSoundProfile.silent,
                            ),
                          );
                          controller.feedback.previewFlashSound(v.name);
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filledTonal(
                      key: ValueKey('flash_preview_sound_button_${mode.name}'),
                      tooltip: l10n.previewAction,
                      onPressed: () => controller.feedback
                          .previewFlashSound(cfg.soundProfile.name),
                      icon: const Icon(LucideIcons.play, size: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${l10n.flashVolumeLabel} ${(controller.settings.flashVolume * 100).round()}%',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Slider(
                  key: ValueKey('flash_volume_slider_${mode.name}'),
                  value: controller.settings.flashVolume,
                  min: 0.0,
                  max: 1.0,
                  divisions: 20,
                  onChanged: controller.settings.soundEnabled
                      ? (v) => controller.setFlashVolume(v)
                      : null,
                  onChangeEnd: controller.settings.soundEnabled
                      ? (_) => controller.feedback
                          .previewFlashSound(cfg.soundProfile.name)
                      : null,
                ),
                SwitchListTile(
                  key: ValueKey('flash_cue_sounds_toggle_${mode.name}'),
                  contentPadding: EdgeInsets.zero,
                  secondary: const Icon(LucideIcons.bell, size: 19),
                  title: Text(l10n.flashCueSoundsTitle),
                  subtitle: Text(l10n.flashCueSoundsSubtitle),
                  value: cfg.cueSoundsEnabled,
                  onChanged: (v) => update(cfg.copyWith(cueSoundsEnabled: v)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          UnifiedPrimaryButton(
            buttonKey: isTraining
                ? const Key('start_flash_training_button')
                : const Key('start_flash_button'),
            onPressed: () => _start(context, mode),
            icon: isTraining ? LucideIcons.eye : LucideIcons.zap,
            label: isTraining ? l10n.startFlashTraining : l10n.startFlash,
          ),
        ],
      ),
    );
  }
}
