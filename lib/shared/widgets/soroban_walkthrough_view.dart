import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/engine/soroban_problem_generator.dart';
import '../../core/engine/soroban_walkthrough_engine.dart';
import '../../core/theme/soroban_theme.dart';
import '../../features/board/soroban_widget.dart';
import '../../l10n/app_localizations.dart';
import 'app_scope.dart';
import 'orientation_guard.dart';

/// Builds detailed, localized step-by-step Soroban walkthrough frames for any
/// [SorobanProblem] (Add/Sub chains, Multiplication, and 3-zone Smart Division).
List<SorobanStep> buildProblemWalkthroughSteps(
  SorobanProblem problem, {
  bool isArabic = false,
}) {
  if (problem.operation == SorobanOperation.multiplication1Digit ||
      problem.operation == SorobanOperation.multiplication2Digit) {
    return SorobanWalkthroughEngine.explainMultiplication(
      problem.left,
      problem.right,
      isArabic: isArabic,
    );
  }
  if (problem.operation == SorobanOperation.division) {
    return SorobanWalkthroughEngine.explainDivision(
      problem.left,
      problem.right,
      decimalPlaces: problem.decimalPlaces,
      isArabic: isArabic,
    );
  }
  return SorobanWalkthroughEngine.explainVerticalChain(
    problem.verticalTerms,
    rodCount: problem.requiredRods.clamp(kMinSorobanRods, kMaxSorobanRods),
    isArabic: isArabic,
  );
}

/// Interactive step-by-step Soroban solution player:
/// - **Starts paused at Step 0** with a prominent **"بدء الشرح" / "Start Walkthrough"**
///   button so students can read before beads begin moving.
/// - Slow, comfortable pace: **3.5s per step** default, with **5.0s Ultra-Slow**
///   toggle, Pause/Resume, Prev/Next, quiet bead click (zero haptics),
///   highlighted active rods, partial `equationBadge`, and optional 3-zone
///   division labels (`[ Answer | Divisor | Dividend / Rem ]`).
class SorobanWalkthroughView extends StatefulWidget {
  const SorobanWalkthroughView({
    super.key,
    this.problem,
    this.customSteps,
    required this.onSkip,
    this.skipLabel,
    this.accentColor,
    this.backgroundColor,
    this.foregroundColor,
  }) : assert(problem != null || customSteps != null);

  final SorobanProblem? problem;
  final List<SorobanStep>? customSteps;
  final VoidCallback onSkip;
  final String? skipLabel;
  final Color? accentColor;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  State<SorobanWalkthroughView> createState() => _SorobanWalkthroughViewState();
}

class _SorobanWalkthroughViewState extends State<SorobanWalkthroughView> {
  List<SorobanStep>? _steps;
  int _index = 0;
  bool _started = false;
  bool _playing = false;
  bool _ultraSlow = false;
  Timer? _timer;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_steps == null) {
      final isArabic = Localizations.localeOf(context).languageCode == 'ar';
      _steps = widget.customSteps ??
          buildProblemWalkthroughSteps(widget.problem!, isArabic: isArabic);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  int get _stepIntervalMs => _ultraSlow ? 5000 : 3500;

  void _playQuietBeadIfChanged(int prevIdx, int nextIdx) {
    final steps = _steps;
    if (steps == null || prevIdx == nextIdx || !mounted) return;
    if (steps[prevIdx].resultBoard != steps[nextIdx].resultBoard) {
      AppScope.of(context).feedback.playWalkthroughBead(
            towardBeam: nextIdx > prevIdx,
          );
    }
  }

  void _scheduleNext() {
    _timer?.cancel();
    final steps = _steps;
    if (steps == null || !_playing || _index >= steps.length - 1) return;
    _timer = Timer(Duration(milliseconds: _stepIntervalMs), () {
      if (!mounted || !_playing) return;
      if (_index < steps.length - 1) {
        final prev = _index;
        setState(() => _index++);
        _playQuietBeadIfChanged(prev, _index);
        _scheduleNext();
      } else {
        setState(() => _playing = false);
      }
    });
  }

  void _startOrTogglePlay() {
    final steps = _steps!;
    if (!_started) {
      setState(() {
        _started = true;
        _playing = true;
        if (_index >= steps.length - 1) {
          _index = 0;
        }
      });
      _scheduleNext();
      return;
    }
    setState(() {
      if (!_playing && _index >= steps.length - 1) {
        _index = 0;
      }
      _playing = !_playing;
    });
    _scheduleNext();
  }

  void _stepBy(int delta) {
    final steps = _steps!;
    _timer?.cancel();
    final prev = _index;
    final next = (_index + delta).clamp(0, steps.length - 1);
    setState(() {
      _started = true;
      _playing = false;
      _index = next;
    });
    _playQuietBeadIfChanged(prev, next);
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final SorobanThemeData theme = controller.activeTheme;
    final cs = Theme.of(context).colorScheme;
    final fg = widget.foregroundColor ?? cs.onSurface;
    final accent = widget.accentColor ?? theme.primary;
    final steps = _steps!;
    final step = steps[_index];
    final highlight = step.effectiveHighlightRods;
    final decimals =
        step.decimalPlaces > 0 ? step.decimalPlaces : (widget.problem?.decimalPlaces ?? 0);

    return Column(
      key: const Key('soroban_walkthrough_view'),
      children: [
        // Detailed localized step narration card + prominent equation badge
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accent.withValues(alpha: 0.38)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  if (step.equationBadge != null &&
                      step.equationBadge!.isNotEmpty)
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          step.equationBadge!,
                          style: TextStyle(
                            color: accent.computeLuminance() > 0.5
                                ? const Color(0xFF12161C)
                                : Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            fontFeatures: const [FontFeature.tabularFigures()],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  const Spacer(),
                  Text(
                    '${_index + 1}/${steps.length}',
                    style: TextStyle(
                      color: accent,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                step.description,
                style: TextStyle(
                  color: fg,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  height: 1.38,
                ),
                maxLines: 4,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Expanded(
          child: Center(
            child: SorobanWidget(
              board: step.resultBoard,
              theme: theme,
              beadShape: controller.settings.beadShape,
              showPlaceValues: step.zones.isEmpty,
              showRodDigits: true,
              decimalPlaces: decimals,
              highlightRods: highlight,
              zoneLabels: step.zones,
              interactive: false,
              maxHeight: (MediaQuery.sizeOf(context).height * 0.62)
                  .clamp(220.0, 520.0),
              beadAnimationDuration:
                  Duration(milliseconds: _ultraSlow ? 1400 : 900),
              beadAnimationCurve: Curves.easeInOutCubic,
            ),
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            if (!_started)
              FilledButton.icon(
                key: const Key('walkthrough_start_button'),
                style: FilledButton.styleFrom(
                  backgroundColor: accent,
                  foregroundColor: accent.computeLuminance() > 0.5
                      ? const Color(0xFF12161C)
                      : Colors.white,
                ),
                onPressed: _startOrTogglePlay,
                icon: const Icon(LucideIcons.play, size: 17),
                label: Text(
                  isArabic ? 'بدء الشرح' : l10n.startWalkthrough,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            IconButton.filledTonal(
              visualDensity: VisualDensity.compact,
              onPressed: _index > 0 ? () => _stepBy(-1) : null,
              icon: const Icon(LucideIcons.chevronLeft, size: 18),
            ),
            if (_started)
              IconButton.filledTonal(
                key: const Key('walkthrough_play_pause'),
                visualDensity: VisualDensity.compact,
                onPressed: _startOrTogglePlay,
                icon: Icon(
                  _playing ? LucideIcons.pause : LucideIcons.play,
                  size: 18,
                ),
              ),
            IconButton.filledTonal(
              visualDensity: VisualDensity.compact,
              onPressed: _index < steps.length - 1 ? () => _stepBy(1) : null,
              icon: const Icon(LucideIcons.chevronRight, size: 18),
            ),
            FilterChip(
              visualDensity: VisualDensity.compact,
              label: Text(isArabic ? 'أبطأ 5 ث' : 'Slow 5s'),
              selected: _ultraSlow,
              onSelected: (v) {
                setState(() => _ultraSlow = v);
                if (_playing) _scheduleNext();
              },
            ),
            OutlinedButton(
              key: const Key('walkthrough_skip_button'),
              onPressed: widget.onSkip,
              child: Text(
                widget.skipLabel ?? l10n.walkthroughSkipNext,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Full-screen landscape-friendly wrapper hosting [SorobanWalkthroughView]
/// launched from Challenge, Relax, or the Custom Problem Solver.
class SorobanWalkthroughScreen extends StatelessWidget {
  const SorobanWalkthroughScreen({
    super.key,
    required this.title,
    this.problem,
    this.customSteps,
  }) : assert(problem != null || customSteps != null);

  final String title;
  final SorobanProblem? problem;
  final List<SorobanStep>? customSteps;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return LandscapeGuard(
      child: Scaffold(
        appBar: AppBar(
          title: Text(title),
        ),
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
            child: SorobanWalkthroughView(
              problem: problem,
              customSteps: customSteps,
              skipLabel: l10n.done,
              onSkip: () => Navigator.of(context).pop(),
            ),
          ),
        ),
      ),
    );
  }
}
