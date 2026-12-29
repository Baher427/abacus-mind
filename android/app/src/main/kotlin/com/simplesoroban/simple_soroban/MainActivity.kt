package com.simplesoroban.simple_soroban

import android.media.AudioAttributes
import android.media.SoundPool
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import kotlin.random.Random

class MainActivity : FlutterActivity() {
    private val channelName = "com.simplesoroban.app/sound"
    private var soundPool: SoundPool? = null
    private var beadUpId: Int = 0
    private var beadDownId: Int = 0
    private var sweepId: Int = 0
    private var flashTickId: Int = 0

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initSoundPool()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "playBeadUp" -> {
                        playSample(beadUpId, 0.92f)
                        result.success(null)
                    }
                    "playBeadDown" -> {
                        playSample(beadDownId, 0.90f)
                        result.success(null)
                    }
                    "playSweep" -> {
                        playSample(sweepId, 0.94f, jitter = false)
                        result.success(null)
                    }
                    "playFlashTick" -> {
                        playSample(flashTickId, 0.86f, jitter = false)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun initSoundPool() {
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_GAME)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        val pool = SoundPool.Builder()
            .setMaxStreams(8)
            .setAudioAttributes(attrs)
            .build()
        soundPool = pool

        beadUpId = loadAsset(pool, "flutter_assets/assets/audio/bead_up.wav")
        beadDownId = loadAsset(pool, "flutter_assets/assets/audio/bead_down.wav")
        sweepId = loadAsset(pool, "flutter_assets/assets/audio/bead_sweep.wav")
        flashTickId = loadAsset(pool, "flutter_assets/assets/audio/flash_tick.wav")
    }

    private fun loadAsset(pool: SoundPool, assetPath: String): Int {
        return try {
            assets.openFd(assetPath).use { afd ->
                pool.load(afd, 1)
            }
        } catch (_: Exception) {
            0
        }
    }

    private fun playSample(soundId: Int, volume: Float, jitter: Boolean = true) {
        if (soundId == 0) return
        val pitchRate = if (jitter) 0.95f + Random.nextFloat() * 0.10f else 1.0f
        val vol = if (jitter) {
            (volume * (0.90f + Random.nextFloat() * 0.10f)).coerceIn(0f, 1f)
        } else {
            volume.coerceIn(0f, 1f)
        }
        soundPool?.play(soundId, vol, vol, 1, 0, pitchRate)
    }

    override fun onDestroy() {
        soundPool?.release()
        soundPool = null
        super.onDestroy()
    }
}
