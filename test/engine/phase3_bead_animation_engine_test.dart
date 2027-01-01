import 'package:abacus_mind/core/control/app_control_gate.dart';
import 'package:abacus_mind/core/control/control_config.dart';
import 'package:abacus_mind/core/control/control_controller.dart';
import 'package:abacus_mind/core/control/control_storage.dart';
import 'package:abacus_mind/core/control/platform_security_bridge.dart';
import 'package:abacus_mind/core/engine/bead_motion_plan.dart';
import 'package:abacus_mind/core/engine/soroban_board.dart';
import 'package:abacus_mind/core/engine/soroban_problem_generator.dart';
import 'package:abacus_mind/core/engine/soroban_rod.dart';
import 'package:abacus_mind/core/engine/soroban_walkthrough_engine.dart';
import 'package:abacus_mind/core/engine/walkthrough_playback_controller.dart';
import 'package:abacus_mind/core/persistence/app_storage.dart';
import 'package:abacus_mind/features/board/abacus_geometry.dart';
import 'package:abacus_mind/features/board/abacus_annotation_overlay.dart';
import 'package:abacus_mind/l10n/app_localizations.dart';
import 'package:abacus_mind/shared/widgets/app_scope.dart';
import 'package:abacus_mind/shared/widgets/soroban_walkthrough_view.dart';
import 'package:abacus_mind/state/app_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AbacusGeometry — deterministic coordinates & aspect ratio', () {
    test('keeps natural bead aspect ratio (1.50..2.15) across rod counts & devices', () {
      const viewports = [
        (320.0, 260.0),
        (390.0, 320.0),
        (844.0, 250.0),
        (768.0, 420.0),
        (1280.0, 500.0),
      ];
      for (final rods in [5, 7, 9, 11, 13]) {
        for (final (w, h) in viewports) {
          final g = AbacusGeometry.compute(
            maxWidth: w,
            maxHeight: h,
            rodCount: rods,
            compact: false,
            showPlaceValues: true,
            showRodDigits: true,
            hasZones: rods >= 11,
            textScale: 1.0,
          );
          expect(
            g.beadAspectRatio,
            inInclusiveRange(1.50, 2.15),
            reason: 'Aspect ratio ${g.beadAspectRatio} out of bounds for $rods rods @ ${w}x$h',
          );
          expect(g.rodColumnRect(rods - 1).right, closeTo(g.boardInnerW, 0.01));
          expect(g.beadRectAtY(0, g.heavenRestingTopY()).top, closeTo(0.0, 0.01));
          expect(g.heavenActiveTopY(), greaterThan(g.heavenRestingTopY()));
          expect(g.earthTopY(0, false), greaterThan(g.earthTopY(0, true)));
        }
      }
    });
  });

  group('BeadMotionPlan — sequential collision-free decomposition', () {
    test('0 -> 7 schedules heaven bead (+5) then ascending earth beads (+1, +1)', () {
      final from = SorobanBoard.empty(rodCount: 7);
      final to = SorobanBoard.fromInt(7, rodCount: 7);
      final step = SorobanStep(
        rodIndex: 6,
        description: '+7',
        technique: ComplementTechnique.direct,
        resultBoard: to,
      );
      final plan = BeadMotionPlan.fromTransition(
        fromBoard: from,
        toBoard: to,
        step: step,
      );

      expect(plan.actions.length, 3);
      expect(plan.actions[0].slot, 0); // heaven first
      expect(plan.actions[0].direction, BeadMotionDirection.towardBeam);
      expect(plan.actions[1].slot, 1); // earth 0 (top-most inactive)
      expect(plan.actions[2].slot, 2); // earth 1

      // Verify sequential non-overlapping windows.
      expect(plan.actions[0].endFraction, lessThan(plan.actions[1].startFraction));
      expect(plan.actions[1].endFraction, lessThan(plan.actions[2].startFraction));

      // Verify mid-step sampling moves strictly one bead at a time without teleporting.
      final midFirst = plan.sample(
        (plan.actions[0].startFraction + plan.actions[0].endFraction) * 0.5,
      );
      expect(midFirst.activeActionIndex, 0);
      expect(midFirst.activeRodIndex, 6);
      expect(midFirst.slotProgress(6, 0), greaterThan(0.0));
      expect(midFirst.slotProgress(6, 0), lessThan(1.0));
      expect(midFirst.slotProgress(6, 1), 0.0);
      expect(midFirst.slotProgress(6, 2), 0.0);
    });

    test('4 -> 1 deactivates earth beads descending (bottom-most active first)', () {
      final from = SorobanBoard.fromInt(4, rodCount: 7);
      final to = SorobanBoard.fromInt(1, rodCount: 7);
      final plan = BeadMotionPlan.fromTransition(
        fromBoard: from,
        toBoard: to,
        step: SorobanStep(
          rodIndex: 6,
          description: '-3',
          technique: ComplementTechnique.direct,
          resultBoard: to,
        ),
      );
      expect(plan.actions.map((a) => a.slot).toList(), [4, 3, 2]);
      expect(
        plan.actions.every((a) => a.direction == BeadMotionDirection.awayFromBeam),
        isTrue,
      );
    });

    test('Small Friend +4 moves +5 first then -1, and carry starts on primary rod', () {
      final from = SorobanBoard.fromInt(3, rodCount: 7);
      final to = SorobanBoard.fromInt(7, rodCount: 7);
      final friendPlan = BeadMotionPlan.fromTransition(
        fromBoard: from,
        toBoard: to,
        step: SorobanStep(
          rodIndex: 6,
          description: '+4 = +5 - 1',
          technique: ComplementTechnique.fiveComplement,
          resultBoard: to,
        ),
      );
      expect(friendPlan.actions[0].slot, 0);
      expect(friendPlan.actions[0].direction, BeadMotionDirection.towardBeam);
      expect(friendPlan.actions[1].slot, 3);
      expect(friendPlan.actions[1].direction, BeadMotionDirection.awayFromBeam);

      // Multi-rod carry: 9 -> 10 with primary rod 6 (ones)
      final cPlan = BeadMotionPlan.fromTransition(
        fromBoard: SorobanBoard.fromInt(9, rodCount: 7),
        toBoard: SorobanBoard.fromInt(10, rodCount: 7),
        step: SorobanStep(
          rodIndex: 6,
          description: '+1 = -9 + 10',
          technique: ComplementTechnique.tenComplement,
          resultBoard: SorobanBoard.fromInt(10, rodCount: 7),
        ),
      );
      expect(cPlan.actions.first.rodIndex, 6);
      expect(cPlan.actions.last.rodIndex, 5);
      expect(cPlan.actions.last.isCarryOrBorrow, isTrue);
    });

    test('3-zone Division orders changed rods left-to-right', () {
      final steps = SorobanWalkthroughEngine.explainDivision(
        BigInt.from(22274),
        BigInt.from(86),
        isArabic: true,
      );
      // Find a step where both quotient (left) and remainder (right) change.
      BeadMotionPlan? found;
      for (var i = 1; i < steps.length; i++) {
        final p = BeadMotionPlan.fromTransition(
          fromBoard: steps[i - 1].resultBoard,
          toBoard: steps[i].resultBoard,
          step: steps[i],
        );
        if (p.actions.map((a) => a.rodIndex).toSet().length >= 2) {
          found = p;
          break;
        }
      }
      expect(found, isNotNull);
      final rods = found!.actions.map((a) => a.rodIndex).toList();
      for (var i = 1; i < rods.length; i++) {
        expect(rods[i], greaterThanOrEqualTo(rods[i - 1]));
      }
    });

    test('SorobanRod equality matches slot decomposition accurately', () {
      expect(SorobanRod.fromDigit(7).heavenActive, isTrue);
      expect(SorobanRod.fromDigit(7).earthActiveCount, 2);
    });
  });

  group('WalkthroughPlaybackController & Phase 3 UI invariants', () {
    testWidgets('Play/Pause/Resume/Replay/Speed/Next/Prev & 25x rapid tap stress test', (tester) async {
      final steps = SorobanWalkthroughEngine.explainVerticalChain(
        [
          VerticalTerm(value: BigInt.from(47), isSubtract: false),
          VerticalTerm(value: BigInt.from(98), isSubtract: false),
          VerticalTerm(value: BigInt.from(36), isSubtract: true),
        ],
        rodCount: 7,
        isArabic: true,
      );

      final triggeredMoves = <int>[];
      final ctrl = WalkthroughPlaybackController(
        vsync: tester,
        steps: steps,
        onSubActionStarted: (a) => triggeredMoves.add(a.rodIndex),
      );
      addTearDown(ctrl.dispose);

      expect(ctrl.status, WalkthroughPlaybackStatus.idle);
      ctrl.startOrTogglePlay();
      expect(ctrl.isPlaying, isTrue);
      expect(ctrl.currentIndex, 1);

      await tester.pump(const Duration(milliseconds: 500));
      final pausedAt = ctrl.stepProgress.value;
      ctrl.pause();
      expect(ctrl.status, WalkthroughPlaybackStatus.paused);
      await tester.pump(const Duration(milliseconds: 400));
      expect(ctrl.stepProgress.value, closeTo(pausedAt, 0.001));

      ctrl.toggleSlowSpeed();
      expect(ctrl.isUltraSlow, isTrue);
      ctrl.resume();
      expect(ctrl.isPlaying, isTrue);

      ctrl.seekToProgress(0.45);
      expect(ctrl.motionSnapshot.value?.activeRodIndex, isNotNull);

      ctrl.replayCurrentStep();
      expect(ctrl.isPlaying, isTrue);

      // 25x rapid Next / Prev taps must never hang or throw.
      for (var i = 0; i < 25; i++) {
        if (i.isEven) {
          ctrl.nextStep();
        } else {
          ctrl.previousStep();
        }
        await tester.pump(const Duration(milliseconds: 16));
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });

    testWidgets('Forced Update downloading telemetry stays strictly LTR in Arabic RTL', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final storage = await ControlStorage.create();
      final sha = 'a' * 64;
      final cfg = AppControlConfig(
        appEnabled: true,
        maintenanceMessage: '',
        minVersionCode: 10,
        latestVersionCode: 10,
        updateUrl: kDefaultUpdateUrl,
        apkUrl: 'https://github.com/Baher427/abacus-mind/releases/download/v1.0.5/app.apk',
        apkSha256: sha,
        apkSizeBytes: 56530773,
        forceUpdateMessage: 'تحديث إجباري',
        optionalUpdateMessage: '',
        offlineGraceDays: 3,
        configVersion: 10,
      );
      final now = DateTime.utc(2027, 1, 1, 12, 0);
      await storage.saveConfig(cfg);
      await storage.saveLastVerifiedAt(now);

      final bridge = FakePlatformSecurityBridge(
        versionCode: 5,
        supportsNativeBackgroundUpdater: true,
        backgroundSnapshot: BackgroundUpdateSnapshot(
          phase: 'downloading',
          targetVersion: 10,
          apkUrl: cfg.apkUrl!,
          expectedSha256: sha,
          downloadedBytes: 34400000,
          totalBytes: 56530773,
          bytesPerSecond: 2516582,
        ),
      );
      addTearDown(bridge.dispose);
      final ctrl = AppControlController(
        storage: storage,
        bridge: bridge,
        fetcher: (_) async => cfg,
        clock: () => now,
        enableFcm: false,
      );
      await ctrl.initialize();

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('ar'),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: AppControlGate(
            control: ctrl,
            child: const Scaffold(body: SizedBox.shrink()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final speedFinder = find.byKey(const Key('inapp_update_speed_text'));
      final mbFinder = find.byKey(const Key('inapp_update_progress_mb_text'));
      expect(
        tester.widget<Directionality>(
          find.ancestor(of: speedFinder, matching: find.byType(Directionality)).first,
        ).textDirection,
        TextDirection.ltr,
      );
      expect(
        tester.widget<Directionality>(
          find.ancestor(of: mbFinder, matching: find.byType(Directionality)).first,
        ).textDirection,
        TextDirection.ltr,
      );
    });

    testWidgets('AbacusAnnotationOverlay renders mid-step without overflow across Portrait/Landscape & 1.5x text scale', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final storage = await AppStorage.create();
      final appCtrl = AppController(storage);
      await appCtrl.setLocale('ar');

      final steps = SorobanWalkthroughEngine.explainVerticalChain(
        [
          VerticalTerm(value: BigInt.from(47), isSubtract: false),
          VerticalTerm(value: BigInt.from(98), isSubtract: false),
        ],
        rodCount: 7,
        isArabic: true,
      );

      for (final (size, scale) in [
        (const Size(390, 844), 1.5),
        (const Size(844, 390), 1.0),
        (const Size(1280, 800), 1.5),
      ]) {
        await tester.binding.setSurfaceSize(size);
        await tester.pumpWidget(
          AppScope(
            controller: appCtrl,
            child: MaterialApp(
              locale: const Locale('ar'),
              supportedLocales: const [Locale('en'), Locale('ar')],
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              builder: (ctx, inner) => MediaQuery(
                data: MediaQuery.of(ctx).copyWith(textScaler: TextScaler.linear(scale)),
                child: inner ?? const SizedBox.shrink(),
              ),
              home: SorobanWalkthroughScreen(
                title: 'شرح الجمع والطرح',
                customSteps: steps,
                initialStepIndex: 1,
                initialStepProgress: 0.45,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(AbacusAnnotationOverlay), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
      addTearDown(() => tester.binding.setSurfaceSize(null));
    });
  });
}
