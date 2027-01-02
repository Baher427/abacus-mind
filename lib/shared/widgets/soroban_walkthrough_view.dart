import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../core/engine/bead_motion_plan.dart';
import '../../core/engine/soroban_board.dart';
import '../../core/engine/soroban_problem_generator.dart';
import '../../core/engine/soroban_walkthrough_engine.dart';
import '../../core/engine/walkthrough_playback_controller.dart';
import '../../core/theme/soroban_theme.dart';
import '../../features/board/soroban_widget.dart';
import '../../features/challenge/vertical_question_rail.dart';
import '../../l10n/app_localizations.dart';
import 'app_scope.dart';
import 'orientation_guard.dart';
import 'progressive_explanation_text.dart';

final RegExp _arabicLettersRegex = RegExp(r'[\u0600-\u06FF]');
final RegExp _mathOperatorRegex = RegExp(r'[÷×+−\-=]');
final RegExp _inlineMathRunRegex = RegExp(
  r'(?:(?:\d(?:[\d,\.]*\d)?\s*)[÷×+−\-=]\s*)+\d(?:[\d,\.]*\d)?|[−+\-]\d(?:[\d,\.]*\d)?',
);

/// Returns `true` when [text] is a pure math expression (digits + operators,
/// no Arabic prose), so it should render strictly left-to-right even in RTL UI.
bool isMathExpressionText(String text) {
  final trimmed = text.trim();
  if (trimmed.isEmpty) return false;
  if (_arabicLettersRegex.hasMatch(trimmed)) return false;
  return RegExp(r'\d').hasMatch(trimmed) && _mathOperatorRegex.hasMatch(trimmed);
}

/// Wraps inline numeric-operator runs (e.g. `22,274 ÷ 86`, `2 × 86 = 172`)
/// inside Unicode LTR Isolate characters (`U+2066 ... U+2069`) so Arabic prose
/// stays RTL while equations never flip visually.
String isolateLtrMathRuns(String text) {
  if (!_arabicLettersRegex.hasMatch(text) ||
      !_mathOperatorRegex.hasMatch(text)) {
    return text;
  }
  return text.replaceAllMapped(_inlineMathRunRegex, (m) {
    final token = m.group(0)!;
    return '\u2066$token\u2069';
  });
}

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

/// Interactive, responsive step-by-step Soroban solution player driven by the
/// unified [WalkthroughPlaybackController] timeline:
/// - **Vertical problem column** synced row-by-row for multi-row Add/Sub
///   problems (tap any row to jump; persisted left/right side swap `⇄`).
/// - **Full-width 13-rod boards** preserved for Multiplication & Division.
/// - **Unified Top Control Bar:** single sleek bar on wide Landscape/Tablets,
///   compact two-row top header on narrow Portrait (`>= 44dp` targets).
/// - **Intuitive `− | 1.0x | +` speed stepper** (`0.5x..1.5x`, persisted,
///   `+` = faster, `−` = slower, `1.0x` = 30% slower comfortable default).
/// - **Individual sequential bead animation**, geometry-bound arrows, and
///   progressive word-by-word Arabic narration with atomic LTR math pills.
class SorobanWalkthroughView extends StatefulWidget {
  const SorobanWalkthroughView({
    super.key,
    this.problem,
    this.customSteps,
    this.verticalTerms,
    required this.onSkip,
    this.skipLabel,
    this.headerTitle,
    this.onBack,
    this.accentColor,
    this.backgroundColor,
    this.foregroundColor,
    this.initialStepIndex = 0,
    this.initialStepProgress,
  }) : assert(problem != null || customSteps != null);

  final SorobanProblem? problem;
  final List<SorobanStep>? customSteps;

  /// Optional explicit vertical Add/Sub terms (used by Custom Problem Solver
  /// when passing pre-built [customSteps]). Ignored for binary `×` / `÷`.
  final List<VerticalTerm>? verticalTerms;
  final VoidCallback onSkip;
  final String? skipLabel;
  final String? headerTitle;
  final VoidCallback? onBack;
  final Color? accentColor;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final int initialStepIndex;
  final double? initialStepProgress;

  @override
  State<SorobanWalkthroughView> createState() => _SorobanWalkthroughViewState();
}

class _SorobanWalkthroughViewState extends State<SorobanWalkthroughView>
    with SingleTickerProviderStateMixin {
  WalkthroughPlaybackController? _playback;

  List<VerticalTerm> _resolveVerticalTerms() {
    final explicit = widget.verticalTerms;
    if (explicit != null && explicit.isNotEmpty) {
      if (explicit.any((t) => t.operatorSymbol != null)) return const [];
      return explicit;
    }
    final p = widget.problem;
    if (p == null) return const [];
    if (p.operation == SorobanOperation.multiplication1Digit ||
        p.operation == SorobanOperation.multiplication2Digit ||
        p.operation == SorobanOperation.division) {
      return const [];
    }
    if (p.verticalTerms.length < 2 ||
        p.verticalTerms.any((t) => t.operatorSymbol != null)) {
      return const [];
    }
    return p.verticalTerms;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_playback == null) {
      final scope = AppScope.of(context);
      final isArabic = Localizations.localeOf(context).languageCode == 'ar';
      final steps = widget.customSteps ??
          buildProblemWalkthroughSteps(widget.problem!, isArabic: isArabic);
      _playback = WalkthroughPlaybackController(
        vsync: this,
        steps: steps,
        initialSpeedMultiplier: scope.settings.walkthroughSpeed,
        initialStepIndex: widget.initialStepIndex,
        initialStepProgress: widget.initialStepProgress,
        onSubActionStarted: _onSubActionBeadSound,
      )..addListener(_onPlaybackChanged);
    }
  }

  void _onSubActionBeadSound(BeadSubAction action) {
    if (!mounted) return;
    AppScope.of(context).feedback.playWalkthroughBead(
          towardBeam: action.direction == BeadMotionDirection.towardBeam,
        );
  }

  void _onPlaybackChanged() {
    if (mounted) setState(() {});
  }

  void _stepSlower() {
    final playback = _playback!;
    playback.stepSlower();
    AppScope.of(context).setWalkthroughSpeed(playback.speedMultiplier);
  }

  void _stepFaster() {
    final playback = _playback!;
    playback.stepFaster();
    AppScope.of(context).setWalkthroughSpeed(playback.speedMultiplier);
  }

  void _jumpToRow(int rowIndex) {
    final playback = _playback!;
    final targetIdx =
        playback.steps.indexWhere((s) => s.sourceRowIndex == rowIndex);
    if (targetIdx >= 0) {
      playback.jumpToStep(targetIdx);
    }
  }

  @override
  void dispose() {
    _playback?.removeListener(_onPlaybackChanged);
    _playback?.dispose();
    super.dispose();
  }

  String _effectiveHeaderTitle({
    required AppLocalizations l10n,
    required List<VerticalTerm> verticalTerms,
    required bool isArabic,
  }) {
    final raw = (widget.headerTitle ?? '').trim();
    if (verticalTerms.length >= 3) {
      // Never flatten long multi-row Add/Sub chains horizontally into the top bar.
      final looksFlattened = raw.isEmpty ||
          (raw.length > 18 && _mathOperatorRegex.hasMatch(raw));
      if (looksFlattened) {
        return l10n.rowsShort(verticalTerms.length);
      }
    }
    if (raw.isNotEmpty) return raw;
    if (verticalTerms.length >= 2) return l10n.rowsShort(verticalTerms.length);
    return widget.problem?.displayExpression ??
        (isArabic ? 'شرح الحل' : 'Walkthrough');
  }

  Widget _buildStepCounter({
    required Color accent,
    required bool isDark,
    required int index,
    required int total,
    bool compact = false,
  }) {
    final bg = isDark
        ? Color.alphaBlend(accent.withValues(alpha: 0.22), const Color(0xFF101828))
        : accent.withValues(alpha: 0.14);
    final fg = isDark
        ? Color.lerp(accent, Colors.white, 0.45)!
        : Color.lerp(accent, Colors.black, 0.35)!;
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        key: const Key('walkthrough_step_counter'),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 7 : 9,
          vertical: compact ? 2.5 : 3.5,
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: fg.withValues(alpha: 0.35), width: 0.8),
        ),
        child: Text(
          '${index + 1}/$total',
          style: TextStyle(
            color: fg,
            fontSize: compact ? 11.2 : 12.0,
            fontWeight: FontWeight.w800,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ),
    );
  }

  Widget _buildSpeedStepper({
    required WalkthroughPlaybackController playback,
    required Color accent,
    required bool isDark,
    required bool isArabic,
    required bool compact,
  }) {
    final cs = Theme.of(context).colorScheme;
    final btnSize = compact ? 30.0 : 40.0;
    final iconSize = compact ? 13.5 : 16.0;
    final bg = isDark
        ? cs.surfaceContainerHighest.withValues(alpha: 0.55)
        : cs.surfaceContainerHighest.withValues(alpha: 0.72);
    final borderColor = cs.outlineVariant.withValues(alpha: 0.6);
    final labelColor = isDark
        ? Color.lerp(accent, Colors.white, 0.42)!
        : Color.lerp(accent, Colors.black, 0.30)!;

    return Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        key: const Key('walkthrough_speed_stepper'),
        height: compact ? 32.0 : 42.0,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: borderColor, width: 0.9),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              key: const Key('walkthrough_speed_minus'),
              tooltip: isArabic ? 'أبطأ' : 'Slower',
              padding: EdgeInsets.zero,
              constraints: BoxConstraints(
                minWidth: btnSize,
                minHeight: btnSize,
              ),
              style: IconButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
              onPressed: playback.canSlowDown ? _stepSlower : null,
              icon: Icon(LucideIcons.minus, size: iconSize),
            ),
            Padding(
              padding: EdgeInsets.symmetric(horizontal: compact ? 3 : 6),
              child: Text(
                playback.speedLabel,
                key: const Key('walkthrough_speed_value'),
                style: TextStyle(
                  color: labelColor,
                  fontSize: compact ? 11.5 : 12.8,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ),
            IconButton(
              key: const Key('walkthrough_speed_plus'),
              tooltip: isArabic ? 'أسرع' : 'Faster',
              padding: EdgeInsets.zero,
              constraints: BoxConstraints(
                minWidth: btnSize,
                minHeight: btnSize,
              ),
              style: IconButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                visualDensity: VisualDensity.compact,
              ),
              onPressed: playback.canSpeedUp ? _stepFaster : null,
              icon: Icon(LucideIcons.plus, size: iconSize),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPrimaryActionButton({
    required WalkthroughPlaybackController playback,
    required Color accent,
    required bool isArabic,
    required AppLocalizations l10n,
    required bool compact,
  }) {
    final onAccent = accent.computeLuminance() > 0.5
        ? const Color(0xFF12161C)
        : Colors.white;
    final minSize = compact ? const Size(38, 32) : const Size(48, 44);
    final padding = compact
        ? const EdgeInsets.symmetric(horizontal: 9, vertical: 5)
        : const EdgeInsets.symmetric(horizontal: 14, vertical: 9);

    if (!playback.started) {
      return FilledButton.icon(
        key: const Key('walkthrough_start_button'),
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: onAccent,
          minimumSize: minSize,
          padding: padding,
          tapTargetSize: compact
              ? MaterialTapTargetSize.shrinkWrap
              : MaterialTapTargetSize.padded,
          visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
        ),
        onPressed: playback.startOrTogglePlay,
        icon: Icon(LucideIcons.play, size: compact ? 14 : 16),
        label: Text(
          isArabic ? 'بدء الشرح' : l10n.startWalkthrough,
          style: TextStyle(
            fontSize: compact ? 11.8 : 13.0,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
    }

    return IconButton.filledTonal(
      key: const Key('walkthrough_play_pause'),
      tooltip: playback.isPlaying
          ? (isArabic ? 'إيقاف مؤقت' : 'Pause')
          : (isArabic ? 'تشغيل' : 'Play'),
      style: IconButton.styleFrom(
        minimumSize: compact ? const Size(34, 32) : const Size(44, 44),
        padding: EdgeInsets.zero,
        tapTargetSize: compact
            ? MaterialTapTargetSize.shrinkWrap
            : MaterialTapTargetSize.padded,
        visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
      ),
      onPressed: playback.startOrTogglePlay,
      icon: Icon(
        playback.isPlaying ? LucideIcons.pause : LucideIcons.play,
        size: compact ? 16 : 19,
      ),
    );
  }

  List<Widget> _buildPlaybackControls({
    required WalkthroughPlaybackController playback,
    required Color accent,
    required bool isDark,
    required bool isArabic,
    required AppLocalizations l10n,
    required bool compact,
  }) {
    final btnMin = compact ? const Size(32, 32) : const Size(44, 44);
    final prevIcon =
        isArabic ? LucideIcons.chevronRight : LucideIcons.chevronLeft;
    final nextIcon =
        isArabic ? LucideIcons.chevronLeft : LucideIcons.chevronRight;
    final totalSteps = playback.steps.length;
    final index = playback.currentIndex;

    return [
      _buildPrimaryActionButton(
        playback: playback,
        accent: accent,
        isArabic: isArabic,
        l10n: l10n,
        compact: compact,
      ),
      IconButton.filledTonal(
        key: const Key('walkthrough_prev_button'),
        tooltip: isArabic ? 'السابق' : 'Previous',
        style: IconButton.styleFrom(
          minimumSize: btnMin,
          padding: EdgeInsets.zero,
          tapTargetSize: compact
              ? MaterialTapTargetSize.shrinkWrap
              : MaterialTapTargetSize.padded,
          visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
        ),
        onPressed: index > 0 ? playback.previousStep : null,
        icon: Icon(prevIcon, size: compact ? 16 : 19),
      ),
      IconButton.filledTonal(
        key: const Key('walkthrough_next_button'),
        tooltip: isArabic ? 'التالي' : 'Next',
        style: IconButton.styleFrom(
          minimumSize: btnMin,
          padding: EdgeInsets.zero,
          tapTargetSize: compact
              ? MaterialTapTargetSize.shrinkWrap
              : MaterialTapTargetSize.padded,
          visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
        ),
        onPressed: index < totalSteps - 1 ? playback.nextStep : null,
        icon: Icon(nextIcon, size: compact ? 16 : 19),
      ),
      IconButton.filledTonal(
        key: const Key('walkthrough_replay_button'),
        tooltip: isArabic ? 'إعادة الخطوة' : 'Replay step',
        style: IconButton.styleFrom(
          minimumSize: btnMin,
          padding: EdgeInsets.zero,
          tapTargetSize: compact
              ? MaterialTapTargetSize.shrinkWrap
              : MaterialTapTargetSize.padded,
          visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
        ),
        onPressed: playback.replayCurrentStep,
        icon: Icon(LucideIcons.rotateCcw, size: compact ? 14.5 : 17.5),
      ),
      _buildSpeedStepper(
        playback: playback,
        accent: accent,
        isDark: isDark,
        isArabic: isArabic,
        compact: compact,
      ),
    ];
  }

  Widget _buildSkipButton({
    required AppLocalizations l10n,
    required bool compact,
  }) {
    return OutlinedButton(
      key: const Key('walkthrough_skip_button'),
      style: OutlinedButton.styleFrom(
        minimumSize: compact ? const Size(44, 32) : const Size(52, 44),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 9 : 12,
          vertical: compact ? 4 : 8,
        ),
        tapTargetSize: compact
            ? MaterialTapTargetSize.shrinkWrap
            : MaterialTapTargetSize.padded,
        visualDensity: compact ? VisualDensity.compact : VisualDensity.standard,
      ),
      onPressed: widget.onSkip,
      child: Text(
        widget.skipLabel ?? l10n.walkthroughSkipNext,
        style: TextStyle(
          fontSize: compact ? 11.8 : 12.8,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildTitleWidget(String title, Color fg, double fontSize) {
    final outerDir = Directionality.of(context);
    final isMath = isMathExpressionText(title);
    // Keep math strictly LTR while aligning it beside the back arrow in RTL.
    final aligned = isMath
        ? (outerDir == TextDirection.rtl ? TextAlign.right : TextAlign.left)
        : TextAlign.start;

    return Directionality(
      textDirection: isMath ? TextDirection.ltr : outerDir,
      child: Text(
        isMath ? title : isolateLtrMathRuns(title),
        key: const Key('walkthrough_equation_title'),
        textAlign: aligned,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: fg,
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }

  Widget _buildTopBar({
    required WalkthroughPlaybackController playback,
    required String title,
    required Color fg,
    required Color accent,
    required bool isDark,
    required bool isArabic,
    required AppLocalizations l10n,
    required bool singleRow,
    required bool isLandscape,
    required bool hasVerticalColumn,
  }) {
    final controller = AppScope.of(context);
    final cs = Theme.of(context).colorScheme;
    final backIcon = isArabic ? LucideIcons.arrowRight : LucideIcons.arrowLeft;
    final navBtnSize = isLandscape ? const Size(34, 34) : const Size(44, 44);
    final compactControls = singleRow || isLandscape;

    final flipBtn = hasVerticalColumn
        ? IconButton(
            key: const Key('walkthrough_flip_question_side'),
            tooltip: l10n.flipSide,
            style: IconButton.styleFrom(
              minimumSize: compactControls
                  ? const Size(32, 32)
                  : const Size(44, 44),
              padding: EdgeInsets.zero,
              tapTargetSize: compactControls
                  ? MaterialTapTargetSize.shrinkWrap
                  : MaterialTapTargetSize.padded,
              visualDensity: compactControls
                  ? VisualDensity.compact
                  : VisualDensity.standard,
            ),
            onPressed: controller.toggleQuestionSide,
            icon: Icon(
              LucideIcons.arrowLeftRight,
              size: compactControls ? 16 : 19,
              color: fg,
            ),
          )
        : null;

    final controls = _buildPlaybackControls(
      playback: playback,
      accent: accent,
      isDark: isDark,
      isArabic: isArabic,
      l10n: l10n,
      compact: compactControls,
    );

    return Container(
      key: const Key('walkthrough_top_bar'),
      padding: EdgeInsets.symmetric(
        horizontal: isLandscape ? 5 : 6,
        vertical: isLandscape ? 3 : 5,
      ),
      decoration: BoxDecoration(
        color: isDark
            ? cs.surfaceContainerLow.withValues(alpha: 0.78)
            : cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.45),
          width: 0.85,
        ),
      ),
      child: singleRow
          ? Row(
              children: [
                if (widget.onBack != null)
                  IconButton(
                    key: const Key('walkthrough_back_button'),
                    tooltip: isArabic ? 'رجوع' : 'Back',
                    style: IconButton.styleFrom(
                      minimumSize: navBtnSize,
                      padding: EdgeInsets.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: widget.onBack,
                    icon: Icon(backIcon, size: 19, color: fg),
                  ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    child: _buildTitleWidget(title, fg, 14.0),
                  ),
                ),
                _buildStepCounter(
                  accent: accent,
                  isDark: isDark,
                  index: playback.currentIndex,
                  total: playback.steps.length,
                  compact: true,
                ),
                if (flipBtn != null) ...[
                  const SizedBox(width: 3),
                  flipBtn,
                ],
                const SizedBox(width: 4),
                for (final w in controls) ...[
                  w,
                  const SizedBox(width: 3),
                ],
                _buildSkipButton(l10n: l10n, compact: true),
              ],
            )
          : Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (widget.onBack != null)
                      IconButton(
                        key: const Key('walkthrough_back_button'),
                        tooltip: isArabic ? 'رجوع' : 'Back',
                        style: IconButton.styleFrom(
                          minimumSize: navBtnSize,
                          padding: EdgeInsets.zero,
                          tapTargetSize: isLandscape
                              ? MaterialTapTargetSize.shrinkWrap
                              : MaterialTapTargetSize.padded,
                          visualDensity: isLandscape
                              ? VisualDensity.compact
                              : VisualDensity.standard,
                        ),
                        onPressed: widget.onBack,
                        icon: Icon(backIcon, size: 20, color: fg),
                      ),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: _buildTitleWidget(title, fg, 15.0),
                      ),
                    ),
                    _buildStepCounter(
                      accent: accent,
                      isDark: isDark,
                      index: playback.currentIndex,
                      total: playback.steps.length,
                      compact: true,
                    ),
                    if (flipBtn != null) ...[
                      const SizedBox(width: 2),
                      flipBtn,
                    ],
                    const SizedBox(width: 4),
                    _buildSkipButton(l10n: l10n, compact: isLandscape),
                  ],
                ),
                const SizedBox(height: 4),
                Wrap(
                  key: const Key('walkthrough_top_controls_row2'),
                  spacing: compactControls ? 4 : 6,
                  runSpacing: 4,
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: controls,
                ),
              ],
            ),
    );
  }

  Widget _buildExplanationCard({
    required WalkthroughPlaybackController playback,
    required SorobanStep step,
    required Color accent,
    required Color fg,
    required bool isDark,
    required bool isLandscape,
    required double maxCardHeight,
  }) {
    final badgeText = step.equationBadge?.trim() ?? '';
    final hasBadge = badgeText.isNotEmpty;
    final onAccent = accent.computeLuminance() > 0.5
        ? const Color(0xFF12161C)
        : Colors.white;
    final cardBg = isDark
        ? Color.alphaBlend(accent.withValues(alpha: 0.14), const Color(0xFF111827))
        : Color.alphaBlend(accent.withValues(alpha: 0.09), Colors.white);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: playback.revealStepTextImmediately,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxCardHeight),
        child: Container(
          key: const Key('walkthrough_explanation_card'),
          width: double.infinity,
          padding: EdgeInsets.symmetric(
            horizontal: isLandscape ? 11 : 13,
            vertical: isLandscape ? 5 : 8,
          ),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: accent.withValues(alpha: isDark ? 0.42 : 0.34),
              width: 0.9,
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (hasBadge) ...[
                  Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 2.0,
                      ),
                      decoration: BoxDecoration(
                        color: accent,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Directionality(
                        textDirection: TextDirection.ltr,
                        child: Text(
                          badgeText,
                          key: const Key('walkthrough_equation_badge'),
                          style: TextStyle(
                            color: onAccent,
                            fontSize: isLandscape ? 11.2 : 12.0,
                            fontWeight: FontWeight.w900,
                            fontFeatures: const [
                              FontFeature.tabularFigures(),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                  SizedBox(height: isLandscape ? 3 : 5),
                ],
                ProgressiveExplanationText(
                  text: step.description,
                  progressListenable: playback.stepProgress,
                  revealedAllListenable: playback.stepTextRevealedEarly,
                  style: TextStyle(
                    color: fg,
                    fontSize: isLandscape ? 12.5 : 13.8,
                    fontWeight: FontWeight.w700,
                    height: 1.38,
                  ),
                  accentColor: accent,
                  isDark: isDark,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = AppScope.of(context);
    final l10n = AppLocalizations.of(context)!;
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    final SorobanThemeData theme = controller.activeTheme;
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = widget.foregroundColor ?? cs.onSurface;
    final accent = widget.accentColor ?? theme.primary;
    final playback = _playback!;
    final step = playback.currentStep;
    final highlight = step.effectiveHighlightRods;
    final decimals = step.decimalPlaces > 0
        ? step.decimalPlaces
        : (widget.problem?.decimalPlaces ?? 0);
    final verticalTerms = _resolveVerticalTerms();
    final hasVerticalColumn = verticalTerms.isNotEmpty;
    final title = _effectiveHeaderTitle(
      l10n: l10n,
      verticalTerms: verticalTerms,
      isArabic: isArabic,
    );
    final questionOnRight =
        controller.settings.questionSide == QuestionSide.right;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    final isSummaryStep = playback.currentIndex == playback.steps.length - 1 &&
        playback.steps.length > 1 &&
        step.sourceRowIndex == null;
    final activeRowIndex = step.sourceRowIndex ?? -1;

    return LayoutBuilder(
      key: const Key('soroban_walkthrough_view'),
      builder: (context, constraints) {
        final availW = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final availH = constraints.maxHeight.isFinite
            ? constraints.maxHeight
            : MediaQuery.sizeOf(context).height;
        final isLandscape = availW > availH;
        final isTablet = MediaQuery.sizeOf(context).shortestSide >= 600 ||
            availW >= 900;
        final singleRowTopBar =
            isLandscape && availW >= 590 && textScale <= 1.30;
        final maxCardHeight = isLandscape
            ? (availH * 0.22).clamp(48.0, 96.0)
            : (availH * (availH < 600 ? 0.18 : 0.22)).clamp(52.0, 148.0);
        final isNarrowPortrait = hasVerticalColumn && availW < 520;

        Widget buildWorkspace() {
          if (!hasVerticalColumn) {
            return LayoutBuilder(
              builder: (context, abacusBox) => Center(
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
                  maxHeight: abacusBox.maxHeight.clamp(96.0, 640.0),
                  motionSnapshotListenable: playback.motionSnapshot,
                ),
              ),
            );
          }

          return LayoutBuilder(
            builder: (context, wsBox) {
              final railW = VerticalQuestionRail.idealRailWidth(
                verticalTerms,
                rowHighlightEnabled: true,
                availableWidth: wsBox.maxWidth,
                isTablet: isTablet,
                compactWalkthrough: true,
                isWalkthrough: true,
              );
              final portraitMaxRail =
                  math.max(72.0, wsBox.maxHeight - 108.0).clamp(72.0, 184.0);
              final portraitRailH = (wsBox.maxHeight * 0.34)
                  .clamp(72.0, portraitMaxRail)
                  .toDouble();
              final abacusMaxH = isNarrowPortrait
                  ? math.max(64.0, wsBox.maxHeight - portraitRailH - 8.0)
                  : wsBox.maxHeight.clamp(96.0, 640.0);

              final railPane = VerticalQuestionRail(
                terms: verticalTerms,
                theme: theme,
                mode: VerticalRailMode.walkthrough,
                rowHighlightEnabled: true,
                activeRowIndex: activeRowIndex,
                allCompleted: isSummaryStep,
                onActiveRowChanged: _jumpToRow,
                onToggleRowHighlight: () {},
                subtitle: l10n.rowsShort(verticalTerms.length),
                compactHorizontal: isNarrowPortrait,
                portraitHeight: portraitRailH,
              );

              final abacusPane = Center(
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
                  maxHeight: abacusMaxH,
                  motionSnapshotListenable: playback.motionSnapshot,
                ),
              );

              if (isNarrowPortrait) {
                return Column(
                  children: [
                    railPane,
                    const SizedBox(height: 8),
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.center,
                        child: abacusPane,
                      ),
                    ),
                  ],
                );
              }

              return Directionality(
                textDirection: TextDirection.ltr,
                child: Row(
                  children: questionOnRight
                      ? [
                          Expanded(child: abacusPane),
                          const SizedBox(width: 8),
                          SizedBox(width: railW, child: railPane),
                        ]
                      : [
                          SizedBox(width: railW, child: railPane),
                          const SizedBox(width: 8),
                          Expanded(child: abacusPane),
                        ],
                ),
              );
            },
          );
        }

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _buildTopBar(
              playback: playback,
              title: title,
              fg: fg,
              accent: accent,
              isDark: isDark,
              isArabic: isArabic,
              l10n: l10n,
              singleRow: singleRowTopBar,
              isLandscape: isLandscape,
              hasVerticalColumn: hasVerticalColumn,
            ),
            SizedBox(height: isLandscape ? 5 : 6),
            _buildExplanationCard(
              playback: playback,
              step: step,
              accent: accent,
              fg: fg,
              isDark: isDark,
              isLandscape: isLandscape,
              maxCardHeight: maxCardHeight,
            ),
            SizedBox(height: isLandscape ? 5 : 6),
            Expanded(child: buildWorkspace()),
          ],
        );
      },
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
    this.verticalTerms,
    this.initialStepIndex = 0,
    this.initialStepProgress,
  }) : assert(problem != null || customSteps != null);

  final String title;
  final SorobanProblem? problem;
  final List<SorobanStep>? customSteps;
  final List<VerticalTerm>? verticalTerms;
  final int initialStepIndex;
  final double? initialStepProgress;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return LandscapeGuard(
      child: Scaffold(
        resizeToAvoidBottomInset: false,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 6, 10, 8),
            child: SorobanWalkthroughView(
              headerTitle: title,
              onBack: () => Navigator.of(context).pop(),
              problem: problem,
              customSteps: customSteps,
              verticalTerms: verticalTerms,
              initialStepIndex: initialStepIndex,
              initialStepProgress: initialStepProgress,
              skipLabel: l10n.done,
              onSkip: () => Navigator.of(context).pop(),
            ),
          ),
        ),
      ),
    );
  }
}
