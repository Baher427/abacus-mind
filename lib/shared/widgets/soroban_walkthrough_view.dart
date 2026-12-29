import 'dart:async';

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/engine/soroban_problem_generator.dart';
import '../../core/theme/soroban_theme.dart';
import '../../features/board/soroban_widget.dart';
import '../../l10n/app_localizations.dart';
import 'app_scope.dart';

/// Builds exact rod-by-rod Soroban walkthrough frames for any [SorobanProblem].
List<SorobanStep> buildProblemWalkthroughSteps(SorobanProblem problem) {
  final rods = problem.requiredRods.clamp(kMinSorobanRods, kMaxSorobanRods);
  final hasNonAddSub =
      problem.verticalTerms.any((t) => t.operatorSymbol != null);

  if (hasNonAddSub) {
    final startBoard = SorobanBoard.empty(rodCount: rods);
    final dividendOrLeft = SorobanBoard.fromValue(problem.left, rodCount: rods);
    final finalBoard = SorobanBoard.fromValue(problem.answer, rodCount: rods);
    final op = problem.verticalTerms
        .firstWhere((t) => t.operatorSymbol != null)
        .operatorSymbol!;
    return [
      SorobanStep(
        rodIndex: -1,
        description: 'المعداد مصفّر للبدء: ${problem.displayExpression}',
        technique: ComplementTechnique.initial,
        resultBoard: startBoard,
      ),
      SorobanStep(
        rodIndex: -1,
        description:
            'تمثيل العدد الأول: ${SorobanBoard.formatBigInt(problem.left)}',
        technique: ComplementTechnique.direct,
        resultBoard: dividendOrLeft,
      ),
      SorobanStep(
        rodIndex: rods - 1,
        description:
            'تطبيق العملية ($op ${SorobanBoard.formatBigInt(problem.right)}) → الناتج: ${problem.formattedAnswer}',
        technique: ComplementTechnique.direct,
        resultBoard: finalBoard,
      ),
    ];
  }

  final steps = <SorobanStep>[];
  var running = BigInt.zero;
  steps.add(
    SorobanStep(
      rodIndex: -1,
      description: 'ابدأ بمعداد مصفّر (0)',
      technique: ComplementTechnique.initial,
      resultBoard: SorobanBoard.empty(rodCount: rods),
    ),
  );

  for (var i = 0; i < problem.verticalTerms.length; i++) {
    final term = problem.verticalTerms[i];
    if (i == 0 && !term.isSubtract) {
      running = term.value;
      steps.add(
        SorobanStep(
          rodIndex: rods - 1,
          description: 'ضع الرقم الأول: ${SorobanBoard.formatBigInt(term.value)}',
          technique: ComplementTechnique.direct,
          resultBoard: SorobanBoard.fromValue(running, rodCount: rods),
        ),
      );
      continue;
    }

    final termSteps = term.isSubtract
        ? SorobanCalculator.explainSubtraction(
            running,
            term.value,
            rodCount: rods,
          )
        : SorobanCalculator.explainAddition(
            running,
            term.value,
            rodCount: rods,
          );
    // Skip duplicate initial step for each term.
    if (termSteps.length > 1) {
      steps.addAll(termSteps.skip(1));
    }
    running = term.isSubtract ? running - term.value : running + term.value;
  }

  return steps;
}

/// Interactive step-by-step Soroban solution player with smooth bead gliding,
/// Play/Pause, Prev/Next, Slow mode, and a prominent Skip button.
class SorobanWalkthroughView extends StatefulWidget {
  const SorobanWalkthroughView({
    super.key,
    required this.problem,
    required this.onSkip,
    this.skipLabel,
    this.accentColor,
    this.backgroundColor,
    this.foregroundColor,
  });

  final SorobanProblem problem;
  final VoidCallback onSkip;
  final String? skipLabel;
  final Color? accentColor;
  final Color? backgroundColor;
  final Color? foregroundColor;

  @override
  State<SorobanWalkthroughView> createState() => _SorobanWalkthroughViewState();
}

class _SorobanWalkthroughViewState extends State<SorobanWalkthroughView> {
  late final List<SorobanStep> _steps;
  int _index = 0;
  bool _playing = true;
  bool _slow = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _steps = buildProblemWalkthroughSteps(widget.problem);
    _scheduleNext();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _scheduleNext() {
    _timer?.cancel();
    if (!_playing || _index >= _steps.length - 1) return;
    _timer = Timer(Duration(milliseconds: _slow ? 2200 : 1400), () {
      if (!mounted || !_playing) return;
      if (_index < _steps.length - 1) {
        setState(() => _index++);
        _scheduleNext();
      } else {
        setState(() => _playing = false);
      }
    });
  }

  void _togglePlay() {
    setState(() {
      if (!_playing && _index >= _steps.length - 1) {
        _index = 0;
      }
      _playing = !_playing;
    });
    _scheduleNext();
  }

  void _stepBy(int delta) {
    _timer?.cancel();
    setState(() {
      _playing = false;
      _index = (_index + delta).clamp(0, _steps.length - 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final SorobanThemeData theme = controller.activeTheme;
    final cs = Theme.of(context).colorScheme;
    final fg = widget.foregroundColor ?? cs.onSurface;
    final accent = widget.accentColor ?? theme.primary;
    final step = _steps[_index];
    final highlight =
        step.rodIndex >= 0 ? {step.rodIndex} : const <int>{};

    return Column(
      key: const Key('soroban_walkthrough_view'),
      children: [
        // Step narration pill
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: accent.withValues(alpha: 0.38)),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  step.description,
                  style: TextStyle(
                    color: fg,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${_index + 1}/${_steps.length}',
                style: TextStyle(
                  color: accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        // Animated Soroban board
        Expanded(
          child: Center(
            child: SorobanWidget(
              board: step.resultBoard,
              theme: theme,
              beadShape: controller.settings.beadShape,
              showPlaceValues: true,
              showRodDigits: true,
              decimalPlaces: widget.problem.decimalPlaces,
              highlightRods: highlight,
              interactive: false,
              maxHeight: (MediaQuery.sizeOf(context).height * 0.60)
                  .clamp(220.0, 480.0),
              beadAnimationDuration: Duration(milliseconds: _slow ? 1100 : 650),
              beadAnimationCurve: Curves.easeInOutCubic,
            ),
          ),
        ),
        const SizedBox(height: 6),
        // Controls + prominent Skip button
        Wrap(
          spacing: 6,
          runSpacing: 6,
          alignment: WrapAlignment.center,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            IconButton.filledTonal(
              visualDensity: VisualDensity.compact,
              onPressed: _index > 0 ? () => _stepBy(-1) : null,
              icon: const Icon(LucideIcons.chevronLeft, size: 18),
            ),
            IconButton.filledTonal(
              key: const Key('walkthrough_play_pause'),
              visualDensity: VisualDensity.compact,
              onPressed: _togglePlay,
              icon: Icon(
                _playing ? LucideIcons.pause : LucideIcons.play,
                size: 18,
              ),
            ),
            IconButton.filledTonal(
              visualDensity: VisualDensity.compact,
              onPressed: _index < _steps.length - 1 ? () => _stepBy(1) : null,
              icon: const Icon(LucideIcons.chevronRight, size: 18),
            ),
            FilterChip(
              visualDensity: VisualDensity.compact,
              label: Text(l10n.lessonSlowMode),
              selected: _slow,
              onSelected: (v) {
                setState(() => _slow = v);
                if (_playing) _scheduleNext();
              },
            ),
            FilledButton.icon(
              key: const Key('walkthrough_skip_button'),
              style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor:
                    accent.computeLuminance() > 0.5 ? const Color(0xFF12161C) : Colors.white,
              ),
              onPressed: widget.onSkip,
              icon: const Icon(LucideIcons.arrowRight, size: 16),
              label: Text(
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
