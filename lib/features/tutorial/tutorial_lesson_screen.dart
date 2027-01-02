import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/soroban_board.dart';
import '../../core/engine/soroban_curriculum_v10.dart';
import '../../core/engine/soroban_problem_generator.dart';
import '../../core/engine/soroban_rule_engine.dart';
import '../../core/theme/bead_shape.dart';
import '../../l10n/app_localizations.dart';
import '../../shared/widgets/app_scope.dart';
import '../../shared/widgets/orientation_guard.dart';
import '../../shared/widgets/quick_clear_button.dart';
import '../../shared/widgets/soroban_walkthrough_view.dart';
import '../board/soroban_widget.dart';
import '../challenge/vertical_question_rail.dart';
import '../rewards/gift_box_dialog.dart';

/// **2-Stage Interactive Animated Lesson** (Landscape):
/// - **Stage 1 (`Watch & Learn`)**: Auto-playing step-by-step bead animation
///   with Play/Pause, Replay, Slow `0.5×`, Prev/Next frame, formula badge,
///   and `20 / 25 / 30` practice length selector.
/// - **Stage 2 (`Practice Drill`)**: Rule-strict generated questions with
///   automatic mid-lesson save & resume and **3-tier hints**
///   (1st wrong: shake • 2nd wrong: rule formula • 3rd wrong: highlight rod).
class TutorialLessonScreen extends StatefulWidget {
  const TutorialLessonScreen({
    super.key,
    required this.lesson,
    this.startInPractice = false,
  });

  final SorobanLesson lesson;
  final bool startInPractice;

  @override
  State<TutorialLessonScreen> createState() => _TutorialLessonScreenState();
}

class _TutorialLessonScreenState extends State<TutorialLessonScreen> {
  final _ruleEngine = SorobanRuleEngine();
  final _rng = Random();
  bool _inPractice = false;
  late int _selectedQuestionCount;

  // Stage 1 (Animated walkthrough)
  int _frameIndex = 0;
  bool _playing = true;
  bool _slowMode = false;
  Timer? _demoTimer;

  // Stage 2 (Practice drill)
  late List<SorobanProblem> _drill;
  late SorobanBoard _board;
  int _qIndex = 0;
  int _wrongAttempts = 0;
  int _wrongTick = 0;
  bool _solvedFlash = false;
  bool _showingWalkthrough = false;
  int _activeRowIndex = 0;
  final Map<int, SorobanBoard> _rowCheckpoints = {};
  Timer? _autoCheckTimer;
  bool _initialized = false;

  SorobanLesson get _lesson => widget.lesson;
  LessonDemoFrame get _frame => _lesson.demoFrames[_frameIndex];
  SorobanProblem get _problem => _drill[_qIndex];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _selectedQuestionCount = _lesson.defaultQuestionCount;
      _board = SorobanBoard.fromInt(
        _lesson.demoFrames.first.boardValue,
        rodCount: _lesson.rodCount,
      );
      _inPractice = widget.startInPractice;
      if (_inPractice) {
        _prepareDrill(_selectedQuestionCount);
      } else {
        _scheduleDemoTick();
      }
    }
  }

  @override
  void dispose() {
    _autoCheckTimer?.cancel();
    _demoTimer?.cancel();
    super.dispose();
  }

  void _scheduleDemoTick() {
    _demoTimer?.cancel();
    if (!_playing || _inPractice) return;
    // Calm, unhurried step-by-step pacing so learners follow every bead slide.
    final delayMs = _slowMode ? 4500 : 2800;
    _demoTimer = Timer(Duration(milliseconds: delayMs), () {
      if (!mounted || !_playing || _inPractice) return;
      if (_frameIndex < _lesson.demoFrames.length - 1) {
        final prevVal = _board.value;
        setState(() {
          _frameIndex++;
          _board = SorobanBoard.fromInt(
            _frame.boardValue,
            rodCount: _lesson.rodCount,
          );
        });
        final ctrl = AppScope.of(context);
        if (_board.value > prevVal) {
          ctrl.feedback.playBeadUp();
        } else if (_board.value < prevVal) {
          ctrl.feedback.playBeadDown();
        }
        _scheduleDemoTick();
      } else {
        setState(() => _playing = false);
      }
    });
  }

  void _togglePlay() {
    if (_playing) {
      _demoTimer?.cancel();
      setState(() => _playing = false);
    } else {
      if (_frameIndex >= _lesson.demoFrames.length - 1) {
        _frameIndex = 0;
        _board = SorobanBoard.fromInt(
          _frame.boardValue,
          rodCount: _lesson.rodCount,
        );
      }
      setState(() => _playing = true);
      _scheduleDemoTick();
    }
  }

  void _replayDemo() {
    _demoTimer?.cancel();
    setState(() {
      _frameIndex = 0;
      _board = SorobanBoard.fromInt(
        _frame.boardValue,
        rodCount: _lesson.rodCount,
      );
      _playing = true;
    });
    _scheduleDemoTick();
  }

  void _stepFrame(int delta) {
    _demoTimer?.cancel();
    final next =
        (_frameIndex + delta).clamp(0, _lesson.demoFrames.length - 1);
    setState(() {
      _playing = false;
      _frameIndex = next;
      _board = SorobanBoard.fromInt(
        _frame.boardValue,
        rodCount: _lesson.rodCount,
      );
    });
  }

  void _prepareDrill(int count) {
    final controller = AppScope.of(context);
    if (_lesson.isDirectValueMatch) {
      // Dynamic, non-repeating Chapter 1 drills mixing bead-setting & short
      // 2-row direct arithmetic warmups (never repeating 1,2,3,4 or 5,5,5!).
      _drill = _buildDynamicChapter1Drill(count);
    } else if (_lesson.lessonOperation == SorobanOperation.multiplication1Digit ||
        _lesson.lessonOperation == SorobanOperation.multiplication2Digit) {
      _drill = _buildMultiplicationDrill(count);
    } else if (_lesson.lessonOperation == SorobanOperation.division) {
      _drill = _buildDivisionDrill(count);
    } else {
      // Dynamic row counts per question around the lesson's target rowCount
      // while strictly keeping 0 leaks & 100% target rule hit!
      final baseRows = _lesson.ruleConfig.rowCount;
      final minRows = max(2, baseRows - 1);
      final maxRows = min(15, baseRows + 1);
      _drill = List<SorobanProblem>.generate(count, (i) {
        final dynamicRows = minRows + _rng.nextInt(maxRows - minRows + 1);
        return _ruleEngine.generateRuleProblem(
          _lesson.ruleConfig.copyWith(rowCount: dynamicRows, questionCount: count),
          maxRods: kMaxSorobanRods,
          requireTargetRuleHit: true,
        );
      });
    }
    final saved = controller.lessonSavedProgress(_lesson.id);
    _qIndex = (saved > 0 && saved < count) ? saved : 0;
    _wrongAttempts = 0;
    _solvedFlash = false;
    _showingWalkthrough = false;
    _activeRowIndex = 0;
    final rods = _drill
        .map((p) => p.requiredRods)
        .fold<int>(_lesson.rodCount, (a, b) => a > b ? a : b);
    _board = SorobanBoard.empty(rodCount: rods);
    _rowCheckpoints
      ..clear()
      ..[0] = _board;
  }

  List<SorobanProblem> _buildDynamicChapter1Drill(int count) {
    final idx = _lesson.orderIndex; // 0..7
    int prevAns = -1;
    return List<SorobanProblem>.generate(count, (i) {
      // Mix pure bead-setting with quick 2-row direct warmups after question 2.
      final useWarmup = i >= 2 && idx <= 5 && _rng.nextBool();
      int target;
      List<VerticalTerm> terms;
      if (useWarmup) {
        final maxD = switch (idx) {
          0 => 4,
          1 => 5,
          2 => 6,
          3 => 7,
          4 => 8,
          _ => 9,
        };
        if (idx == 0) {
          final a = 1 + _rng.nextInt(3);
          final b = 1 + _rng.nextInt(max(1, 4 - a));
          target = a + b;
          terms = [VerticalTerm(value: BigInt.from(a)), VerticalTerm(value: BigInt.from(b))];
        } else {
          final ones = _rng.nextInt((maxD - 4).clamp(1, 5)); // 0..maxD-5
          final useSub = ones > 0 && _rng.nextBool();
          if (useSub) {
            final start = 5 + ones;
            target = start - ones;
            terms = [
              VerticalTerm(value: BigInt.from(start)),
              VerticalTerm(value: BigInt.from(ones), isSubtract: true),
            ];
          } else {
            final add = 1 + _rng.nextInt((maxD - 5).clamp(1, 4));
            target = 5 + add;
            terms = [
              VerticalTerm(value: BigInt.from(5)),
              VerticalTerm(value: BigInt.from(add)),
            ];
          }
        }
      } else {
        target = switch (idx) {
          0 => _pickNonRepeat(prevAns, () => 1 + _rng.nextInt(4)),
          1 => _pickNonRepeat(prevAns, () => _rng.nextBool() ? 5 : (1 + _rng.nextInt(4))),
          2 => _pickNonRepeat(prevAns, () => [1, 2, 3, 4, 5, 6][_rng.nextInt(6)]),
          3 => _pickNonRepeat(prevAns, () => 1 + _rng.nextInt(7)),
          4 => _pickNonRepeat(prevAns, () => 1 + _rng.nextInt(8)),
          5 => _pickNonRepeat(prevAns, () => 1 + _rng.nextInt(9)),
          6 => _pickNonRepeat(prevAns, () => 10 + _rng.nextInt(90)),
          _ => _pickNonRepeat(prevAns, () => 100 + _rng.nextInt(900)),
        };
        terms = [VerticalTerm(value: BigInt.from(target))];
      }
      prevAns = target;
      final bv = BigInt.from(target);
      return SorobanProblem(
        id: 'ch1_${_lesson.id}_${i}_$target',
        operation: SorobanOperation.verticalChain,
        left: bv,
        right: BigInt.zero,
        answer: bv,
        hintText: _lesson.formula,
        verticalTerms: terms,
        requiredRods: _lesson.rodCount,
      );
    });
  }

  int _pickNonRepeat(int prev, int Function() gen) {
    var v = gen();
    for (var t = 0; t < 8 && v == prev; t++) {
      v = gen();
    }
    return v;
  }

  List<SorobanProblem> _buildMultiplicationDrill(int count) {
    final i = _lesson.orderIndex - kAllSorobanLessons
        .indexWhere((l) => l.chapterIndex == 10);
    return List<SorobanProblem>.generate(count, (idx) {
      final (int a, int b) = switch (i) {
        0 => (1 + _rng.nextInt(5), 2 + _rng.nextInt(4)), // 1D×1D warmup
        1 => (2 + _rng.nextInt(8), 2 + _rng.nextInt(8)), // 1D×1D fluency
        2 => (11 + _rng.nextInt(39), 2 + _rng.nextInt(4)), // 2D×1D basics
        3 => (12 + _rng.nextInt(87), 2 + _rng.nextInt(8)), // 2D×1D carries
        4 => (101 + _rng.nextInt(298), 2 + _rng.nextInt(4)), // 3D×1D
        5 => (112 + _rng.nextInt(887), 2 + _rng.nextInt(8)), // 3D×1D speed
        6 => (11 + _rng.nextInt(29), 11 + _rng.nextInt(19)), // 2D×2D intro
        _ => (12 + _rng.nextInt(87), 12 + _rng.nextInt(87)), // 2D×2D mastery
      };
      final ba = BigInt.from(a);
      final bb = BigInt.from(b);
      final ans = ba * bb;
      return SorobanProblem(
        id: 'mul_${_lesson.id}_$idx',
        operation: _lesson.lessonOperation,
        left: ba,
        right: bb,
        answer: ans,
        hintText: '$a × $b',
        verticalTerms: [
          VerticalTerm(value: ba),
          VerticalTerm(value: bb, operatorSymbol: '×'),
        ],
        requiredRods: max(_lesson.rodCount, ans.toString().length + 1),
      );
    });
  }

  List<SorobanProblem> _buildDivisionDrill(int count) {
    final i = _lesson.orderIndex - kAllSorobanLessons
        .indexWhere((l) => l.chapterIndex == 11);
    return List<SorobanProblem>.generate(count, (idx) {
      final (int divisor, int quotient) = switch (i) {
        0 => (2 + _rng.nextInt(8), 2 + _rng.nextInt(11)), // 2D÷1D exact
        1 => (2 + _rng.nextInt(8), 11 + _rng.nextInt(88)), // 3D÷1D exact
        2 => (2 + _rng.nextInt(8), 101 + _rng.nextInt(399)), // 4D÷1D exact
        _ => (11 + _rng.nextInt(19), 5 + _rng.nextInt(25)), // 3D÷2D exact
      };
      final dividend = divisor * quotient;
      final ba = BigInt.from(dividend);
      final bb = BigInt.from(divisor);
      final ans = BigInt.from(quotient);
      return SorobanProblem(
        id: 'div_${_lesson.id}_$idx',
        operation: SorobanOperation.division,
        left: ba,
        right: bb,
        answer: ans,
        hintText: '$dividend ÷ $divisor',
        verticalTerms: [
          VerticalTerm(value: ba),
          VerticalTerm(value: bb, operatorSymbol: '÷'),
        ],
        requiredRods: max(_lesson.rodCount, dividend.toString().length + 1),
      );
    });
  }

  void _enterPractice() {
    _demoTimer?.cancel();
    setState(() {
      _inPractice = true;
      _prepareDrill(_selectedQuestionCount);
    });
  }

  void _submitPracticeAnswer() {
    if (_solvedFlash) return;
    _autoCheckTimer?.cancel();
    final controller = AppScope.of(context);
    if (_board.value == _problem.answer) {
      controller.feedback.playSuccess();
      setState(() => _solvedFlash = true);
      final nextIdx = _qIndex + 1;
      Future<void>.delayed(const Duration(milliseconds: 420), () async {
        if (!mounted) return;
        if (nextIdx >= _drill.length) {
          await controller.saveLessonMidProgress(_lesson.id, 0);
          final reward = await controller.completeTutorialStep(_lesson.id);
          if (!mounted) return;
          if (reward != null && reward.hasRewards) {
            await showStickerGiftDialog(context, reward);
            if (!mounted) return;
          }
          _showCompleteDialog();
        } else {
          await controller.saveLessonMidProgress(_lesson.id, nextIdx);
          if (!mounted) return;
          setState(() {
            _qIndex = nextIdx;
            _wrongAttempts = 0;
            _solvedFlash = false;
            _showingWalkthrough = false;
            _activeRowIndex = 0;
            _board = _board.reset();
            _rowCheckpoints
              ..clear()
              ..[0] = _board;
          });
        }
      });
    } else {
      controller.feedback.playError();
      setState(() {
        _wrongAttempts++;
        _wrongTick++;
      });
    }
  }

  void _onPracticeBoardChanged(SorobanBoard next) {
    if (_solvedFlash) return;
    _autoCheckTimer?.cancel();
    final controller = AppScope.of(context);
    final highlightOn = controller.settings.rowHighlightEnabled;
    final confirmBtn = controller.settings.confirmAnswerWithButton;
    final totals = _problem.runningTotals;

    if (totals.isNotEmpty && _activeRowIndex < totals.length) {
      if (next.value == totals[_activeRowIndex]) {
        if (_activeRowIndex < totals.length - 1) {
          setState(() {
            _board = next;
            _activeRowIndex++;
            _rowCheckpoints[_activeRowIndex] = next;
          });
          return;
        }
        setState(() => _board = next);
        if (!confirmBtn) {
          _autoCheckTimer = Timer(const Duration(milliseconds: 420), () {
            if (mounted && !_solvedFlash && _board.value == _problem.answer) {
              _submitPracticeAnswer();
            }
          });
        }
        return;
      }
      if (highlightOn) {
        setState(() => _board = next);
        return;
      }
    }

    setState(() => _board = next);
    if (confirmBtn) return;

    if (next.value == _problem.answer) {
      _autoCheckTimer = Timer(const Duration(milliseconds: 420), () {
        if (mounted && !_solvedFlash && _board.value == _problem.answer) {
          _submitPracticeAnswer();
        }
      });
    }
  }

  void _handlePracticeRowSelected(int idx) {
    if (_solvedFlash) return;
    _autoCheckTimer?.cancel();
    if (idx < _activeRowIndex && _rowCheckpoints.containsKey(idx)) {
      AppScope.of(context).feedback.playBeadDown();
      setState(() {
        _board = _rowCheckpoints[idx]!;
        _activeRowIndex = idx;
      });
      return;
    }
    setState(() => _activeRowIndex = idx);
  }

  Future<void> _skipPracticeQuestion() async {
    _autoCheckTimer?.cancel();
    final controller = AppScope.of(context);
    final nextIdx = _qIndex + 1;
    if (nextIdx >= _drill.length) {
      await controller.saveLessonMidProgress(_lesson.id, 0);
      final reward = await controller.completeTutorialStep(_lesson.id);
      if (!mounted) return;
      if (reward != null && reward.hasRewards) {
        await showStickerGiftDialog(context, reward);
        if (!mounted) return;
      }
      _showCompleteDialog();
    } else {
      await controller.saveLessonMidProgress(_lesson.id, nextIdx);
      if (!mounted) return;
      setState(() {
        _qIndex = nextIdx;
        _wrongAttempts = 0;
        _solvedFlash = false;
        _showingWalkthrough = false;
        _activeRowIndex = 0;
        _board = _board.reset();
        _rowCheckpoints
          ..clear()
          ..[0] = _board;
      });
    }
  }

  Future<void> _showCompleteDialog() async {
    final l10n = AppLocalizations.of(context)!;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            const Icon(LucideIcons.trophy, color: Color(0xFFB8860B)),
            const SizedBox(width: 8),
            Text(l10n.lessonCompleteTitle),
          ],
        ),
        content: Text(l10n.lessonNextUnlocked),
        actions: [
          FilledButton(
            onPressed: () {
              Navigator.of(ctx).pop();
              Navigator.of(context).pop();
            },
            child: Text(l10n.done),
          ),
        ],
      ),
    );
  }

  Set<int> _practiceHighlights() {
    if (_wrongAttempts < 3) return const {};
    // Tier 3 hint: highlight the ones & tens rods where the answer lands.
    return {
      _board.rodCount - 1,
      if (_board.rodCount >= 2 && _problem.answer >= BigInt.from(10))
        _board.rodCount - 2,
    };
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final theme = controller.activeTheme;
    final locale = controller.settings.localeCode;
    final cs = Theme.of(context).colorScheme;

    return LandscapeGuard(
      child: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 2, 6, 4),
            child: Column(
              children: [
                // Ultra-slim 32dp top HUD
                SizedBox(
                  height: 32,
                  child: Row(
                    children: [
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        iconSize: 18,
                        icon: const BackButtonIcon(),
                        onPressed: () => Navigator.of(context).maybePop(),
                      ),
                      Expanded(
                        child: Text(
                          '${_lesson.orderIndex + 1}. ${_lesson.titleFor(locale)}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: theme.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _lesson.formula,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            color: theme.primary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      if (_inPractice) ...[
                        QuickClearButton(
                          visible: _board.value > BigInt.zero,
                          theme: theme,
                          tooltip: l10n.clear,
                          onPressed: () {
                            controller.feedback.playSweep();
                            setState(() => _board = _board.reset());
                          },
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${_qIndex + 1}/${_drill.length}',
                          key: const Key('lesson_practice_progress'),
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                            color: cs.primary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                LinearProgressIndicator(
                  value: _inPractice
                      ? (_qIndex / _drill.length)
                      : ((_frameIndex + 1) / _lesson.demoFrames.length),
                  minHeight: 2.5,
                  borderRadius: BorderRadius.circular(999),
                ),
                const SizedBox(height: 4),
                Expanded(
                  child: _inPractice
                      ? _buildPracticeBody(context, controller, l10n)
                      : _buildDemoBody(context, controller, l10n),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDemoBody(
    BuildContext context,
    dynamic controller,
    AppLocalizations l10n,
  ) {
    final theme = controller.activeTheme;
    final locale = controller.settings.localeCode;
    final qCount = _selectedQuestionCount;
    final caption = locale == 'ar' ? _frame.captionAr : _frame.captionEn;

    return Column(
      children: [
        // Narration bar
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: theme.primary.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  caption,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${_frameIndex + 1}/${_lesson.demoFrames.length}',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  color: theme.primary,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        // Smooth persistent Soroban board — beads glide slowly & continuously!
        Expanded(
          child: Center(
            child: SorobanWidget(
              board: _board,
              theme: theme,
              beadShape: controller.settings.beadShape,
              showPlaceValues: true,
              showRodDigits: true,
              highlightRods: _frame.highlightRods,
              interactive: false,
              maxHeight: 360,
              beadAnimationDuration: Duration(
                milliseconds: _slowMode ? 1200 : 750,
              ),
              beadAnimationCurve: Curves.easeInOutCubic,
            ),
          ),
        ),
        const SizedBox(height: 4),
        // Controls: Play/Pause, Replay, Slow 0.5×, Question Count, Start Practice
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              IconButton.filledTonal(
                visualDensity: VisualDensity.compact,
                icon: const Icon(LucideIcons.chevronLeft, size: 18),
                onPressed: _frameIndex > 0 ? () => _stepFrame(-1) : null,
              ),
              IconButton.filledTonal(
                key: const Key('lesson_play_pause'),
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  _playing ? LucideIcons.pause : LucideIcons.play,
                  size: 18,
                ),
                onPressed: _togglePlay,
              ),
              IconButton.filledTonal(
                visualDensity: VisualDensity.compact,
                icon: const Icon(LucideIcons.chevronRight, size: 18),
                onPressed: _frameIndex < _lesson.demoFrames.length - 1
                    ? () => _stepFrame(1)
                    : null,
              ),
              IconButton.outlined(
                visualDensity: VisualDensity.compact,
                tooltip: l10n.lessonReplay,
                icon: const Icon(LucideIcons.rotateCcw, size: 16),
                onPressed: _replayDemo,
              ),
              const SizedBox(width: 6),
              FilterChip(
                visualDensity: VisualDensity.compact,
                label: Text(l10n.lessonSlowMode),
                selected: _slowMode,
                onSelected: (v) {
                  setState(() => _slowMode = v);
                  if (_playing) _scheduleDemoTick();
                },
              ),
              const SizedBox(width: 8),
              for (final c in const [10, 15, 20, 25, 30])
                Padding(
                  padding: const EdgeInsets.only(right: 4),
                  child: ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    label: Text('$c'),
                    selected: qCount == c,
                    onSelected: (_) {
                      setState(() => _selectedQuestionCount = c);
                      controller.setLessonQuestionCount(c);
                    },
                  ),
                ),
              const SizedBox(width: 8),
              FilledButton.icon(
                key: const Key('lesson_start_practice'),
                onPressed: _enterPractice,
                icon: const Icon(LucideIcons.play, size: 16),
                label: Text(l10n.lessonStartPractice(qCount)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPracticeBody(
    BuildContext context,
    dynamic controller,
    AppLocalizations l10n,
  ) {
    final theme = controller.activeTheme;
    final questionOnRight =
        controller.settings.questionSide == QuestionSide.right;
    final showFormulaHint = _wrongAttempts >= 2;
    final railW = VerticalQuestionRail.idealRailWidth(
      _problem.verticalTerms,
      rowHighlightEnabled: controller.settings.rowHighlightEnabled,
      availableHeight: MediaQuery.sizeOf(context).height - 80,
      hintText: showFormulaHint ? '${l10n.lessonFormulaLabel}: ${_lesson.formula}' : null,
    );

    final sorobanPane = SorobanWidget(
      board: _board,
      theme: theme,
      beadShape: controller.settings.beadShape,
      showPlaceValues: true,
      showRodDigits: true,
      highlightRods: _practiceHighlights(),
      onBeadMovedDirection: (towardBeam) => towardBeam
          ? controller.feedback.playBeadUp()
          : controller.feedback.playBeadDown(),
      onQuickClear: controller.feedback.playSweep,
      onBoardChanged: _onPracticeBoardChanged,
      maxHeight: (MediaQuery.sizeOf(context).height * 0.80)
          .clamp(280.0, 620.0),
    );

    final railPane = VerticalQuestionRail(
      terms: _problem.verticalTerms,
      theme: theme,
      rowHighlightEnabled: controller.settings.rowHighlightEnabled,
      activeRowIndex: _activeRowIndex,
      onActiveRowChanged: _handlePracticeRowSelected,
      onToggleRowHighlight: () =>
          controller.setRowHighlight(!controller.settings.rowHighlightEnabled),
      onSubmitAnswer: _submitPracticeAnswer,
      submitLabel: l10n.checkAnswer,
      wrongFeedbackTick: _wrongTick,
      isSolved: _solvedFlash,
      subtitle: l10n.rowsShort(_problem.verticalTerms.length),
      hintText: showFormulaHint
          ? '${l10n.lessonFormulaLabel}: ${_lesson.formula}'
          : null,
    ).animate(key: ValueKey(_wrongTick)).shakeX(
          duration: _wrongTick > 0 ? 220.ms : 0.ms,
          hz: 4,
          amount: _wrongTick > 0 ? 3 : 0,
        );

    if (_showingWalkthrough) {
      return SorobanWalkthroughView(
        problem: _problem,
        skipLabel: l10n.walkthroughSkipNext,
        onSkip: _skipPracticeQuestion,
      );
    }

    return Column(
      children: [
        if (_wrongAttempts > 0)
          Container(
            margin: const EdgeInsets.only(bottom: 4),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: Theme.of(context)
                  .colorScheme
                  .errorContainer
                  .withValues(alpha: 0.55),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  LucideIcons.circleX,
                  size: 15,
                  color: Theme.of(context).colorScheme.error,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    l10n.correctAnswerIs(_problem.formattedAnswer),
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                TextButton.icon(
                  key: const Key('lesson_watch_walkthrough_button'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: () =>
                      setState(() => _showingWalkthrough = true),
                  icon: const Icon(LucideIcons.playCircle, size: 15),
                  label: Text(
                    l10n.watchWalkthrough,
                    style: const TextStyle(fontSize: 11.5),
                  ),
                ),
                TextButton(
                  key: const Key('lesson_skip_button'),
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                  ),
                  onPressed: _skipPracticeQuestion,
                  child: Text(
                    l10n.walkthroughSkipNext,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        Expanded(
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: questionOnRight
                  ? [
                      Expanded(child: Center(child: sorobanPane)),
                      const SizedBox(width: 8),
                      SizedBox(width: railW, child: railPane),
                    ]
                  : [
                      SizedBox(width: railW, child: railPane),
                      const SizedBox(width: 8),
                      Expanded(child: Center(child: sorobanPane)),
                    ],
            ),
          ),
        ),
      ],
    );
  }
}
