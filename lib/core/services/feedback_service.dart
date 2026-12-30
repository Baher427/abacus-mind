import 'package:flutter/services.dart';

/// Ultra-low-latency wooden soroban tactile sound and native Android haptic
/// feedback service.
///
/// Uses native Android `SoundPool` (`bead_up`, `bead_down`, `bead_sweep`, plus
/// 4 selectable Flash Anzan sound profiles and Start/Complete cues) and
/// `VibratorManager`/`Vibrator` (`VibrationEffect` with amplitude control where
/// hardware supports it) over `MethodChannel`. No speech or TTS is included.
class FeedbackService {
  FeedbackService({
    this.soundEnabled = true,
    this.hapticsEnabled = true,
    this.beadVolume = 0.90,
    this.flashVolume = 0.85,
    this.hapticIntensity = 0.70,
  });

  static const _channel = MethodChannel('com.abacusmind.app/sound');

  bool soundEnabled;
  bool hapticsEnabled;
  double beadVolume;
  double flashVolume;
  double hapticIntensity;

  bool hasVibrator = true;
  bool hasAmplitudeControl = true;
  bool capabilitiesLoaded = false;

  Future<void> initCapabilities() async {
    try {
      final result = await _channel.invokeMapMethod<String, dynamic>(
        'getHapticCapabilities',
      );
      if (result != null) {
        hasVibrator = (result['hasVibrator'] as bool?) ?? true;
        hasAmplitudeControl = (result['hasAmplitudeControl'] as bool?) ?? false;
        capabilitiesLoaded = true;
      }
    } catch (_) {
      // Keep safe defaults in tests or non-Android hosts.
      capabilitiesLoaded = false;
    }
  }

  /// Wakes Android's `AudioFlinger` standby mixer silently so the very first
  /// bead snap plays with zero latency.
  void warmUpAudio() {
    _channel.invokeMethod<void>('warmUpAudio').catchError((_) {});
  }

  /// Synchronized beam impact: crisp wooden snap + sharp tactile click fired
  /// in a single atomic native IPC call.
  void playBeadUp() {
    final playSound = soundEnabled && beadVolume > 0.001;
    final playHaptic = hapticsEnabled && hasVibrator;
    if (!playSound && !playHaptic) return;
    _playBeadImpact(
      towardBeam: true,
      playSound: playSound,
      playHaptic: playHaptic,
      baseDurationMs: 12,
      amplitudeFactor: 0.85,
    );
  }

  /// Synchronized bottom/frame impact: deeper wooden click + gentle tactile
  /// tick fired in a single atomic native IPC call.
  void playBeadDown() {
    final playSound = soundEnabled && beadVolume > 0.001;
    final playHaptic = hapticsEnabled && hasVibrator;
    if (!playSound && !playHaptic) return;
    _playBeadImpact(
      towardBeam: false,
      playSound: playSound,
      playHaptic: playHaptic,
      baseDurationMs: 9,
      amplitudeFactor: 0.65,
    );
  }

  void _playBeadImpact({
    required bool towardBeam,
    required bool playSound,
    required bool playHaptic,
    required int baseDurationMs,
    required double amplitudeFactor,
  }) {
    final intensity = hapticIntensity.clamp(0.2, 1.0);
    final duration = hasAmplitudeControl
        ? baseDurationMs
        : (baseDurationMs * (0.65 + intensity * 0.75)).round().clamp(6, 45);
    final amp = (intensity * amplitudeFactor * 255).round().clamp(30, 255);
    _channel.invokeMethod<void>('playBeadImpact', {
      'towardBeam': towardBeam,
      'soundEnabled': playSound,
      'volume': beadVolume.clamp(0.0, 1.0),
      'hapticsEnabled': playHaptic,
      'durationMs': duration,
      'amplitude': amp,
      'hapticIntensity': intensity,
    }).catchError((_) {
      if (playSound) SystemSound.play(SystemSoundType.click);
      if (playHaptic) {
        towardBeam
            ? HapticFeedback.selectionClick()
            : HapticFeedback.lightImpact();
      }
    });
  }

  void playBeadClick() => playBeadUp();

  void previewBeadSound() {
    if (beadVolume <= 0.001) return;
    _invoke('playBeadUp', {'volume': beadVolume.clamp(0.0, 1.0)});
  }

  /// Legacy Flash tick helper.
  void playFlashTick() => playFlashProfile('woodTick');

  /// Plays one of: `woodTick`, `digitalBeep`, `metronomeClick`, `zenMarimba`,
  /// or `silent`. Uses independent [flashVolume].
  void playFlashProfile(String profile) {
    if (!soundEnabled || profile == 'silent' || flashVolume <= 0.001) return;
    _invoke('playFlashProfile', {
      'profile': profile,
      'volume': flashVolume.clamp(0.0, 1.0),
    });
  }

  void previewFlashSound(String profile) {
    if (profile == 'silent' || flashVolume <= 0.001) return;
    _invoke('playFlashProfile', {
      'profile': profile,
      'volume': flashVolume.clamp(0.0, 1.0),
    });
  }

  void playFlashGo() {
    if (!soundEnabled || flashVolume <= 0.001) return;
    _invoke('playFlashGo', {'volume': flashVolume.clamp(0.0, 1.0)});
  }

  void playFlashComplete() {
    if (!soundEnabled || flashVolume <= 0.001) return;
    _invoke('playFlashComplete', {'volume': flashVolume.clamp(0.0, 1.0)});
  }

  void playSweep() {
    if (soundEnabled && beadVolume > 0.001) {
      _invoke('playSweep', {'volume': beadVolume.clamp(0.0, 1.0)});
    }
    _vibrate(baseDurationMs: 22, amplitudeFactor: 0.85);
  }

  void playReset() => playSweep();

  void playSuccess() {
    if (soundEnabled && beadVolume > 0.001) {
      _invoke('playBeadUp', {'volume': beadVolume.clamp(0.0, 1.0)});
    }
    _vibrate(baseDurationMs: 26, amplitudeFactor: 0.95);
  }

  void playError() {
    _vibrate(baseDurationMs: 42, amplitudeFactor: 1.0);
  }

  void previewHaptic() {
    if (!hasVibrator) return;
    final intensity = hapticIntensity.clamp(0.2, 1.0);
    final duration = hasAmplitudeControl ? 22 : (10 + (intensity * 26)).round();
    final amp = (intensity * 255).round().clamp(25, 255);
    _channel.invokeMethod<void>('vibrate', {
      'durationMs': duration,
      'amplitude': amp,
    }).catchError((_) {
      HapticFeedback.mediumImpact();
    });
  }

  void _vibrate({required int baseDurationMs, required double amplitudeFactor}) {
    if (!hapticsEnabled || !hasVibrator) return;
    final intensity = hapticIntensity.clamp(0.2, 1.0);
    final duration = hasAmplitudeControl
        ? baseDurationMs
        : (baseDurationMs * (0.65 + intensity * 0.85)).round().clamp(8, 60);
    final amp = (intensity * amplitudeFactor * 255).round().clamp(25, 255);
    _channel.invokeMethod<void>('vibrate', {
      'durationMs': duration,
      'amplitude': amp,
    }).catchError((_) {
      if (amplitudeFactor >= 0.95) {
        HapticFeedback.mediumImpact();
      } else {
        HapticFeedback.selectionClick();
      }
    });
  }

  void _invoke(String method, [Map<String, dynamic>? args]) {
    _channel.invokeMethod<void>(method, args).catchError((_) {
      SystemSound.play(SystemSoundType.click);
    });
  }
}
