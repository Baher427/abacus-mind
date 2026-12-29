package com.abacusmind.app

import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.SoundPool
import android.net.Uri
import android.os.Build
import android.os.VibrationAttributes
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest
import kotlin.random.Random

class MainActivity : FlutterActivity() {
    private val soundChannelName = "com.abacusmind.app/sound"
    private val platformChannelName = "com.abacusmind.app/platform"

    private var soundPool: SoundPool? = null
    private var beadUpId: Int = 0
    private var beadDownId: Int = 0
    private var sweepId: Int = 0
    private var flashTickId: Int = 0
    private var flashWoodId: Int = 0
    private var flashBeepId: Int = 0
    private var flashClickId: Int = 0
    private var flashMarimbaId: Int = 0
    private var flashGoId: Int = 0
    private var flashCompleteId: Int = 0

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initSoundPool()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, soundChannelName)
            .setMethodCallHandler { call, result ->
                val volArg = (call.argument<Double>("volume") ?: 1.0).toFloat().coerceIn(0f, 1f)
                when (call.method) {
                    "playBeadUp" -> {
                        playSample(beadUpId, 0.92f * volArg)
                        result.success(null)
                    }
                    "playBeadDown" -> {
                        playSample(beadDownId, 0.90f * volArg)
                        result.success(null)
                    }
                    "playSweep" -> {
                        playSample(sweepId, 0.94f * volArg, jitter = false)
                        result.success(null)
                    }
                    "playFlashTick" -> {
                        playSample(flashTickId, 0.86f * volArg, jitter = false)
                        result.success(null)
                    }
                    "playFlashProfile" -> {
                        val profile = call.argument<String>("profile") ?: "woodTick"
                        val id = when (profile) {
                            "woodTick" -> if (flashWoodId != 0) flashWoodId else flashTickId
                            "digitalBeep" -> flashBeepId
                            "metronomeClick" -> flashClickId
                            "zenMarimba" -> flashMarimbaId
                            "silent" -> 0
                            else -> flashTickId
                        }
                        if (id != 0 && volArg > 0f) {
                            playSample(id, 0.90f * volArg, jitter = false)
                        }
                        result.success(null)
                    }
                    "playFlashGo" -> {
                        if (volArg > 0f) {
                            playSample(flashGoId, 0.88f * volArg, jitter = false)
                        }
                        result.success(null)
                    }
                    "playFlashComplete" -> {
                        if (volArg > 0f) {
                            playSample(flashCompleteId, 0.88f * volArg, jitter = false)
                        }
                        result.success(null)
                    }
                    "getHapticCapabilities" -> {
                        val vib = getVibrator()
                        val hasVib = vib?.hasVibrator() == true
                        val hasAmp = hasVib &&
                            Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
                            vib.hasAmplitudeControl()
                        result.success(
                            mapOf(
                                "hasVibrator" to hasVib,
                                "hasAmplitudeControl" to hasAmp,
                            )
                        )
                    }
                    "vibrate" -> {
                        val durationMs = (call.argument<Int>("durationMs") ?: 18)
                            .toLong().coerceIn(5L, 200L)
                        val amplitude = (call.argument<Int>("amplitude") ?: 180)
                            .coerceIn(1, 255)
                        triggerVibration(durationMs, amplitude)
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, platformChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAppVersionInfo" -> result.success(readVersionInfo())
                    "verifySigningCertificate" -> result.success(verifySigningCertificate())
                    "openExternalUrl" -> {
                        val url = call.argument<String>("url") ?: ""
                        result.success(openExternalUrl(url))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun readVersionInfo(): Map<String, Any> {
        return try {
            val pkgInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(0)
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(packageName, 0)
            }
            val code = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                pkgInfo.longVersionCode
            } else {
                @Suppress("DEPRECATION")
                pkgInfo.versionCode.toLong()
            }
            mapOf(
                "versionCode" to code,
                "versionName" to (pkgInfo.versionName ?: "1.0.0"),
                "packageName" to packageName,
                "isDebug" to BuildConfig.DEBUG,
            )
        } catch (_: Exception) {
            mapOf(
                "versionCode" to 1L,
                "versionName" to "1.0.0",
                "packageName" to packageName,
                "isDebug" to BuildConfig.DEBUG,
            )
        }
    }

    private fun verifySigningCertificate(): Map<String, Any> {
        val expected = BuildConfig.EXPECTED_CERT_SHA256.uppercase()
        val hashes = getSigningCertSha256List()
        val primary = hashes.firstOrNull() ?: ""
        val matches = expected.isNotEmpty() && hashes.any { it.equals(expected, ignoreCase = true) }
        return mapOf(
            "valid" to (BuildConfig.DEBUG || matches),
            "isDebug" to BuildConfig.DEBUG,
            "fingerprint" to primary,
        )
    }

    private fun getSigningCertSha256List(): List<String> {
        return try {
            val signatures = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                val flags = PackageManager.GET_SIGNING_CERTIFICATES
                val pkgInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    packageManager.getPackageInfo(
                        packageName,
                        PackageManager.PackageInfoFlags.of(flags.toLong())
                    )
                } else {
                    @Suppress("DEPRECATION")
                    packageManager.getPackageInfo(packageName, flags)
                }
                val signingInfo = pkgInfo.signingInfo
                if (signingInfo == null) {
                    emptyArray()
                } else if (signingInfo.hasMultipleSigners()) {
                    signingInfo.apkContentsSigners
                } else {
                    signingInfo.signingCertificateHistory
                }
            } else {
                @Suppress("DEPRECATION")
                val pkgInfo = packageManager.getPackageInfo(
                    packageName,
                    PackageManager.GET_SIGNATURES
                )
                @Suppress("DEPRECATION")
                pkgInfo.signatures ?: emptyArray()
            }

            val md = MessageDigest.getInstance("SHA-256")
            signatures.map { sig ->
                md.reset()
                md.digest(sig.toByteArray()).joinToString("") { "%02X".format(it) }
            }
        } catch (_: Exception) {
            emptyList()
        }
    }

    private fun openExternalUrl(url: String): Boolean {
        val trimmed = url.trim()
        if (!trimmed.startsWith("https://")) return false
        return try {
            val intent = Intent(Intent.ACTION_VIEW, Uri.parse(trimmed)).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun getVibrator(): Vibrator? {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                vm?.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            }
        } catch (_: Exception) {
            null
        }
    }

    private fun triggerVibration(durationMs: Long, amplitude: Int) {
        val vib = getVibrator() ?: return
        if (!vib.hasVibrator()) return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val amp = if (vib.hasAmplitudeControl()) {
                    amplitude
                } else {
                    VibrationEffect.DEFAULT_AMPLITUDE
                }
                val effect = VibrationEffect.createOneShot(durationMs, amp)
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    val attrs = VibrationAttributes.Builder()
                        .setUsage(VibrationAttributes.USAGE_TOUCH)
                        .build()
                    vib.vibrate(effect, attrs)
                } else {
                    vib.vibrate(effect)
                }
            } else {
                @Suppress("DEPRECATION")
                vib.vibrate(durationMs)
            }
        } catch (_: Exception) {
            // Gracefully ignore OEM vibration errors.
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
        flashWoodId = loadAsset(pool, "flutter_assets/assets/audio/flash_wood.wav")
        flashBeepId = loadAsset(pool, "flutter_assets/assets/audio/flash_beep.wav")
        flashClickId = loadAsset(pool, "flutter_assets/assets/audio/flash_click.wav")
        flashMarimbaId = loadAsset(pool, "flutter_assets/assets/audio/flash_marimba.wav")
        flashGoId = loadAsset(pool, "flutter_assets/assets/audio/flash_go.wav")
        flashCompleteId = loadAsset(pool, "flutter_assets/assets/audio/flash_complete.wav")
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
        if (soundId == 0 || volume <= 0f) return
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
