import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_rule_engine.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/l10n_helpers.dart';
import '../../shared/widgets/responsive.dart';
import '../../shared/widgets/rule_config_section.dart';
import 'flash_play_screen.dart';

/// Persisted Flash Anzan setup screen split cleanly into **2 dedicated tabs**:
/// - **Training** (`تدريب`): mental calculation flow (`?` -> tap reveal -> hold 2s next).
/// - **Challenge** (`تحدي`): interactive answer mode (bottom-docked keyboard or Soroban).
/// Inner `TabBarView` disables horizontal drag so `AppShellScreen` owns root tab swiping.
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

    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: !widget.isTab,
        title: Text(l10n.flashTitle),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            child: Container(
              height: 42,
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
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(LucideIcons.eye, size: 15),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            l10n.flashTabTraining,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Tab(
                    key: const Key('flash_tab_challenge'),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(LucideIcons.trophy, size: 15),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            l10n.flashTabChallenge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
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
    final cfg = controller.flashConfig;
    final rule = cfg.ruleConfig;
    final cs = Theme.of(context).colorScheme;
    final palette = FlashPaletteTokens.forPreset(cfg.colorPreset);
    final isTraining = mode == FlashPlayMode.training;

    void update(FlashSessionConfig next) => controller.updateFlashConfig(next);

    final sessionDropdownValue = cfg.endlessSession ? 0 : rule.questionCount;
    final safeSessionValue =
        (sessionDropdownValue == 0 ||
                _sessionSizeOptions.contains(sessionDropdownValue))
            ? sessionDropdownValue
            : 10;

    return AdaptivePageContainer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          // Mode hint card explaining Training vs Challenge briefly.
          Container(
            margin: const EdgeInsets.only(bottom: 12),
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
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: RuleConfigSection(
                config: rule,
                onChanged: (nextRule) =>
                    update(cfg.copyWith(ruleConfig: nextRule)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  DropdownButtonFormField<int>(
                    key: ValueKey('flash_count_dropdown_${mode.name}'),
                    initialValue: _countOptions.contains(rule.rowCount)
                        ? rule.rowCount
                        : 5,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.flashCountLabel,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                    items: _countOptions
                        .map(
                          (c) => DropdownMenuItem(
                            value: c,
                            child: Text('$c'),
                          ),
                        )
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
                          maxLines: 1,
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
                  DropdownButtonFormField<int>(
                    key: ValueKey('flash_session_dropdown_${mode.name}'),
                    initialValue: safeSessionValue,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.sessionTypeLabel,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                    items: [
                      DropdownMenuItem(
                        value: 0,
                        child: Text(
                          l10n.sessionEndless,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      for (final c in _sessionSizeOptions)
                        DropdownMenuItem(
                          value: c,
                          child: Text(
                            '${l10n.sessionFixed}: $c',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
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
          ),
          const SizedBox(height: 12),
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(14),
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
                    SegmentedButton<FlashInputMode>(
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
                  DropdownButtonFormField<FlashAnimationStyle>(
                    key: ValueKey('flash_animation_dropdown_${mode.name}'),
                    initialValue: cfg.animationStyle,
                    isExpanded: true,
                    decoration: InputDecoration(
                      labelText: l10n.flashAnimationLabel,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                    ),
                    items: FlashAnimationStyle.values
                        .map(
                          (style) => DropdownMenuItem(
                            value: style,
                            child: Text(
                              localizedFlashAnimationName(l10n, style),
                            ),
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
                        child: DropdownButtonFormField<FlashSoundProfile>(
                          key: ValueKey(
                            'flash_sound_profile_dropdown_${mode.name}',
                          ),
                          initialValue: cfg.soundProfile,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: l10n.flashSoundProfileLabel,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 10,
                            ),
                          ),
                          items: FlashSoundProfile.values
                              .map(
                                (p) => DropdownMenuItem(
                                  value: p,
                                  child: Text(
                                    localizedFlashSoundName(l10n, p),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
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
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: FilledButton.icon(
              key: isTraining
                  ? const Key('start_flash_training_button')
                  : const Key('start_flash_button'),
              onPressed: () => _start(context, mode),
              icon: Icon(
                isTraining ? LucideIcons.eye : LucideIcons.zap,
                size: 18,
              ),
              label: Text(
                isTraining ? l10n.startFlashTraining : l10n.startFlash,
                style: const TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
