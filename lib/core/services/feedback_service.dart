import 'package:flutter/services.dart';

/// Ultra-low-latency wooden soroban tactile sound and haptic feedback service.
///
/// Uses native Android `SoundPool` (`bead_up`, `bead_down`, multi-bead
/// `bead_sweep` blended directly from real bead clicks, and `flash_tick`)
/// over `MethodChannel`. No speech or number-reading TTS is included.
class FeedbackService {
  FeedbackService({
    this.soundEnabled = true,
    this.hapticsEnabled = true,
  });

  static const _channel = MethodChannel('com.simplesoroban.app/sound');

  bool soundEnabled;
  bool hapticsEnabled;

  void playBeadUp() {
    if (soundEnabled) {
      _invoke('playBeadUp');
    }
    if (hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  void playBeadDown() {
    if (soundEnabled) {
      _invoke('playBeadDown');
    }
    if (hapticsEnabled) {
      HapticFeedback.selectionClick();
    }
  }

  void playBeadClick() => playBeadUp();

  /// Pleasant bamboo/marimba metronome pip for Flash Anzan frames.
  void playFlashTick() {
    if (soundEnabled) {
      _invoke('playFlashTick');
    }
  }

  void playSweep() {
    if (soundEnabled) {
      _invoke('playSweep');
    }
    if (hapticsEnabled) {
      HapticFeedback.lightImpact();
    }
  }

  void playReset() => playSweep();

  void playSuccess() {
    if (soundEnabled) {
      _invoke('playBeadUp');
    }
    if (hapticsEnabled) {
      HapticFeedback.mediumImpact();
    }
  }

  void playError() {
    if (hapticsEnabled) {
      HapticFeedback.heavyImpact();
    }
  }

  void _invoke(String method) {
    _channel.invokeMethod<void>(method).catchError((_) {
      SystemSound.play(SystemSoundType.click);
    });
  }
}
