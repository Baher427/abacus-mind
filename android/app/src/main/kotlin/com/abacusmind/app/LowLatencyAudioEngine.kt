package com.abacusmind.app

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioTrack
import android.os.Build
import android.os.Process
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.ConcurrentHashMap

/**
 * Ultra-low-latency native AudioTrack mixer tailored for Soroban tactile hits.
 *
 * Key properties eliminating SoundPool / AudioFlinger lag:
 * - Resamples every WAV clip ONCE at startup to the device's exact hardware
 *   native sample rate (`PROPERTY_OUTPUT_SAMPLE_RATE`, usually 48000 Hz) so
 *   Android routes playback through FastMixer at 1.0x with ZERO resampler lag.
 * - Keeps the stream warm silently ONLY while a Soroban screen is open
 *   (and auto-sleeps after 20s idle or `onPause()`) without requesting
 *   AudioFocus so background music keeps playing uninterrupted.
 * - Zero per-buffer heap allocations on the `THREAD_PRIORITY_URGENT_AUDIO` thread.
 */
class LowLatencyAudioEngine(private val context: Context) {
    private class Voice {
        @Volatile var active: Boolean = false
        @Volatile var clip: FloatArray? = null
        @Volatile var pos: Int = 0
        @Volatile var gain: Float = 1f
    }

    private val maxVoices = 8
    private val idleTimeoutMs = 20_000L

    private val sampleRate: Int
    private val framesPerBuffer: Int
    private val clips = ConcurrentHashMap<String, FloatArray>()
    private val voices = Array(maxVoices) { Voice() }

    private val lock = Any()
    private var track: AudioTrack? = null
    private var renderThread: Thread? = null
    @Volatile private var running = false
    @Volatile private var released = false
    @Volatile private var sessionActive = false
    @Volatile private var lastPlayAtMs = 0L

    val isReady: Boolean
        get() = !released && clips.containsKey("bead_up")

    init {
        val am = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
        val propRate = am?.getProperty(AudioManager.PROPERTY_OUTPUT_SAMPLE_RATE)?.toIntOrNull()
        val propFrames = am?.getProperty(AudioManager.PROPERTY_OUTPUT_FRAMES_PER_BUFFER)?.toIntOrNull()
        sampleRate = (propRate ?: 48000).coerceIn(22050, 96000)
        framesPerBuffer = (propFrames ?: 240).coerceIn(64, 1024)

        Thread {
            preloadAll()
        }.apply {
            name = "AbacusAudioPreload"
            isDaemon = true
            start()
        }
    }

    private fun preloadAll() {
        val map = mapOf(
            "bead_up" to "flutter_assets/assets/audio/bead_up.wav",
            "bead_down" to "flutter_assets/assets/audio/bead_down.wav",
            "sweep" to "flutter_assets/assets/audio/bead_sweep.wav",
            "flash_tick" to "flutter_assets/assets/audio/flash_tick.wav",
            "woodTick" to "flutter_assets/assets/audio/flash_wood.wav",
            "digitalBeep" to "flutter_assets/assets/audio/flash_beep.wav",
            "metronomeClick" to "flutter_assets/assets/audio/flash_click.wav",
            "zenMarimba" to "flutter_assets/assets/audio/flash_marimba.wav",
            "flash_go" to "flutter_assets/assets/audio/flash_go.wav",
            "flash_complete" to "flutter_assets/assets/audio/flash_complete.wav",
        )
        for ((key, path) in map) {
            if (released) return
            val pcm = decodeWavToNativeRate(path)
            if (pcm != null && pcm.isNotEmpty()) {
                clips[key] = pcm
            }
        }
    }

    private fun decodeWavToNativeRate(assetPath: String): FloatArray? {
        return try {
            val bytes = context.assets.open(assetPath).use { it.readBytes() }
            if (bytes.size < 44) return null
            val bb = ByteBuffer.wrap(bytes).order(ByteOrder.LITTLE_ENDIAN)
            if (bb.getInt(0) != 0x46464952 || bb.getInt(8) != 0x45564157) { // RIFF / WAVE
                return null
            }
            var pos = 12
            var srcRate = 44100
            var channels = 1
            var bitsPerSample = 16
            var dataOffset = -1
            var dataSize = 0
            while (pos + 8 <= bytes.size) {
                val chunkId = bb.getInt(pos)
                val chunkSize = bb.getInt(pos + 4)
                if (chunkSize < 0 || pos + 8 + chunkSize > bytes.size) break
                when (chunkId) {
                    0x20746d66 -> { // "fmt "
                        if (chunkSize >= 16) {
                            channels = bb.getShort(pos + 10).toInt() and 0xFFFF
                            srcRate = bb.getInt(pos + 12)
                            bitsPerSample = bb.getShort(pos + 22).toInt() and 0xFFFF
                        }
                    }
                    0x61746164 -> { // "data"
                        dataOffset = pos + 8
                        dataSize = chunkSize
                        break
                    }
                }
                pos += 8 + chunkSize + (chunkSize and 1)
            }
            if (dataOffset < 0 || bitsPerSample != 16 || channels < 1 || srcRate <= 0) {
                return null
            }
            val frameBytes = channels * 2
            val srcFrames = dataSize / frameBytes
            if (srcFrames <= 0) return null
            val mono = FloatArray(srcFrames)
            for (i in 0 until srcFrames) {
                val base = dataOffset + i * frameBytes
                var sum = 0f
                for (c in 0 until channels) {
                    sum += bb.getShort(base + c * 2).toFloat() / 32768f
                }
                mono[i] = sum / channels
            }
            if (srcRate == sampleRate) return mono
            val ratio = srcRate.toDouble() / sampleRate.toDouble()
            val outLen = ((srcFrames / ratio).toInt()).coerceAtLeast(1)
            val out = FloatArray(outLen)
            for (i in 0 until outLen) {
                val srcPos = i * ratio
                val idx = srcPos.toInt()
                val frac = (srcPos - idx).toFloat()
                val a = mono[idx.coerceAtMost(srcFrames - 1)]
                val b = mono[(idx + 1).coerceAtMost(srcFrames - 1)]
                out[i] = a + (b - a) * frac
            }
            out
        } catch (_: Exception) {
            null
        }
    }

    fun setSessionActive(active: Boolean) {
        if (released) return
        sessionActive = active
        if (active) {
            lastPlayAtMs = System.currentTimeMillis()
            ensureRunning()
        }
    }

    fun play(key: String, volume: Float): Boolean {
        if (released || volume <= 0f) return false
        val clip = clips[key] ?: return false
        val clampedVol = volume.coerceIn(0f, 1f)
        lastPlayAtMs = System.currentTimeMillis()

        // Find an idle slot, or steal the furthest-along active voice.
        var slot = voices[0]
        var maxPos = -1
        for (v in voices) {
            if (!v.active) {
                slot = v
                break
            }
            if (v.pos > maxPos) {
                maxPos = v.pos
                slot = v
            }
        }
        slot.clip = clip
        slot.pos = 0
        slot.gain = clampedVol
        slot.active = true

        ensureRunning()
        return true
    }

    private fun ensureRunning() {
        if (running || released) return
        synchronized(lock) {
            if (running || released) return
            val minBufBytes = AudioTrack.getMinBufferSize(
                sampleRate,
                AudioFormat.CHANNEL_OUT_STEREO,
                AudioFormat.ENCODING_PCM_16BIT
            )
            if (minBufBytes <= 0) return
            // Keep hardware buffer tight for < 20ms responsiveness.
            val targetBytes = maxOf(minBufBytes, framesPerBuffer * 4 * 4)
            val attrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_GAME)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            val format = AudioFormat.Builder()
                .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                .setSampleRate(sampleRate)
                .setChannelMask(AudioFormat.CHANNEL_OUT_STEREO)
                .build()
            val created = try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    AudioTrack.Builder()
                        .setAudioAttributes(attrs)
                        .setAudioFormat(format)
                        .setBufferSizeInBytes(targetBytes)
                        .setTransferMode(AudioTrack.MODE_STREAM)
                        .setPerformanceMode(AudioTrack.PERFORMANCE_MODE_LOW_LATENCY)
                        .build()
                } else {
                    @Suppress("DEPRECATION")
                    AudioTrack(
                        attrs,
                        format,
                        targetBytes,
                        AudioTrack.MODE_STREAM,
                        AudioManager.AUDIO_SESSION_ID_GENERATE
                    )
                }
            } catch (_: Exception) {
                return
            }
            if (created.state != AudioTrack.STATE_INITIALIZED) {
                created.release()
                return
            }
            track = created
            running = true
            try {
                created.play()
            } catch (_: Exception) {
                running = false
                created.release()
                track = null
                return
            }
            renderThread = Thread({
                renderLoop(created)
            }, "AbacusLowLatencyAudio").apply {
                isDaemon = true
                start()
            }
        }
    }

    private fun renderLoop(audioTrack: AudioTrack) {
        try {
            Process.setThreadPriority(Process.THREAD_PRIORITY_URGENT_AUDIO)
        } catch (_: Exception) {
        }
        val chunkFrames = framesPerBuffer
        val mixBuf = FloatArray(chunkFrames)
        val outBuf = ShortArray(chunkFrames * 2) // Stereo interleaved

        while (running && !released) {
            var anyActive = false
            mixBuf.fill(0f)

            for (v in voices) {
                if (!v.active) continue
                val clip = v.clip
                if (clip == null) {
                    v.active = false
                    continue
                }
                val startPos = v.pos
                val remaining = clip.size - startPos
                if (remaining <= 0) {
                    v.active = false
                    continue
                }
                val count = if (remaining < chunkFrames) remaining else chunkFrames
                val g = v.gain
                for (i in 0 until count) {
                    mixBuf[i] += clip[startPos + i] * g
                }
                val nextPos = startPos + count
                if (nextPos >= clip.size) {
                    v.active = false
                } else {
                    v.pos = nextPos
                    anyActive = true
                }
            }

            for (i in 0 until chunkFrames) {
                val s = mixBuf[i].coerceIn(-1f, 1f)
                val pcm = (s * 32767f).toInt().toShort()
                val o = i shl 1
                outBuf[o] = pcm
                outBuf[o + 1] = pcm
            }

            val written = try {
                audioTrack.write(outBuf, 0, outBuf.size)
            } catch (_: Exception) {
                -1
            }
            if (written < 0) break

            if (!anyActive && !sessionActive &&
                System.currentTimeMillis() - lastPlayAtMs > idleTimeoutMs
            ) {
                break
            }
        }

        synchronized(lock) {
            running = false
            if (track === audioTrack) {
                track = null
            }
            try {
                audioTrack.pause()
                audioTrack.flush()
                audioTrack.release()
            } catch (_: Exception) {
            }
        }
    }

    fun onPause() {
        sessionActive = false
        synchronized(lock) {
            running = false
        }
    }

    fun release() {
        released = true
        sessionActive = false
        synchronized(lock) {
            running = false
            track?.let {
                try {
                    it.pause()
                    it.flush()
                    it.release()
                } catch (_: Exception) {
                }
            }
            track = null
        }
        clips.clear()
    }
}
