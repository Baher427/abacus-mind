import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/orientation_guard.dart';
import '../../shared/widgets/quick_clear_button.dart';
import '../board/soroban_widget.dart';
import '../solver/custom_problem_solver_screen.dart';

/// Free Mode (Landscape): unrestricted Soroban up to 13 rods with an
/// ultra-slim top bar maximizing Soroban height, collapsible rod selector,
/// smart step Undo (`↶`), contextual `0` clear, target mode, and solver.
class FreeModeScreen extends StatefulWidget {
  const FreeModeScreen({
    super.key,
    this.forceMultiWindowForTest,
  });

  final bool? forceMultiWindowForTest;

  @override
  State<FreeModeScreen> createState() => _FreeModeScreenState();
}

class _FreeModeScreenState extends State<FreeModeScreen>
    with WidgetsBindingObserver {
  static const int _maxHistory = 40;
  static const MethodChannel _platformChannel =
      MethodChannel('com.abacusmind.app/platform');

  late SorobanBoard _board;
  final List<SorobanBoard> _history = [];
  int _rodCount = kDefaultSorobanRods;
  bool _initialized = false;
  bool _rodMenuOpen = false;
  bool _isInMultiWindow = false;
  bool? _manualRotateOverride;

  bool _targetMode = false;
  BigInt? _targetValue;
  bool _targetSolvedFlash = false;
  final _random = Random();

  List<SorobanStep>? _activeSteps;
  int _stepIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _isInMultiWindow = widget.forceMultiWindowForTest ?? false;
    _refreshMultiWindowState();
  }

  @override
  void didChangeMetrics() {
    super.didChangeMetrics();
    _refreshMultiWindowState();
  }

  Future<void> _refreshMultiWindowState() async {
    if (widget.forceMultiWindowForTest != null) {
      final forced = widget.forceMultiWindowForTest!;
      if (mounted && forced != _isInMultiWindow) {
        setState(() => _isInMultiWindow = forced);
      }
      return;
    }
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      final inMulti =
          await _platformChannel.invokeMethod<bool>('isInMultiWindowMode') ??
              false;
      if (mounted && inMulti != _isInMultiWindow) {
        setState(() => _isInMultiWindow = inMulti);
      }
    } catch (_) {
      // Ignore on unsupported runtimes.
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _rodCount = AppScope.of(context).settings.rodCount.clamp(
            kMinSorobanRods,
            kMaxSorobanRods,
          );
      _board = SorobanBoard.empty(rodCount: _rodCount);
      _initialized = true;
    }
  }

  void _pushHistory(SorobanBoard snapshot) {
    _history.add(snapshot);
    if (_history.length > _maxHistory) {
      _history.removeAt(0);
    }
  }

  void _undo() {
    if (_history.isEmpty) return;
    AppScope.of(context).feedback.playBeadDown();
    setState(() {
      _board = _history.removeLast();
      _targetSolvedFlash = false;
    });
  }

  void _setRodCount(int count) {
    final safe = count.clamp(kMinSorobanRods, kMaxSorobanRods);
    setState(() {
      _rodMenuOpen = false;
      if (safe == _rodCount) return;
      final currentVal = _board.value;
      final maxForNew = SorobanBoard.maxValueForRods(safe);
      _rodCount = safe;
      _activeSteps = null;
      _history.clear();
      _board = currentVal <= maxForNew
          ? SorobanBoard.fromValue(currentVal, rodCount: safe)
          : SorobanBoard.empty(rodCount: safe);
    });
  }

  void _onBoardChanged(SorobanBoard next) {
    setState(() {
      _pushHistory(_board);
      _board = next;
      if (_targetMode && _targetValue != null && next.value == _targetValue) {
        _targetSolvedFlash = true;
      }
    });

    if (_targetMode && _targetValue != null && next.value == _targetValue) {
      final controller = AppScope.of(context);
      controller.feedback.playSuccess();
      controller.recordFreeTargetSolved();
      Future<void>.delayed(const Duration(milliseconds: 650), () {
        if (!mounted || !_targetMode) return;
        _generateNextTarget();
      });
    }
  }

  void _generateNextTarget() {
    final maxBound = min(9999, _board.maxValue.toInt());
    final value = BigInt.from(1 + _random.nextInt(maxBound));
    setState(() {
      _targetValue = value;
      _targetSolvedFlash = false;
      _history.clear();
      _board = _board.reset();
    });
  }

  void _toggleTargetMode() {
    setState(() {
      _rodMenuOpen = false;
      _targetMode = !_targetMode;
      _activeSteps = null;
      _targetSolvedFlash = false;
      _history.clear();
      if (_targetMode) {
        _generateNextTarget();
      } else {
        _targetValue = null;
      }
    });
  }

  Future<void> _openStepCalculatorSheet() async {
    setState(() => _rodMenuOpen = false);
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => const CustomProblemSolverScreen(),
      ),
    );
  }

  // ignore: unused_element
  Future<void> _legacyStepCalculatorSheet() async {
    final l10n = AppLocalizations.of(context)!;
    setState(() => _rodMenuOpen = false);
    final aCtrl = TextEditingController(
      text: _board.value > BigInt.zero ? _board.value.toString() : '47',
    );
    final bCtrl = TextEditingController(text: '38');
    var isAdd = true;
    String? errorMsg;

    final result = await showModalBottomSheet<List<SorobanStep>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              4,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  l10n.solverTitle,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(l10n.solverSubtitle, style: const TextStyle(fontSize: 12.5)),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: [
                    ButtonSegment(value: true, label: Text(l10n.addPlus)),
                    ButtonSegment(value: false, label: Text(l10n.subtractMinus)),
                  ],
                  selected: {isAdd},
                  onSelectionChanged: (s) =>
                      setSheetState(() => isAdd = s.first),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: aCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l10n.firstNumber,
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        isAdd ? '+' : '−',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    Expanded(
                      child: TextField(
                        controller: bCtrl,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          labelText: l10n.secondNumber,
                          border: const OutlineInputBorder(),
                          isDense: true,
                        ),
                      ),
                    ),
                  ],
                ),
                if (errorMsg != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    errorMsg!,
                    style: TextStyle(
                      color: Theme.of(ctx).colorScheme.error,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: () {
                    final a = BigInt.tryParse(aCtrl.text.trim());
                    final b = BigInt.tryParse(bCtrl.text.trim());
                    if (a == null ||
                        b == null ||
                        a < BigInt.zero ||
                        b < BigInt.zero) {
                      setSheetState(
                        () => errorMsg = 'Enter valid non-negative integers.',
                      );
                      return;
                    }
                    try {
                      final steps = isAdd
                          ? SorobanCalculator.explainAddition(
                              a,
                              b,
                              rodCount: _rodCount,
                            )
                          : SorobanCalculator.explainSubtraction(
                              a,
                              b,
                              rodCount: _rodCount,
                            );
                      Navigator.of(ctx).pop(steps);
                    } catch (e) {
                      setSheetState(() => errorMsg = e.toString());
                    }
                  },
                  icon: const Icon(LucideIcons.play, size: 17),
                  label: Text(l10n.startWalkthrough),
                ),
              ],
            ),
          );
        },
      ),
    );

    if (result != null && result.isNotEmpty) {
      setState(() {
        _targetMode = false;
        _targetValue = null;
        _history.clear();
        _activeSteps = result;
        _stepIndex = 0;
        _board = result.first.resultBoard;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final theme = controller.activeTheme;
    final cs = Theme.of(context).colorScheme;
    final currentStep = _activeSteps != null ? _activeSteps![_stepIndex] : null;
    final highlightRods =
        (currentStep != null && currentStep.rodIndex >= 0)
            ? {currentStep.rodIndex}
            : const <int>{};

    return PopScope(
      canPop: !_rodMenuOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _rodMenuOpen) {
          setState(() => _rodMenuOpen = false);
        }
      },
      child: LandscapeGuard(
        child: Scaffold(
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final availW = constraints.maxWidth.isFinite
                    ? constraints.maxWidth
                    : MediaQuery.sizeOf(context).width;
                final availH = constraints.maxHeight.isFinite
                    ? constraints.maxHeight
                    : MediaQuery.sizeOf(context).height;
                final isTallViewport = availH > availW * 1.15;
                final autoRotate =
                    isTallViewport && (_isInMultiWindow || availW < 420);
                final rotated = _manualRotateOverride ?? autoRotate;
                final showRotateToggle = _isInMultiWindow ||
                    isTallViewport ||
                    _manualRotateOverride != null;

                final workspace = Stack(
                  key: Key(rotated
                      ? 'free_mode_rotated_workspace'
                      : 'free_mode_standard_workspace'),
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 2, 6, 4),
                      child: Column(
                        children: [
                          SizedBox(
                            height: 32,
                            child: LayoutBuilder(
                              builder: (context, hdrBox) {
                                final minTitleReserve =
                                    hdrBox.maxWidth < 340 ? 78.0 : 96.0;
                                final maxToolsW = max(
                                  80.0,
                                  hdrBox.maxWidth - 28.0 - minTitleReserve,
                                );
                                return Row(
                                  children: [
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints(
                                        minWidth: 26,
                                        minHeight: 26,
                                      ),
                                      iconSize: 18,
                                      icon: const BackButtonIcon(),
                                      onPressed: () =>
                                          Navigator.of(context).maybePop(),
                                    ),
                                    const SizedBox(width: 2),
                                    Expanded(
                                      child: _targetMode && _targetValue != null
                                          ? Align(
                                              alignment: AlignmentDirectional
                                                  .centerStart,
                                              child: Container(
                                                height: 24,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 8,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: cs.surface,
                                                  borderRadius:
                                                      BorderRadius.circular(
                                                    999,
                                                  ),
                                                  border: Border.all(
                                                    color: _targetSolvedFlash
                                                        ? const Color(
                                                            0xFF2E7D32,
                                                          )
                                                        : theme.primary
                                                            .withValues(
                                                            alpha: 0.7,
                                                          ),
                                                    width: 1.2,
                                                  ),
                                                ),
                                                child: Directionality(
                                                  textDirection:
                                                      TextDirection.ltr,
                                                  child: FittedBox(
                                                    fit: BoxFit.scaleDown,
                                                    child: Row(
                                                      mainAxisSize:
                                                          MainAxisSize.min,
                                                      children: [
                                                        Icon(
                                                          LucideIcons.target,
                                                          size: 12.5,
                                                          color: _targetSolvedFlash
                                                              ? const Color(
                                                                  0xFF2E7D32,
                                                                )
                                                              : theme.primary,
                                                        ),
                                                        const SizedBox(
                                                          width: 4,
                                                        ),
                                                        Text(
                                                          SorobanBoard
                                                              .formatBigInt(
                                                            _targetValue!,
                                                          ),
                                                          key: const Key(
                                                            'free_mode_target',
                                                          ),
                                                          style: TextStyle(
                                                            fontSize: 12.5,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            color: _targetSolvedFlash
                                                                ? const Color(
                                                                    0xFF2E7D32,
                                                                  )
                                                                : theme.primary,
                                                          ),
                                                        ),
                                                      ],
                                                    ),
                                                  ),
                                                ),
                                              ),
                                            )
                                          : Align(
                                              alignment: AlignmentDirectional
                                                  .centerStart,
                                              child: FittedBox(
                                                fit: BoxFit.scaleDown,
                                                alignment: AlignmentDirectional
                                                    .centerStart,
                                                child: Text(
                                                  l10n.freeMode,
                                                  key: const Key(
                                                    'free_mode_title_text',
                                                  ),
                                                  maxLines: 1,
                                                  softWrap: false,
                                                  style: const TextStyle(
                                                    fontSize: 13.5,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                                ),
                                              ),
                                            ),
                                    ),
                                    ConstrainedBox(
                                      constraints: BoxConstraints(
                                        maxWidth: maxToolsW,
                                      ),
                                      child: SingleChildScrollView(
                                        scrollDirection: Axis.horizontal,
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            QuickUndoButton(
                                              visible: _history.isNotEmpty,
                                              theme: theme,
                                              tooltip: l10n.prev,
                                              onPressed: _undo,
                                            ),
                                            QuickClearButton(
                                              visible:
                                                  _board.value > BigInt.zero,
                                              theme: theme,
                                              tooltip: l10n.clear,
                                              onPressed: () {
                                                controller.feedback.playSweep();
                                                setState(() {
                                                  _pushHistory(_board);
                                                  _board = _board.reset();
                                                });
                                              },
                                            ),
                                            const SizedBox(width: 2),
                                            Material(
                                              color: cs.surface,
                                              shape: const StadiumBorder(),
                                              child: InkWell(
                                                key: const Key(
                                                  'rod_picker_toggle',
                                                ),
                                                customBorder:
                                                    const StadiumBorder(),
                                                onTap: () => setState(
                                                  () => _rodMenuOpen =
                                                      !_rodMenuOpen,
                                                ),
                                                child: Container(
                                                  height: 24,
                                                  padding: const EdgeInsets
                                                      .symmetric(horizontal: 7),
                                                  decoration: BoxDecoration(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                      999,
                                                    ),
                                                    border: Border.all(
                                                      color: cs.outlineVariant,
                                                      width: 1.0,
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      const Icon(
                                                        LucideIcons.columns3,
                                                        size: 12,
                                                      ),
                                                      const SizedBox(width: 3),
                                                      Text(
                                                        '$_rodCount',
                                                        style: const TextStyle(
                                                          fontWeight:
                                                              FontWeight.w800,
                                                          fontSize: 11.5,
                                                        ),
                                                      ),
                                                      Icon(
                                                        _rodMenuOpen
                                                            ? LucideIcons
                                                                .chevronUp
                                                            : LucideIcons
                                                                .chevronDown,
                                                        size: 13,
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            ),
                                            if (showRotateToggle) ...[
                                              const SizedBox(width: 2),
                                              IconButton(
                                                key: const Key(
                                                  'free_mode_rotate_toggle',
                                                ),
                                                visualDensity:
                                                    VisualDensity.compact,
                                                padding: EdgeInsets.zero,
                                                constraints:
                                                    const BoxConstraints(
                                                  minWidth: 26,
                                                  minHeight: 26,
                                                ),
                                                iconSize: 16,
                                                tooltip: Localizations.localeOf(
                                                          context,
                                                        ).languageCode ==
                                                        'ar'
                                                    ? 'تدوير المعداد'
                                                    : 'Rotate abacus',
                                                icon: Icon(
                                                  LucideIcons.rotateCw,
                                                  color: rotated
                                                      ? theme.primary
                                                      : null,
                                                ),
                                                onPressed: () => setState(() {
                                                  _manualRotateOverride =
                                                      !rotated;
                                                }),
                                              ),
                                            ],
                                            const SizedBox(width: 2),
                                            IconButton(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(
                                                minWidth: 26,
                                                minHeight: 26,
                                              ),
                                              iconSize: 17,
                                              tooltip: l10n.target,
                                              icon: Icon(
                                                _targetMode
                                                    ? LucideIcons.x
                                                    : LucideIcons.target,
                                                color: _targetMode
                                                    ? theme.primary
                                                    : null,
                                              ),
                                              onPressed: _toggleTargetMode,
                                            ),
                                            IconButton(
                                              visualDensity:
                                                  VisualDensity.compact,
                                              padding: EdgeInsets.zero,
                                              constraints: const BoxConstraints(
                                                minWidth: 26,
                                                minHeight: 26,
                                              ),
                                              iconSize: 17,
                                              tooltip: l10n.solver,
                                              icon: const Icon(
                                                LucideIcons.bookOpen,
                                              ),
                                              onPressed:
                                                  _openStepCalculatorSheet,
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 2),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, boardBox) => Center(
                                child: SorobanWidget(
                                  board: _board,
                                  theme: theme,
                                  beadShape: controller.settings.beadShape,
                                  showPlaceValues:
                                      controller.settings.showPlaceValues,
                                  showRodDigits:
                                      controller.settings.showNumericReadout,
                                  highlightRods: highlightRods,
                                  onBeadMovedDirection: (towardBeam) =>
                                      towardBeam
                                          ? controller.feedback.playBeadUp()
                                          : controller.feedback.playBeadDown(),
                                  onQuickClear: controller.feedback.playSweep,
                                  onBoardChanged: _onBoardChanged,
                                  maxHeight:
                                      boardBox.maxHeight.clamp(120.0, 580.0),
                                ),
                              ),
                            ),
                          ),
                          if (currentStep != null) ...[
                            const SizedBox(height: 4),
                            Card(
                              margin: EdgeInsets.zero,
                              color:
                                  cs.secondaryContainer.withValues(alpha: 0.65),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${_stepIndex + 1}/${_activeSteps!.length} • ${currentStep.description}',
                                        style: const TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    OutlinedButton(
                                      style: OutlinedButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      onPressed: _stepIndex > 0
                                          ? () {
                                              setState(() {
                                                _stepIndex--;
                                                _board =
                                                    _activeSteps![_stepIndex]
                                                        .resultBoard;
                                              });
                                            }
                                          : null,
                                      child: Text(l10n.prev),
                                    ),
                                    const SizedBox(width: 4),
                                    FilledButton(
                                      style: FilledButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      onPressed:
                                          _stepIndex < _activeSteps!.length - 1
                                              ? () {
                                                  controller.feedback
                                                      .playBeadUp();
                                                  setState(() {
                                                    _stepIndex++;
                                                    _board = _activeSteps![
                                                            _stepIndex]
                                                        .resultBoard;
                                                  });
                                                }
                                              : null,
                                      child: Text(l10n.nextStep),
                                    ),
                                    IconButton(
                                      visualDensity: VisualDensity.compact,
                                      constraints: const BoxConstraints(
                                        minWidth: 28,
                                        minHeight: 28,
                                      ),
                                      icon: const Icon(LucideIcons.x, size: 15),
                                      onPressed: () =>
                                          setState(() => _activeSteps = null),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (_rodMenuOpen) ...[
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.translucent,
                          onTap: () => setState(() => _rodMenuOpen = false),
                        ),
                      ),
                      Positioned(
                        top: 38,
                        right: 12,
                        child: Material(
                          elevation: 10,
                          borderRadius: BorderRadius.circular(18),
                          color: cs.surface,
                          child: Container(
                            key: const Key('rod_picker_popover'),
                            width: 260,
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: cs.outlineVariant),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  l10n.chooseRods,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 13.5,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 6,
                                  runSpacing: 6,
                                  children: [
                                    for (var r = kMinSorobanRods;
                                        r <= kMaxSorobanRods;
                                        r++)
                                      ChoiceChip(
                                        key: Key('pick_rod_$r'),
                                        label: Text('$r'),
                                        selected: _rodCount == r,
                                        onSelected: (_) => _setRodCount(r),
                                      ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                );

                if (rotated) {
                  return RotatedBox(
                    key: const Key('free_mode_rotated_box'),
                    quarterTurns: 1,
                    child: SizedBox(
                      width: availH,
                      height: availW,
                      child: workspace,
                    ),
                  );
                }
                return workspace;
              },
            ),
          ),
        ),
      ),
    );
  }
}
