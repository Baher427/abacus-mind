# Simple Soroban (V14)

Offline Japanese Soroban (Abacus) trainer built with Flutter — zero ads, zero tracking, zero network requirements.

## Features
- **Tactile Soroban Board (7–13 rods)**: Authentic multi-touch bead physics, glide thresholds, beam impact feedback, single-rod lock, and wooden `SoundPool` click effects.
- **Real Multi-Bead Clear Sound**: `assets/audio/bead_sweep.wav` synthesized directly from staggered real `bead_up.wav` and `bead_down.wav` waveforms (`44100 Hz`, `168.8 ms`).
- **No Speech / No TTS**: Pure tactile audio only (all number-reading voice packs and TTS engines removed).
- **110 Interactive Animated Lessons (12 Chapters)**: Sequential unlock path covering direct moves, Small Friends (5), Big Friends (10), combined drills, Multiplication (`Ch 11`), Division (`Ch 12`), and Grand Master 6D/Millions.
- **Challenge, Relax & Flash Anzan**: Rule-strict problem generation with zero leaks, reference-counted landscape orientation lock (`LandscapeGuard`), anti-confusion gaps, and keypad or Soroban input.
- **30 Crafted Themes & Capsule Tabs**: `10` Wood, `10` Glass, and `10` Ceramic themes with a single pinned interactive `LiveThemeStage` across all tabs.
- **450 Family-Safe Stickers (`9 × 50`)**: Merged Heroes & Cartoon (`50` WebPs), Motivation (`50` cozy pastel chibi badges), Math & Brain (`25` school-supply WebPs + `25` SVGs), Animals, Nature, Space, Sweets, Japanese, and Awards — zero circles, zero ads, zero adult/rainbow content.
- **Flexible Portrait & Landscape Pro Studio**: Layered `#111318` editor with 1-tap orientation toggle, dot-grid mat, Undo/Redo stack, Pro HSV Hue Ring + Rotated SV Diamond picker, RGB/HEX sliders, live HEX pill, and 20-slot persistent palette.
- **Languages**: Arabic (`RTL`), English, French, and German.

## Build & Test
```bash
flutter pub get
flutter gen-l10n
dart analyze lib test
flutter test test/engine test/ui
flutter build apk --release --target-platform android-arm64
```

## Latest Release (`v14.0.0`)
- APK: `simple-soroban-v14-arm64-release.apk` (`21.73 MB` / `22,782,074` bytes)
- Package ID: `com.simplesoroban.app`
- SHA-256: `3578A9E7F658CC5A81ABD49D310BF8B8F5F208AB3D21A5F91E03C3A77E449E2F`
