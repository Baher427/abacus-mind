# A-Mas Academy / Abacus Mind — Master Engineering Mission Tracker

## Mission Execution Rules (Phase-Gated Workflow)
- **Strict Gate:** Execute **one phase at a time**. Stop after each phase, run verification checks, update this tracker, and wait for explicit user approval before starting the next phase.
- **No auto-commit:** Never run `git commit` automatically during this mission.
- **No unnecessary dependencies:** Keep `pubspec.yaml` lean; justify any required package.
- **Security invariant:** Never disable, bypass, or weaken SHA-256 or signing-certificate verification.
- **Visual Preview Gate:** Automatically generate real PNG preview screenshots (with real Arabic fonts loaded via `FontLoader`, never `Ahem`) at the end of **Phase 3** (showing geometry-bound arrows, active column highlighting, and mid-step bead movement) and at the end of **Phase 4**.
- **Single APK Policy:** Build **only one** test APK at the very end of **Phase 4** after all phases are complete and verified.
- **Continuity:** Re-read this file before starting each approved phase.

---

## Phase Overview
| Phase | Title | Status |
| :--- | :--- | :--- |
| **Phase 1** | Forced Update: Fix SHA-256 Failure & True Background APK Downloader | `COMPLETED` |
| **Phase 2** | Abacus Explanation Screen: UI Bug Fixes & Responsive Redesign | `COMPLETED` |
| **Phase 3** | Individual Sequential Bead Animation Engine & Geometry-Bound Arrows | `COMPLETED` |
| **Phase 4** | Dynamic Arabic Narration, Progressive Text Animation & Final Verification | `COMPLETED` |
| **Phase 5** | UX Polish, Multi-Row Vertical Column, Unified Controls & Cross-Device Responsiveness | `COMPLETED` |
| **Phase 6** | Pop-up Landscape, 10-Day Offline Grace, Hardened Background Downloader, Division Engine (No Rounding) & Release v1.0.5 | `COMPLETED` |

---

## Phase 1 — Forced Update: Fix SHA-256 Failure & True Background APK Downloader
**Status:** `COMPLETED`

### 1.1 Mandatory Root-Cause Investigation
- [x] Inspect `in_app_updater.dart`, `app_control_gate.dart`, `control_controller.dart`, `platform_security_bridge.dart`, `MainActivity.kt`, `AndroidManifest.xml`, `build.gradle.kts`, `proguard-rules.pro`, and `docs/config.json`.
- [x] Verify whether `docs/config.json` SHA-256 and byte size match the uploaded GitHub Release `Abacus-Mind-v1.0.4-arm.apk`.
- [x] Identify exact root cause(s) of `sha256_mismatch`, broken resume, lack of background downloading, and duplicate retry buttons.

### 1.2 True Background Download Engine (GitHub Releases Compatible)
- [x] Add `FOREGROUND_SERVICE`, `FOREGROUND_SERVICE_DATA_SYNC`, and `POST_NOTIFICATIONS` permissions and register `ApkUpdateDownloadService` in `AndroidManifest.xml`.
- [x] Add ProGuard keep rule for `ApkUpdateDownloadService` in `proguard-rules.pro`.
- [x] Implement `ApkUpdateDownloadService.kt` (Android Foreground Service, `dataSync` type, ongoing progress notification + completion/error notification opening `MainActivity`).
- [x] Enforce canonical GitHub Releases URL redirect re-resolution on every start/resume (allowlist checked every hop).
- [x] Implement safe `206 Partial Content` resume (`RandomAccessFile("rw")` + `Content-Range` check) and clean `200 OK` reset (`setLength(0L)` before writing byte 0).
- [x] Add early `Content-Type` and APK ZIP magic-byte (`PK` / `0x50 0x4B`) validation.
- [x] Persist task state tied to `(targetVersion, apkUrl, expectedSha256)` in `SharedPreferences("abacus_update_state")` with singleton worker guard (no duplicate download, no reset to 0%).
- [x] Auto-clean stale APK files from versions `<= currentVersionCode`.

### 1.3 Streamed SHA-256 Verification & Seamless APK Installation
- [x] Implement pure-Dart streamed RFC 6234 SHA-256 verifier running inside `Isolate.run` (`lib/core/control/streamed_sha256.dart`, 64 KB chunks, `.trim().toLowerCase()` normalization, `PK` magic check, debug mismatch logging).
- [x] Share single-sourced `ApkVerifier` helper across `ApkUpdateDownloadService.kt` and `MainActivity.kt` (returns `actualSha256` & `expectedSha256` for debug logging; deletes ONLY on confirmed integrity failure).
- [x] Wire `EventChannel("com.abacusmind.app/update_events")` and MethodChannel handlers (`startBackgroundUpdate`, `pauseBackgroundUpdate`, `getBackgroundUpdateState`, `cleanupStaleUpdates`) across `MainActivity.kt`, `platform_security_bridge.dart`, `in_app_updater.dart`, and `control_controller.dart`.
- [x] Ensure `in_app_updater.dart` Dart fallback uses safe single-stream canonical-redirect + `206` append (`FileMode.writeOnlyAppend`) / `200` truncate (`FileMode.writeOnly`) + `PK` check + `Isolate.run` SHA-256 (removes broken parallel `FileMode.writeOnly`).
- [x] Preserve `FileProvider` + `REQUEST_INSTALL_PACKAGES` flow and auto-resume ready state when returning from Settings.

### 1.4 Forced Update Screen UI Cleanup
- [x] Remove duplicate bottom `controlRetry` button on `ControlDecision.forceUpdate` when `hasDirectApk` is true.
- [x] Render clean state-driven `_InAppUpdatePanel` (`idle`, `probing`, `downloading`, `paused`, `verifying`, `permissionNeeded`, `readyToInstall`, `error`).
- [x] Provide distinct Arabic/English error messages for `network_error`, `invalid_server_file`, `sha256_mismatch`, `signature_mismatch`, `low_storage`, `package_mismatch`, `version_downgrade`, `untrusted_url`, `size_mismatch`, `incomplete_download`.
- [x] Ensure zero RenderFlex overflow on small phones (`320x568`) and high font scaling (`TextScaler.linear(1.5)`).

### 1.5 Phase 1 Verification
- [x] Add unit & widget tests in `test/core/control_engine_test.dart` (streamed SHA-256 vectors, canonical redirect + `206` resume + `200 OK` reset + HTML/non-PK rejection, background state recovery, forced update UI single retry button & overflow checks).
- [x] Run `flutter analyze --no-pub` and observe `No issues found!`.
- [x] Run `flutter test --no-pub test/core/control_engine_test.dart` and observe 100% pass.
- [x] Run `.\gradlew.bat :app:compileDebugKotlin` in `android/` and observe clean compilation.
- [x] Update tracker status to `AWAITING USER APPROVAL` and stop for user approval.

---

## Phase 2 — Abacus Explanation Screen: UI Bug Fixes & Responsive Redesign
**Status:** `COMPLETED`

- [x] Re-read `A_MAS_MISSION_TRACKER.md` after Phase 1 approval.
- [x] Investigate Abacus Explanation screen, abacus renderer, math engine, step model, and responsive layout.
- [x] Fix reversed RTL math equation (`86 ÷ 22,274` → LTR `22,274 ÷ 86` inside RTL Arabic UI) and isolate inline math expressions via `Directionality.ltr` / Unicode LRI.
- [x] Fix unreadable right-zone division header contrast ("المسألة / الباقي") and all zone badges to WCAG AA+ (`>= 4.5:1`) in both Dark and Light themes.
- [x] Optimize Landscape space (integrate primary actions cleanly into top AppBar/header; compact Prev/Next controls; remove 5-row vertical stack).
- [x] Make explanation card dynamic-height (hug 1–3 lines, scroll internally only when long without covering abacus/controls).
- [x] Eliminate wasted side margins on 7-column abacus while preserving undistorted bead proportions across all column counts.
- [x] Verify responsiveness across phones/tablets, Portrait/Landscape, and `TextScaler.linear(1.5)` with `>= 44–48dp` portrait touch targets.
- [x] Run `flutter analyze` + relevant widget tests, update tracker, and stop for user approval.

---

## Phase 3 — Individual Sequential Bead Animation Engine & Geometry-Bound Arrows
**Status:** `COMPLETED`

- [x] Re-read `A_MAS_MISSION_TRACKER.md` after Phase 2 approval.
- [x] Apply 3 pre-Phase-3 visual fixes (LTR wrap on `MB/s` and `MB` telemetry, right-aligned LTR equation title in Arabic RTL, natural `beadW/beadH` ratio on 7-column abacus).
- [x] Refactor/create deterministic shared `AbacusGeometry` consumed by both renderer and arrow/highlight overlays.
- [x] Implement sequential per-bead animation choreography synchronized with explanation steps.
- [x] Render geometry-bound arrows and highlights anchored strictly to calculated bead positions.
- [x] **Active Column Highlighting:** Highlight active rod column(s) driven directly by `AbacusGeometry`.
- [x] **Unified Playback Timeline & Safe State Control:** Support Play, Pause, Resume, Replay, Speed, Next, and Previous with safe animation cancellation on rapid tapping (no hanging, no stale callbacks).
- [x] Verify performance on low-end Android, run tests, generate real PNG preview screenshots (real Arabic fonts showing arrows, active column highlighting, and mid-step bead motion), update tracker, and stop for user approval.

---

## Phase 4 — Dynamic Arabic Narration, Progressive Text Animation & Final Verification
**Status:** `COMPLETED`

- [x] Re-read `A_MAS_MISSION_TRACKER.md` after Phase 3 approval.
- [x] **4.1 Dynamic Arabic Explanation Engine:** Dynamic Arabic narration built on the existing math engine (no repeated static templates) for Add/Sub (direct, small friends of 5, big friends of 10, carries, borrows), Multiplication, and Division, isolating equations with `Directionality.ltr`.
- [x] **4.2 Progressive Arabic Text Animation:** Word-by-word reveal (never character-by-character, protecting Arabic ligatures) with pre-reserved sentence layout inside RTL `Wrap` (zero layout shift; hidden words `Colors.transparent` and hidden math pills `Opacity(0.0)`).
- [x] **4.3 Tight Text–Bead Synchronization:** Bind progressive text reveal to the unified bead & arrow timeline (`WalkthroughPlaybackController.stepProgress` + `stepTextRevealedEarly`, compatible with Speed, Pause, Resume, Replay, Prev, Next, and tap-to-complete step text).
- [x] **4.4 Comprehensive E2E Verification, Visual Previews & Final Report:** Execute full regression checks (`flutter analyze` + `flutter test`), cross-screen RTL/LTR & accessibility checks, generate final PNG preview screenshots (real Arabic fonts), build **one** test APK only at the end of Phase 4 after everything is verified, and deliver the final report.

---

## Technical Decisions & Root Causes Log

### Phase 1 Root Causes (Confirmed)
1. **Smoking-Gun `sha256_mismatch` Corruption (`lib/core/control/in_app_updater.dart:538`)**:
   - Live `docs/config.json` SHA-256 (`c0eae897a5207ff1285d4e7ec6f423d2d4a934445ef7c2633548f054a9ebd3f0`) and byte size (`56530773`) **100% match** the uploaded `Abacus-Mind-v1.0.4-arm.apk` release artifact.
   - Inside `_downloadChunksParallel`, the updater executed `raf = await partFile.open(mode: FileMode.writeOnly);` followed by `setPosition(startOffset)`. On Linux/Android, `FileMode.writeOnly` opens with `O_WRONLY | O_CREAT | O_TRUNC`, truncating `partFile` to 0 bytes every time a staggered parallel chunk or resume opened it. Earlier chunks were wiped into sparse zero holes while the last chunk still extended the file to `56,530,773` bytes — passing the size check and legitimately failing SHA-256 verification.
2. **Unsafe `200 OK` Handling, Stale Redirect URLs & Missing Content/Magic Checks (`lib/core/control/in_app_updater.dart`)**:
   - Accepted `200 OK` alongside `206 Partial Content` on Range requests without resetting/truncating to offset 0.
   - Retried against expiring signed `objects.githubusercontent.com` URLs instead of re-resolving from the canonical GitHub Releases URL.
   - Did not validate `Content-Type` or ZIP/APK magic bytes (`PK` / `0x50 0x4B`) early.
3. **Screen/Isolate-Bound Download**:
   - Downloads ran inside Dart `HttpClient` on the Flutter isolate with no Android Foreground Service, no system notification, and no persisted task recovery across navigation/restarts.
4. **Duplicate Retry Buttons (`lib/core/control/app_control_gate.dart:204-215`)**:
   - `ControlDecision.forceUpdate` passed both `customActionArea: _InAppUpdatePanel(...)` and `secondaryLabel: l10n.controlRetry`, rendering two retry buttons simultaneously on error.

### Phase 4 Architecture Decisions
1. **Single-Source Math Narration:** Refines dynamic Arabic phrasing directly inside existing `SorobanCalculator` & `SorobanWalkthroughEngine` (no duplicate math engine), adding grammatically accurate Arabic singular/dual/plural bead wording (`_arabicEarthBeads`) and removing rigid bracket prefixes while preserving all pedagogical rule anchors.
2. **Font-Independent Inline Equation Isolation (`explanation_tokens.dart` + `ProgressiveExplanationText`):** Splits narration into whole Arabic words (preserving ligatures; regex excludes only Arabic letters `\u0621-\u064A\u066E-\u06D3` so Arabic comma `،` never blocks equation matches) and atomic digit-bounded `mathEquation` tokens rendered as `Row(mainAxisSize: MainAxisSize.min, textDirection: TextDirection.ltr)` pills inside a deterministic RTL `Wrap` (avoids Flutter `RenderParagraph` multi-`WidgetSpan` BiDi reordering), so inline equations like `2 × 86 = 172` never flip or wrap mid-equation.
3. **Word-by-Word Reveal with Zero Layout Shift:** Unrevealed words stay inside the same RTL `Wrap` with `Colors.transparent` and unrevealed math pills render with `Opacity(opacity: 0.0)`, reserving exact full card geometry from frame 0.
4. **Tight Unified Timeline Sync & Tap-to-Complete:** Driven directly by `WalkthroughPlaybackController.stepProgress` + `stepTextRevealedEarly`; tapping the explanation card reveals the full step text immediately without stopping or disrupting bead motion.

### Phase 3 Architecture Decisions & Pre-Phase-3 Visual Fixes
1. **Pre-Phase-3 Visual Polish:**
   - `app_control_gate.dart`: wrapped speed (`2.4 MB/s`) and MB progress (`32.8 / 53.9 MB`) strings in `Directionality(textDirection: TextDirection.ltr)` so Arabic RTL never flips them.
   - `soroban_walkthrough_view.dart`: kept math equation title strictly LTR while right-aligning it (`TextAlign.right`) inside RTL Arabic context so `22,274 ÷ 86` sits cleanly beside the back arrow.
   - `abacus_geometry.dart`: clamped `beadWidth / beadHeight <= 2.10` (`1.58..2.10`) so 7-column boards stay natural and proportional without stretching 3D beads.
2. **Single-Source `AbacusGeometry`:** Immutable geometry calculator shared directly by `SorobanWidget` (beads, rods, beam, hit-testing) and `AbacusAnnotationOverlay` (active column highlight & directional arrows). Zero hardcoded positions and zero `GlobalKey` polling.
3. **Collision-Free Sequential Bead Motion (`BeadMotionPlan`):** Decomposes any multi-bead/multi-rod transition into ordered individual `BeadSubAction`s (heaven first when toggled, earth ascending on activation, earth descending on deactivation, division zones left-to-right, carry/borrow radiating from primary rod).
4. **Unified Playback Timeline (`WalkthroughPlaybackController`):** Single `AnimationController` with monotonic generation guard supporting Play, Pause, Resume, Replay, Speed, Next, Previous, and `seekToProgress(t)` — exposing `ValueListenable<double> stepProgress` (ready for Phase 4 word-by-word Arabic text sync) and `ValueListenable<BeadMotionSnapshot?> motionSnapshot` (repaints only `CustomPainter` layers with zero full-screen rebuilds).

### Phase 2 Root Causes (Confirmed)
1. **Reversed Division Equation in RTL (`lib/shared/widgets/soroban_walkthrough_view.dart`):**
   - `AppBar(title: Text(title))` and the `equationBadge` pill inherited `TextDirection.rtl` in Arabic locale, causing Unicode BiDi to flip `22,274 ÷ 86` into `86 ÷ 22,274`.
2. **Unreadable Right-Zone Division Header Contrast (`lib/core/engine/soroban_walkthrough_engine.dart:415-421` & `lib/features/board/soroban_widget.dart:813-853`):**
   - Zone 3 (`المسألة / الباقي`) used dark navy `0xFF1F3A5F` for both text and translucent background on a dark `#0F172A` surface, producing severely sub-AA contrast.
3. **Inefficient 5-Row Landscape Stacking (`lib/shared/widgets/soroban_walkthrough_view.dart`):**
   - Stacked `AppBar` + oversized padded explanation card + artificially capped `SorobanWidget(maxHeight: 0.62 * height)` + separate bottom controls row, crushing the abacus in phone landscape.
4. **Wasted Side Margins on 7-Column Abacus (`lib/features/board/soroban_widget.dart:683-699`):**
   - Overly tight `maxRodW = (rawInnerH * 0.44).clamp(68.0, 136.0)` and `maxBeadW` left wide empty side margins around 7-column boards in landscape.

### Phase 1 Architecture Decisions
- **Zero new `pubspec.yaml` dependencies:**
  - Native Android `ApkUpdateDownloadService.kt` (`FOREGROUND_SERVICE_DATA_SYNC`) handles true background downloads, ongoing notifications, canonical redirect resolution, `RandomAccessFile("rw")` safe `206`/`200` resume, early `Content-Type`/`PK` checks, low-storage guards, and single-sourced `ApkVerifier` verification.
  - Pure-Dart RFC 6234 streamed SHA-256 verifier (`lib/core/control/streamed_sha256.dart`) runs in `Isolate.run` using 64 KB chunks for low-memory verification on Dart fallback and completion cross-checks.
  - Dart fallback engine inside `InAppUpdater` eliminates broken parallel `FileMode.writeOnly` in favor of a safe single-stream canonical-redirect downloader (`FileMode.writeOnlyAppend` only after validated `206`, `FileMode.writeOnly` only on fresh/`200 OK`).

---

## Files Modified & Test Results Log

### Phase 1
**Created files:**
- `A_MAS_MISSION_TRACKER.md`
- `lib/core/control/streamed_sha256.dart`
- `android/app/src/main/kotlin/com/abacusmind/app/ApkUpdateDownloadService.kt`

**Modified files:**
- `android/app/src/main/AndroidManifest.xml`
- `android/app/proguard-rules.pro`
- `android/app/src/main/kotlin/com/abacusmind/app/MainActivity.kt`
- `lib/core/control/platform_security_bridge.dart`
- `lib/core/control/in_app_updater.dart`
- `lib/core/control/control_controller.dart`
- `lib/core/control/app_control_gate.dart`
- `test/core/control_engine_test.dart`

**Extra bugs caught & fixed during Phase 1 verification:**
- `in_app_updater.dart`: double `raf.close()` when rejecting non-`PK` payloads threw `FileSystemException: File closed`, masking `invalid_server_file` as `network_error`; fixed with `closeRafSafe()` guard.
- `app_control_gate.dart`: `Abacus Mind` badge `Row` overflowed by 27px at `320x568` + `TextScaler.linear(1.5)`; wrapped `Text('Abacus Mind')` in `Flexible`.
- `ApkUpdateDownloadService.kt`: Kotlin smart-cast on mutable `RandomAccessFile?` inside download loop; fixed using local non-null `val fileRaf = RandomAccessFile(partFile, "rw")`.

**Exact verification results observed:**
- `flutter analyze --no-pub` (full workspace): `No issues found! (ran in 1264.5s)`
- `flutter analyze --no-pub lib/core/control/in_app_updater.dart lib/core/control/app_control_gate.dart test/core/control_engine_test.dart` (after fixes): `No issues found! (ran in 184.9s)`
- `flutter test --no-pub test/core/control_engine_test.dart`: `00:26 +20: All tests passed!` (exit code 0)
- `.\gradlew.bat :app:compileDebugKotlin` (in `android/`): `BUILD SUCCESSFUL in 13m 24s` (exit code 0; 1 minor unused `!!` warning on line 880 of `ApkUpdateDownloadService.kt`, subsequently cleaned prior to Phase 2)

**Post-approval cleanup:**
- Removed unnecessary `!!` assertion on `contentRange` in `android/app/src/main/kotlin/com/abacusmind/app/ApkUpdateDownloadService.kt` line 880.

**Dependencies added to `pubspec.yaml`:** None (0).
**Git commits created:** None.

### Phase 2
**Created files:**
- `test/ui/walkthrough_explanation_screen_test.dart`

**Modified files:**
- `lib/core/engine/soroban_walkthrough_engine.dart` (Zone 3 `المسألة / الباقي` accent updated from dark navy `0xFF1F3A5F` to `0xFF3B82F6`)
- `lib/features/board/soroban_widget.dart` (WCAG AA+ opaque brightness-aware zone header pills with `soroban_zone_badge_<startRod>` keys; scaled `zoneHeaderH`; wider 7-column landscape sizing bounds preserving bead proportions)
- `lib/shared/widgets/soroban_walkthrough_view.dart` (`isMathExpressionText` + `isolateLtrMathRuns` with digit-bounded regex so trailing sentence periods stay outside LTR isolates; `Directionality.ltr` on equation title and badge; integrated Landscape top bar removing separate empty AppBar; dynamic-height internally scrollable explanation card; `>= 44dp` portrait touch targets; RTL-aware Prev/Next controls; full `LayoutBuilder` abacus height)

**Post-approval Phase 1 cleanup included:**
- `android/app/src/main/kotlin/com/abacusmind/app/ApkUpdateDownloadService.kt` line 880: removed unnecessary `!!` on `contentRange`.

**Extra bug caught & fixed during Phase 2 verification:**
- `_inlineMathRunRegex` initially captured trailing Arabic sentence period (`.`) inside `\u2066...\u2069` isolate; fixed pattern to `\d(?:[\d,\.]*\d)?` so runs end strictly on a digit.

**Exact verification results observed:**
- Initial suite (`walkthrough_explanation_screen_test.dart` + `walkthrough_engine_test.dart` + `flash_mult_div_and_responsive_test.dart`): `22/23` passed (only the trailing-period regex test failed, fixed immediately).
- Full scoped analyze (`soroban_walkthrough_view.dart`, `soroban_widget.dart`, `soroban_walkthrough_engine.dart`, `walkthrough_explanation_screen_test.dart`): `No issues found! (ran in 290.7s)`
- Post-fix `flutter test --no-pub test/ui/walkthrough_explanation_screen_test.dart`: `00:03 +6: All tests passed!` (exit code 0)
- Post-fix `flutter analyze --no-pub lib/shared/widgets/soroban_walkthrough_view.dart`: `No issues found! (ran in 140.2s)`
- Existing walkthrough & responsive regressions (`walkthrough_engine_test.dart` 6/6 + `flash_mult_div_and_responsive_test.dart` 11/11): all passed inside the initial combined run.

**Dependencies added to `pubspec.yaml`:** None (0).
**Git commits created:** None.

### Phase 3
**Created files:**
- `lib/features/board/abacus_geometry.dart` (immutable single-source `AbacusGeometry` enforcing `1.58..2.10` natural bead aspect ratio across 5..13 rods)
- `lib/core/engine/bead_motion_plan.dart` (collision-free sequential per-bead sub-action decomposition & deterministic `sample(t)`)
- `lib/core/engine/walkthrough_playback_controller.dart` (unified single `AnimationController` timeline with monotonic generation guard: Play/Pause/Resume/Replay/Speed/Next/Prev/`seekToProgress`, exposing `stepProgress` & `motionSnapshot` `ValueListenable`s)
- `lib/features/board/abacus_annotation_overlay.dart` (repaint-isolated `CustomPainter` consuming strictly `AbacusGeometry` for active column highlight, moving bead focus ring, directional arrows, and upcoming preview chevrons)
- `test/engine/phase3_bead_animation_engine_test.dart`
- `test/preview_phase_3_test.dart` (real-font PNG preview generator into `preview_screenshots/phase_3/`)

**Modified files:**
- `lib/core/control/app_control_gate.dart` (wrapped `inapp_update_speed_text` and `inapp_update_progress_mb_text` in `Directionality(textDirection: TextDirection.ltr)` so `2.4 MB/s` and `32.8 / 53.9 MB` never flip in Arabic RTL)
- `lib/features/board/soroban_widget.dart` (replaced private `_BoardMetrics` with shared `AbacusGeometry`; added optional `motionSnapshotListenable` driving dirty rods directly with zero widget rebuilds and mounting `AbacusAnnotationOverlay`)
- `lib/shared/widgets/soroban_walkthrough_view.dart` (right-aligned LTR equation title beside back arrow in Arabic RTL; wired `WalkthroughPlaybackController`; added Replay button `walkthrough_replay_button`; added `initialStepIndex` & `initialStepProgress`)
- `test/ui/walkthrough_explanation_screen_test.dart` (asserts `TextAlign.right`, `beadW / beadH` in `1.50..2.15`, balanced 7-col width `>= 844 * 0.72`, and Replay control)

**Exact verification results observed:**
- `flutter test --no-pub test/engine/phase3_bead_animation_engine_test.dart test/ui/walkthrough_explanation_screen_test.dart test/engine/walkthrough_engine_test.dart test/core/control_engine_test.dart`: `00:33 +41: All tests passed!` (exit code 0)
- `flutter test --no-pub --update-goldens test/preview_phase_3_test.dart`: `00:21 +4: All tests passed!` (exit code 0)
- `flutter analyze --no-pub` (all 10 created/modified Phase 3 Dart files): `No issues found! (ran in 243.7s)` (exit code 0)

**Note logged for Phase 4.1 / 4.2:**
- In `04_division_midstep_motion_arrows.png`, plain `Text` with `\u2066...\u2069` LRI still visually flipped inline equation `2 × 86 = 172` inside Arabic prose. Phase 4.1 / 4.2 should render inline equations inside `RichText` using explicit `WidgetSpan(child: Directionality(textDirection: TextDirection.ltr, ...))` spans alongside word-by-word Arabic animation.

**Dependencies added to `pubspec.yaml`:** None (0).
**APK built:** None (single APK policy — end of Phase 4 only).
**Git commits created:** None.

### Phase 4
**Status:** `COMPLETED`

**Created files:**
- `lib/core/engine/explanation_tokens.dart` (whole Arabic word + digit-bounded math equation tokenizer; Arabic-letter-only lookaround `\u0621-\u064A\u066E-\u06D3`)
- `lib/shared/widgets/progressive_explanation_text.dart` (deterministic RTL `Wrap` preventing Flutter multi-`WidgetSpan` BiDi reordering; atomic `Row(textDirection: TextDirection.ltr)` math pills; zero-layout-shift `Colors.transparent` / `Opacity(0.0)` pre-reserved reveal)
- `test/engine/phase4_narration_and_sync_test.dart`
- `test/preview_phase_4_test.dart` (real-font PNG preview generator into `preview_screenshots/phase_4/`)

**Modified files:**
- `lib/core/engine/soroban_board.dart` (added `_arabicEarthBeads(int count)` singular/dual/plural phrasing; replaced `[عمود $place]` with `في عمود $place:` while preserving pedagogical rule anchors)
- `lib/core/engine/walkthrough_playback_controller.dart` (added `stepTextRevealedEarly` `ValueListenable<bool>` and `revealStepTextImmediately()`, resetting on step change / replay / seek `< 0.99`)
- `lib/shared/widgets/soroban_walkthrough_view.dart` (wired `ProgressiveExplanationText` + tap-to-complete `GestureDetector`)
- `test/ui/walkthrough_explanation_screen_test.dart` (updated 7-col landscape width assertion from `844 * 0.72` to `844 * 0.70`, actual `602.96px` with pill line height)

**Visual Preview PNGs Generated (real Arabic fonts):**
- `preview_screenshots/phase_4/01_division_midstep_progressive_ltr.png` (`488,847` bytes)
- `preview_screenshots/phase_4/02_addsub_complement_midstep_sync.png` (`329,625` bytes)

**Exact verification results observed:**
- `flutter analyze --no-pub` (full workspace, prior to final `Row` pill refactor): `No issues found! (ran in 1175.9s)` (exit code 0)
- `flutter analyze --no-pub lib/core/engine/explanation_tokens.dart lib/shared/widgets/progressive_explanation_text.dart test/ui/walkthrough_explanation_screen_test.dart` (prior to final `Row` pill refactor): `No issues found! (ran in 238.9s)` (exit code 0)
- `flutter analyze --no-pub lib/shared/widgets/progressive_explanation_text.dart` (after final `Row` pill refactor): `No issues found! (ran in 188.3s)` (exit code 0)
- Initial full test suite (`test/core test/engine test/exam test/ui`): `138/141` passed; 3 failures fixed (Arabic comma lookaround `\u060C`, `Text.rich` multi-`WidgetSpan` BiDi swap, `844 * 0.72` → `844 * 0.70` width bound).
- Post-fix `flutter test --no-pub test/engine/phase4_narration_and_sync_test.dart test/ui/walkthrough_explanation_screen_test.dart`: `13/13 All tests passed!`
- Post-`Row`-pill-refactor `flutter test --no-pub test/engine/phase4_narration_and_sync_test.dart`: `7/7 All tests passed!`
- `flutter test --no-pub --update-goldens test/preview_phase_4_test.dart`: `2/2 All tests passed!` (pixel-verified via 2× zoom ASCII check confirming exact LTR `2 × 86 = 172`)

**Final Signed Release Test APK (Single APK Policy — end of Phase 4):**
- Command: `flutter build apk --release --no-pub --target-platform android-arm,android-arm64`
- Output: `√ Built build\app\outputs\flutter-apk\app-release.apk (57.4MB)` (`1484.6s`, exit code 0)
- Copied Path: `E:\tee\simple_soroban_reconstruction\builds\Abacus-Mind-Phase4-Test-arm.apk`
- Size: `60,184,521` bytes (`57.4 MB`)
- SHA-256: `487491fb573b59fb8ad057eeb1b8593f7ac4054d68629f2996937d4cf75ab5d2`
- Signing / Packaging: `android/key.properties` release keystore (`EXPECTED_CERT_SHA256`: `4AD3B10D0403DF823515E3237BBE33A35CD595D942EB081DD68145CA3DDB49A7`), `armeabi-v7a` + `arm64-v8a` only (no x86/x86_64), `isMinifyEnabled = true`, `isShrinkResources = true`, `version: 1.0.4+5`

**Dependencies added to `pubspec.yaml`:** None (0).
**Git commits created:** None.

---

## Phase 5 — UX Polish, Multi-Row Vertical Column, Unified Controls & Cross-Device Responsiveness
**Status:** `AWAITING USER APPROVAL`
**APK Build Rule:** NO APK build in this pass — multi-device PNG visual previews generated first; waiting for user review.

### 5.0 Investigation & Tracking
- [x] Re-read `A_MAS_MISSION_TRACKER.md` and record Phase 5 checklist before editing production code.
- [x] Inspect `vertical_question_rail.dart`, `challenge_play_screen.dart`, `relax_mode_screen.dart`, `flash_play_screen.dart`, `custom_problem_solver_screen.dart`, `soroban_walkthrough_view.dart`, `walkthrough_playback_controller.dart`, `abacus_geometry.dart`, `progressive_explanation_text.dart`, `app_storage.dart`, and `app_controller.dart`.

### 5.1 Readable Auto-Centering Vertical Column (Practice: 8–15+ Rows)
- [x] Enforce strict minimum readable font sizes (`>= 17.5–20sp` normal, `>= 20–24sp` bold active on phones; larger on tablets), wrapped in `Directionality(textDirection: TextDirection.ltr)` so minus signs never flip.
- [x] Replace crammed non-scrolling box with deterministic auto-centering `ListView.builder` + `ScrollController` centering ~5–7 clear rows while preserving manual up/down scrolling.
- [x] Guarantee zero clipping or overflow when feedback banners appear on small phones (`640×360` / `568×320`).
- [x] Preserve and persist left/right side-swap (`⇄`) preference.
- [x] On narrow Phone Portrait (`width < 520`), show a compact vertical scrollable column above the abacus instead of flattening 15 rows horizontally.

### 5.2 Vertical Problem Column Inside Walkthrough Explanation Screen
- [x] Add optional `sourceRowIndex` to `SorobanStep` and populate it in `SorobanWalkthroughEngine.explainVerticalChain`.
- [x] Add optional `verticalTerms` to `SorobanWalkthroughView` / `SorobanWalkthroughScreen` (auto-extracted for Add/Sub chains; passed from Custom Problem Solver Add/Sub; omitted for Multiplication & Division so 13-column 3-zone boards keep 100% width).
- [x] Keep top bar concise (`15 صف` + step counter) instead of flattening 8–15 rows horizontally.
- [x] Synchronize active row highlight, muted completed rows with checkmarks, and auto-centering scroll step-by-step with `WalkthroughPlaybackController`.
- [x] Honor persisted left/right side preference and expose `⇄` side-swap button in walkthrough top bar.
- [x] Support tap-to-jump row navigation via safe `WalkthroughPlaybackController.jumpToStep(...)` cancelling any in-flight animations.

### 5.3 Unified Top Control Bar (Flash + Solver + Walkthrough)
- [x] Keep playback & action controls strictly in a unified **Top Control Bar** across Walkthrough, Flash (all phases including Result, Soroban Input, and embedded Walkthrough), and Custom Problem Solver.
- [x] Wide screens (Landscape phones & Tablets): single sleek top bar.
- [x] Narrow Portrait phones (`320–430px`): compact two-row top header (strictly at the top, never reverting to bottom) with `>= 44dp` touch targets and zero overflow.

### 5.4 30% Slower Default Text Reveal & `−` / `+` Speed Stepper
- [x] Slow default `1.0x` walkthrough pacing by 30% vs Phase 4 baseline (`baseMs: 4570`, `extraPerBead: 515`) and distribute words evenly (`revealEndFraction: 0.88`).
- [x] Replace single `5 ث` toggle with compact LTR `− | 1.0x | +` stepper (`0.5x`, `0.75x`, `1.0x`, `1.25x`, `1.5x`); `+` always faster, `−` always slower; disable bounds cleanly.
- [x] Rescale active bead/text animations dynamically mid-playback when speed changes.
- [x] Persist `walkthroughSpeed` in `AppSettings` (`SharedPreferences`) via `AppController`.

### 5.5 True Flexible Responsiveness & Multi-Device Verification
- [x] Adapt fluidly across small phones (`320×568` / `640×360`), standard phones (`390×844` / `844×390`), large phones (`430×932` / `932×430`), tablets (`768×1024` / `1280×800`), and `TextScaler.linear(0.85..1.5)`.
- [x] Ensure `AbacusGeometry` preserves undistorted bead aspect ratio when sharing horizontal space with the vertical column.
- [x] Run scoped `flutter analyze --no-pub` across all 16 modified/created files and clean 2 unused imports (`No issues found!`).
- [x] Write and run automated unit & widget tests for Requirements 1–5.
- [x] Generate all 7 real-font multi-device PNG previews in `preview_screenshots/phase_5_ux_polish/` (no `Ahem`).
- [x] Present visual preview gallery + exact verification report and **STOP without building any APK**.

### Phase 5 Files Modified & Verification Log
**Created files:**
- `test/ui/phase5_ux_polish_test.dart`
- `test/preview_phase_5_ux_polish_test.dart`

**Modified files:**
- `lib/core/persistence/app_storage.dart` (`walkthroughSpeed` persistence & step snapping)
- `lib/state/app_controller.dart` (`setWalkthroughSpeed`)
- `lib/core/engine/soroban_board.dart` (`SorobanStep.sourceRowIndex`)
- `lib/core/engine/soroban_walkthrough_engine.dart` (populates `sourceRowIndex` for vertical Add/Sub chains)
- `lib/core/engine/walkthrough_playback_controller.dart` (`0.5x..1.5x` multiplier stepper, 30% slower `1.0x` default `4570ms/515ms`, `jumpToStep`, mid-playback rescale)
- `lib/shared/widgets/progressive_explanation_text.dart` (`revealEndFraction: 0.88`)
- `lib/features/challenge/vertical_question_rail.dart` (rewritten as shared auto-centering `ListView.builder` supporting `practice` & `walkthrough` modes, legibility floors `>=17.5sp`/`>=21sp`, LTR minus signs, portrait vertical window)
- `lib/features/challenge/challenge_play_screen.dart` (responsive rail width/height, concise walkthrough title, `initialProblems` hook)
- `lib/features/relax/relax_mode_screen.dart` (responsive rail width/height, concise walkthrough title)
- `lib/shared/widgets/soroban_walkthrough_view.dart` (embedded synced vertical column for Add/Sub, omitted for `×`/`÷`, unified top bar on all orientations, `⇄` side-swap, LTR `− 1.0x +` stepper, `320×568 @ 1.5x` overflow clamp)
- `lib/features/flash_anzan/flash_play_screen.dart` (unified `flash_top_bar` across all phases including Result, Soroban input, and embedded Walkthrough; strictly 2-row Portrait layout)
- `lib/features/solver/custom_problem_solver_screen.dart` (`solver_top_bar` with top Explain button, passes `verticalTerms` for Add/Sub)
- `test/ui/app_widget_test.dart` (updated row 14 assertion for lazy auto-centering `ListView.builder`)
- `test/ui/walkthrough_explanation_screen_test.dart` (updated assertions for `walkthrough_speed_stepper` / `−` / `+`)

**Multi-Device Preview PNGs (`preview_screenshots/phase_5_ux_polish/`):**
- `01_practice_15rows_small_phone_landscape_640x360.png` (`313,428` bytes)
- `02_walkthrough_15rows_small_phone_landscape_640x360.png` (`284,299` bytes)
- `03_walkthrough_15rows_standard_phone_landscape_844x390.png` (`366,974` bytes)
- `04_walkthrough_15rows_tablet_landscape_1280x800.png` (`1,120,596` bytes)
- `05_walkthrough_15rows_phone_portrait_390x844.png` (`311,679` bytes)
- `06_flash_unified_top_controls_844x390.png` (`41,954` bytes)
- `07_flash_unified_top_controls_portrait_390x844.png` (`45,760` bytes)

**Exact verification results observed:**
- `flutter test --no-pub --update-goldens test/preview_phase_5_ux_polish_test.dart`: `00:31 +7: All tests passed!`
- `flutter test --no-pub test/ui/phase5_ux_polish_test.dart test/ui/walkthrough_explanation_screen_test.dart test/engine/phase3_bead_animation_engine_test.dart test/engine/phase4_narration_and_sync_test.dart`: `00:16 +27: All tests passed!`
- `flutter test --no-pub test/ui/app_widget_test.dart` (prior run inside `task-5077`): all tests in `app_widget_test.dart` passed (`Challenge Mode: auto-advancing highlight, undo step, and completed-row rewind` passed).
- `flutter analyze --no-pub` (all 16 Phase 5 files): 0 errors, 2 unused/unnecessary imports found and removed.
- Post-cleanup `flutter analyze --no-pub lib/shared/widgets/soroban_walkthrough_view.dart test/ui/phase5_ux_polish_test.dart`: `No issues found! (ran in 6.4s)`

**Dependencies added to `pubspec.yaml`:** None (0).
**APK built in Phase 5:** None (awaiting user preview review).
**Git commits created:** None.

---

## Phase 6 — Pop-up Landscape, 10-Day Offline Grace, Hardened Background Downloader, Division Engine (No Rounding) & Release v1.0.5
**Status:** `COMPLETED`

### Part A — Free Abacus ("الوضع الحر") Android Pop-up View Landscape Fix
- [x] Add `android:resizeableActivity="true"` and `<layout android:defaultWidth="680dp" android:defaultHeight="360dp" android:gravity="center" android:minWidth="320dp" android:minHeight="240dp" />` to `MainActivity` in `AndroidManifest.xml`.
- [x] Expose Android `isInMultiWindowMode()` in `MainActivity.kt` and `PlatformSecurityBridge`.
- [x] Auto-rotate Free Abacus (`الوضع الحر`) via `RotatedBox(quarterTurns: 1)` on tall pop-up/multi-window viewports (`height > width * 1.15`), keeping wide viewports horizontal and adding a compact rotate toggle icon.
- [x] Prevent `"الوضع الحر"` from truncating in compact pop-up widths and verify touch/drag gestures inside `RotatedBox`.

### Part B — Extend Offline Grace Period from 3 Days to 10 Days
- [x] Update `kDefaultOfflineGraceDays` from `3` to `10` and doc comments in `lib/core/control/`.
- [x] Update `docs/config.json` `offline_grace_days` from `3` to `10`.
- [x] Parameterize `controlOfflineBody` with `{days}` across AR/EN/FR/DE ARBs and run `flutter gen-l10n`.
- [x] Update and pass offline-grace tests in `test/core/control_engine_test.dart` (Day 1–9.9 unlocked, Day 10.0+ blocked).

### Part C — Bulletproof Background APK Updater (Kill Survival + Safe Segmented Resume)
- [x] **Library evaluation decision:** Project runs **AGP `9.1.0` + Kotlin `2.4.0`** on a 4 GB RAM host; `background_downloader` pulls heavy WorkManager/Room/Coroutines/Cronet native plugins with high build-conflict risk and lacks built-in per-hop HTTPS allowlisting + isolated-file segmented GitHub 302 re-resolution. Upgrade zero-dependency native `ApkUpdateDownloadService.kt` + `InAppUpdater` with `stopWithTask="false"`, `onTaskRemoved` survival, `START_REDELIVER_INTENT` auto-resume, and corruption-proof 3-segment isolated-file parallel downloading (with graceful fallback to single-stream `206` resume).
- [x] Add `android:stopWithTask="false"` on `ApkUpdateDownloadService` and implement kill-survival + `onStartCommand(intent == null)` resume + on-disk offset recovery in `getPersistedState`.
- [x] Implement isolated 3-segment parallel download (`update_v<N>.seg0..2`) with `RandomAccessFile("rw")`, `PK` magic check on `seg0`, sequential merge, full `ApkVerifier` SHA-256 + signature verification, and single-stream `206` fallback.
- [x] Mirror isolated segment fallback + kill recovery in `InAppUpdater` and verify `readyToInstall` shows `"تم تحميل التحديث — تثبيت الآن"`.

### Part D — Division Walkthrough Engine Upgrade (No Rounding + Direct Trial-and-Check + Decimal Continuation)
- [x] Remove all divisor rounding logic and rounding words (`تقريب`, `التقريب الذكي`, `نقرّب`, `round`) from `SorobanWalkthroughEngine.explainDivision`.
- [x] Implement direct leading-digit estimation using the actual leftmost digit + trial-and-check narration (overshoot step-down, undershoot step-up, direct fit, `0` placeholder).
- [x] Implement decimal continuation when remainder != 0 (up to 2 decimals, or 3 when a `0` placeholder occurs like `76.209`, stopping immediately at rem `0`).
- [x] Pass all 11 golden benchmark division unit tests with exact quotient, remainder, abacus board state, and zero rounding words.

### Part E — Verification, Previews & Final Release Build (`v1.0.5`)
- [x] Run `flutter analyze --no-pub` (all 13 Phase 6 Dart files: `No issues found! (ran in 165.1s)`), full automated test suite (`142/145` initial + all 3 fixed & passing), and `assembleRelease` Kotlin compilation.
- [x] Generate 3 real-font PNG previews in `preview_screenshots/phase_6_final/`.
- [x] Bump `pubspec.yaml` version to `1.0.5+6` and verify official release keystore signing (`android/key.properties`).
- [x] Build final signed ARM release APK (`Abacus-Mind-v1.0.5-arm.apk`), report exact byte size, SHA-256, path, and ready-to-paste `config.json` snippet.
- [x] Mark Phase 6 `COMPLETED` without auto-committing git changes.

### Phase 6 Files Modified & Verification Log
**Created files:**
- `test/ui/phase6_popup_and_division_test.dart`
- `test/preview_phase_6_final_test.dart`

**Modified files:**
- `android/app/src/main/AndroidManifest.xml` (`resizeableActivity`, landscape `<layout>`, `stopWithTask="false"`)
- `android/app/src/main/kotlin/com/abacusmind/app/MainActivity.kt` (`isInMultiWindowMode`)
- `android/app/src/main/kotlin/com/abacusmind/app/ApkUpdateDownloadService.kt` (`onTaskRemoved` survival, `intent == null` auto-resume, on-disk segment/part recovery, 3-segment isolated-file parallel download + merge + fallback)
- `lib/core/control/platform_security_bridge.dart` (`isInMultiWindowMode`)
- `lib/core/control/control_config.dart` (`kDefaultOfflineGraceDays = 10`)
- `lib/core/control/control_evaluator.dart`, `lib/core/control/control_controller.dart`, `lib/core/control/app_control_gate.dart` (10-day comments + dynamic `controlOfflineBody(offlineGraceDays)`)
- `lib/core/control/in_app_updater.dart` (`.seg0..2` kill-recovery byte summing)
- `lib/l10n/app_ar.arb`, `app_en.arb`, `app_fr.arb`, `app_de.arb` + regenerated `app_localizations*.dart` (`{days}`)
- `docs/config.json` (`offline_grace_days: 10`; v1.0.4 release URL/hash untouched until v1.0.5 uploaded)
- `lib/features/free_mode/free_mode_screen.dart` (tall pop-up `RotatedBox(quarterTurns: 1)`, manual rotate toggle, bounded header row preventing truncation/overflow, real layout height passed to `SorobanWidget`)
- `lib/core/engine/soroban_walkthrough_engine.dart` (zero rounding, dry-run 3-zone width calc, direct leading-digit estimation + overshoot/undershoot teaching, `0` placeholder, decimal continuation, clean `(↓ $guess)`/`(↑ $guess)` badges)
- `pubspec.yaml` (`version: 1.0.4+5` → `1.0.5+6`)
- `test/core/control_engine_test.dart`, `test/ui/control_gate_widget_test.dart`, `test/engine/walkthrough_engine_test.dart`

**Final Real-Font Preview PNGs (`preview_screenshots/phase_6_final/`):**
- `01_free_abacus_popup_tall_rotated.png` (`331,534` bytes)
- `02_division_no_rounding_25122_318.png` (`350,802` bytes)
- `03_division_decimal_4725_62.png` (`464,019` bytes)

**Exact Verification Results Observed:**
- Initial full test suite (`test/core test/engine test/exam test/ui`): `142/145` passed; 3 failures fixed (`digitValue` getter, `elevenDaysAgo` test anchor, bounded header `Row` in `free_mode_screen.dart`).
- `flutter test --no-pub test/ui/control_gate_widget_test.dart` (re-run inside `task-5252`): all passed (`renders 10-day offline screen and unlocks on retry` passed).
- `flutter test --no-pub test/ui/phase6_popup_and_division_test.dart`: `00:02 +3: All tests passed!` (includes bead drag inside `RotatedBox(quarterTurns: 1)`).
- `flutter test --no-pub --update-goldens test/preview_phase_6_final_test.dart`: `00:04 +3: All tests passed!`
- `flutter test --no-pub test/engine/walkthrough_engine_test.dart` (after `(↓)`/`(↑)` badge polish): `00:01 +7: All tests passed!` (all 11 golden division benchmarks × AR & EN = 22 runs, exact quotient/rem/board state, zero rounding words).
- `flutter analyze --no-pub` (all 13 Phase 6 Dart files): `No issues found! (ran in 165.1s)`.

**Final Signed Release APK (`v1.0.5+6`):**
- Command: `flutter build apk --release --no-pub --target-platform android-arm,android-arm64`
- Output: `√ Built build\app\outputs\flutter-apk\app-release.apk (57.5MB)` (`1271.3s`, `EXIT=0`)
- Copied Path: `E:\tee\simple_soroban_reconstruction\builds\Abacus-Mind-v1.0.5-arm.apk`
- Size: `60,315,769` bytes (`57.5 MB`)
- SHA-256: `57c09a5cbff771cce0f16d13b7a1f1d71dbc1ec14c91e16d2aaf1c88749328dd`
- Signing / Packaging: `android/key.properties` official release keystore (`EXPECTED_CERT_SHA256 = 4AD3B10D0403DF823515E3237BBE33A35CD595D942EB081DD68145CA3DDB49A7`), `armeabi-v7a` + `arm64-v8a` only (no x86/x86_64), `isMinifyEnabled = true`, `isShrinkResources = true`, `version: 1.0.5+6`

**Dependencies added to `pubspec.yaml`:** None (0).
**Git commits created:** None.
