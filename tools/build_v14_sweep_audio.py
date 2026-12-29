"""Generate assets/audio/bead_sweep.wav by layering & staggering the exact real
bead_up.wav and bead_down.wav waveforms (44100 Hz mono 16-bit PCM).

Result sounds like multiple real beads snapping back off/on the rod simultaneously
using the exact same wooden bead timbre as individual moves.
"""
import math
from pathlib import Path
import struct
import wave

AUDIO_DIR = Path(r"E:\tee\simple_soroban_reconstruction\source\assets\audio")
UP_PATH = AUDIO_DIR / "bead_up.wav"
DOWN_PATH = AUDIO_DIR / "bead_down.wav"
OUT_PATH = AUDIO_DIR / "bead_sweep.wav"
SR = 44100


def read_wav_mono16(path: Path) -> list[float]:
    with wave.open(str(path), "rb") as w:
        assert w.getnchannels() == 1, f"{path}: expected mono"
        assert w.getsampwidth() == 2, f"{path}: expected 16-bit"
        assert w.getframerate() == SR, f"{path}: expected {SR} Hz"
        raw = w.readframes(w.getnframes())
    ints = struct.unpack(f"<{len(raw) // 2}h", raw)
    return [float(s) for s in ints]


def resample_linear(samples: list[float], rate: float) -> list[float]:
    n = len(samples)
    out_len = max(1, int(round(n / rate)))
    out = [0.0] * out_len
    for i in range(out_len):
        pos = i * rate
        idx = int(pos)
        if idx >= n - 1:
            out[i] = samples[-1]
        else:
            frac = pos - idx
            out[i] = samples[idx] * (1.0 - frac) + samples[idx + 1] * frac
    return out


def main():
    up = read_wav_mono16(UP_PATH)
    down = read_wav_mono16(DOWN_PATH)

    # 9 staggered real-bead snaps blending down (earth) and up (heaven)
    hits = [
        (0, down, 1.02, 0.58),
        (14, up, 0.98, 0.72),
        (26, down, 1.04, 0.88),
        (40, down, 0.97, 0.95),
        (53, up, 1.01, 0.90),
        (68, down, 0.96, 0.84),
        (86, up, 1.03, 0.76),
        (106, down, 0.99, 0.62),
        (130, up, 0.97, 0.46),
    ]

    prepared = []
    max_len = 0
    for offset_ms, src, rate, gain in hits:
        start = int(round(offset_ms * SR / 1000.0))
        seg = resample_linear(src, rate)
        prepared.append((start, seg, gain))
        max_len = max(max_len, start + len(seg))

    # Add 12 ms clean silence tail margin for smooth fade-out
    tail_pad = int(round(0.012 * SR))
    total_len = max_len + tail_pad
    mix = [0.0] * total_len

    for start, seg, gain in prepared:
        for i, val in enumerate(seg):
            mix[start + i] += val * gain

    # Gentle soft-clip before peak normalization to avoid harsh overlaps
    peak_raw = max(abs(x) for x in mix) or 1.0
    target_peak = 29490.0  # exact peak match with bead_up.wav & bead_down.wav
    scale = target_peak / peak_raw
    fade_len = int(round(0.010 * SR))

    pcm = []
    for i, val in enumerate(mix):
        s = val * scale
        if i >= total_len - fade_len:
            t = (total_len - 1 - i) / max(1, fade_len)
            s *= max(0.0, min(1.0, t))
        clamped = int(round(max(-32767.0, min(32767.0, s))))
        pcm.append(clamped)

    with wave.open(str(OUT_PATH), "wb") as w:
        w.setnchannels(1)
        w.setsampwidth(2)
        w.setframerate(SR)
        w.writeframes(struct.pack(f"<{len(pcm)}h", *pcm))

    peak_out = max(abs(s) for s in pcm)
    rms_out = math.sqrt(sum(s * s for s in pcm) / len(pcm))
    dur_ms = len(pcm) * 1000.0 / SR
    print(
        f"bead_sweep.wav: ch=1 sw=2 sr={SR} frames={len(pcm)} "
        f"dur={dur_ms:.1f}ms peak={peak_out} rms={rms_out:.1f} "
        f"bytes={OUT_PATH.stat().st_size}"
    )


if __name__ == "__main__":
    main()
