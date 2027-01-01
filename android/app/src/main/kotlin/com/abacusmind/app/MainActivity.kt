package com.abacusmind.app

import android.Manifest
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
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest

class MainActivity : FlutterActivity() {
    private val soundChannelName = "com.abacusmind.app/sound"
    private val platformChannelName = "com.abacusmind.app/platform"
    private val updateEventsChannelName = "com.abacusmind.app/update_events"
    private val notifPermissionRequestCode = 4110

    private var soundPool: SoundPool? = null
    private var lowLatencyAudio: LowLatencyAudioEngine? = null
    private val loadedSoundIds = mutableSetOf<Int>()
    private var audioWarmedUp = false

    private var cachedVibrator: Vibrator? = null
    private var cachedHasVibrator: Boolean = false
    private var cachedHasAmplitudeControl: Boolean = false
    private var cachedSupportsPrimitives: Boolean = false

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
        initVibratorCache()
        lowLatencyAudio = LowLatencyAudioEngine(this)
        initSoundPool()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, soundChannelName)
            .setMethodCallHandler { call, result ->
                val volArg = (call.argument<Double>("volume") ?: 1.0).toFloat().coerceIn(0f, 1f)
                when (call.method) {
                    "warmUpAudio" -> {
                        lowLatencyAudio?.setSessionActive(true)
                        warmUpAudioPipeline()
                        result.success(null)
                    }
                    "setAudioSessionActive" -> {
                        val active = call.argument<Boolean>("active") ?: false
                        lowLatencyAudio?.setSessionActive(active)
                        result.success(null)
                    }
                    "playWalkthroughBead" -> {
                        // Quiet bead snap ONLY — zero haptics during guided walkthrough.
                        val towardBeam = call.argument<Boolean>("towardBeam") ?: true
                        if (volArg > 0f) {
                            val key = if (towardBeam) "bead_up" else "bead_down"
                            val id = if (towardBeam) beadUpId else beadDownId
                            if (lowLatencyAudio?.play(key, volArg) != true) {
                                playSample(id, volArg, jitter = false)
                            }
                        }
                        result.success(null)
                    }
                    "playBeadImpact" -> {
                        // Single atomic IPC call: fires low-latency audio + calibrated
                        // physical impact haptic simultaneously.
                        val towardBeam = call.argument<Boolean>("towardBeam") ?: true
                        val soundEnabled = call.argument<Boolean>("soundEnabled") ?: true
                        val hapticsEnabled = call.argument<Boolean>("hapticsEnabled") ?: true
                        val durationMs = (call.argument<Int>("durationMs") ?: if (towardBeam) 26 else 20)
                            .toLong().coerceIn(10L, 80L)
                        val amplitude = (call.argument<Int>("amplitude") ?: if (towardBeam) 235 else 190)
                            .coerceIn(1, 255)
                        val intensity = (call.argument<Double>("hapticIntensity") ?: 0.7)
                            .toFloat().coerceIn(0.2f, 1.0f)

                        if (soundEnabled && volArg > 0f) {
                            val key = if (towardBeam) "bead_up" else "bead_down"
                            val id = if (towardBeam) beadUpId else beadDownId
                            val gain = (if (towardBeam) 0.96f else 0.94f) * volArg
                            if (lowLatencyAudio?.play(key, gain) != true) {
                                playSample(id, gain, jitter = false)
                            }
                        }
                        if (hapticsEnabled) {
                            triggerImpactHaptic(towardBeam, durationMs, amplitude, intensity)
                        }
                        result.success(null)
                    }
                    "playBeadUp" -> {
                        val gain = 0.94f * volArg
                        if (lowLatencyAudio?.play("bead_up", gain) != true) {
                            playSample(beadUpId, gain, jitter = false)
                        }
                        result.success(null)
                    }
                    "playBeadDown" -> {
                        val gain = 0.92f * volArg
                        if (lowLatencyAudio?.play("bead_down", gain) != true) {
                            playSample(beadDownId, gain, jitter = false)
                        }
                        result.success(null)
                    }
                    "playSweep" -> {
                        val gain = 0.94f * volArg
                        if (lowLatencyAudio?.play("sweep", gain) != true) {
                            playSample(sweepId, gain, jitter = false)
                        }
                        result.success(null)
                    }
                    "playFlashTick" -> {
                        val gain = 0.88f * volArg
                        if (lowLatencyAudio?.play("flash_tick", gain) != true) {
                            playSample(flashTickId, gain, jitter = false)
                        }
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
                        if (profile != "silent" && volArg > 0f) {
                            val gain = 0.90f * volArg
                            if (lowLatencyAudio?.play(profile, gain) != true && id != 0) {
                                playSample(id, gain, jitter = false)
                            }
                        }
                        result.success(null)
                    }
                    "playFlashGo" -> {
                        if (volArg > 0f) {
                            val gain = 0.88f * volArg
                            if (lowLatencyAudio?.play("flash_go", gain) != true) {
                                playSample(flashGoId, gain, jitter = false)
                            }
                        }
                        result.success(null)
                    }
                    "playFlashComplete" -> {
                        if (volArg > 0f) {
                            val gain = 0.88f * volArg
                            if (lowLatencyAudio?.play("flash_complete", gain) != true) {
                                playSample(flashCompleteId, gain, jitter = false)
                            }
                        }
                        result.success(null)
                    }
                    "getHapticCapabilities" -> {
                        result.success(
                            mapOf(
                                "hasVibrator" to cachedHasVibrator,
                                "hasAmplitudeControl" to cachedHasAmplitudeControl,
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

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, updateEventsChannelName)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    ApkUpdateDownloadService.setEventListener { snapshot ->
                        events?.success(snapshot)
                    }
                    events?.success(ApkUpdateDownloadService.getPersistedState(applicationContext))
                }

                override fun onCancel(arguments: Any?) {
                    ApkUpdateDownloadService.setEventListener(null)
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, platformChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAppVersionInfo" -> result.success(readVersionInfo())
                    "isInMultiWindowMode" -> {
                        val multi = Build.VERSION.SDK_INT >= Build.VERSION_CODES.N && isInMultiWindowMode
                        result.success(multi)
                    }
                    "verifySigningCertificate" -> result.success(verifySigningCertificate())
                    "openExternalUrl" -> {
                        val url = call.argument<String>("url") ?: ""
                        result.success(openExternalUrl(url))
                    }
                    "verifyDownloadedApk" -> {
                        val filePath = call.argument<String>("filePath") ?: ""
                        val expectedSha = call.argument<String>("expectedSha256")
                        val currentVersionCode =
                            (call.argument<Number>("currentVersionCode") ?: 1L).toLong()
                        Thread {
                            val res = ApkVerifier.verifyDownloadedApk(
                                applicationContext,
                                filePath,
                                expectedSha,
                                currentVersionCode,
                            )
                            runOnUiThread { result.success(res) }
                        }.start()
                    }
                    "startBackgroundUpdate" -> {
                        val targetVersion = (call.argument<Number>("targetVersion") ?: 0).toInt()
                        val apkUrl = call.argument<String>("apkUrl") ?: ""
                        val expectedSha = call.argument<String>("expectedSha256")
                        val expectedSize = (call.argument<Number>("expectedSizeBytes"))?.toLong()
                        val currentVersionCode =
                            (call.argument<Number>("currentVersionCode") ?: 1L).toLong()
                        requestNotificationPermissionIfNeeded()
                        ApkUpdateDownloadService.startOrResume(
                            context = applicationContext,
                            targetVersion = targetVersion,
                            apkUrl = apkUrl,
                            expectedSha256 = expectedSha,
                            expectedSizeBytes = expectedSize,
                            currentVersionCode = currentVersionCode,
                        )
                        result.success(true)
                    }
                    "pauseBackgroundUpdate" -> {
                        ApkUpdateDownloadService.pause(applicationContext)
                        result.success(true)
                    }
                    "getBackgroundUpdateState" -> {
                        result.success(ApkUpdateDownloadService.getPersistedState(applicationContext))
                    }
                    "cleanupStaleUpdates" -> {
                        val currentVersionCode =
                            (call.argument<Number>("currentVersionCode") ?: 1L).toLong()
                        Thread {
                            ApkUpdateDownloadService.cleanupStaleFiles(applicationContext, currentVersionCode)
                            runOnUiThread { result.success(true) }
                        }.start()
                    }
                    "canRequestPackageInstalls" -> result.success(canRequestPackageInstalls())
                    "openInstallPermissionSettings" ->
                        result.success(openInstallPermissionSettings())
                    "installApk" -> {
                        val filePath = call.argument<String>("filePath") ?: ""
                        result.success(installApk(filePath))
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun initVibratorCache() {
        cachedVibrator = try {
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
        cachedHasVibrator = cachedVibrator?.hasVibrator() == true
        cachedHasAmplitudeControl = cachedHasVibrator &&
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.O &&
            cachedVibrator?.hasAmplitudeControl() == true
        cachedSupportsPrimitives = cachedHasVibrator &&
            Build.VERSION.SDK_INT >= Build.VERSION_CODES.R &&
            try {
                cachedVibrator?.areAllPrimitivesSupported(
                    VibrationEffect.Composition.PRIMITIVE_CLICK,
                    VibrationEffect.Composition.PRIMITIVE_TICK,
                ) == true
            } catch (_: Exception) {
                false
            }
    }

    private fun warmUpAudioPipeline() {
        if (audioWarmedUp) return
        val pool = soundPool ?: return
        if (beadUpId != 0 && loadedSoundIds.contains(beadUpId)) {
            audioWarmedUp = true
            try {
                pool.play(beadUpId, 0f, 0f, 0, 0, 1.0f)
            } catch (_: Exception) {
                audioWarmedUp = false
            }
        }
    }

    private fun triggerImpactHaptic(
        towardBeam: Boolean,
        durationMs: Long,
        amplitude: Int,
        intensity: Float,
    ) {
        val vib = cachedVibrator ?: return
        if (!cachedHasVibrator) return
        try {
            vib.cancel()
            if (cachedSupportsPrimitives && Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                val primId = if (towardBeam) {
                    VibrationEffect.Composition.PRIMITIVE_CLICK
                } else {
                    VibrationEffect.Composition.PRIMITIVE_TICK
                }
                val scale = (if (towardBeam) intensity else intensity * 0.82f)
                    .coerceIn(0.55f, 1.0f)
                val effect = VibrationEffect.startComposition()
                    .addPrimitive(primId, scale)
                    .compose()
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    val attrs = VibrationAttributes.Builder()
                        .setUsage(VibrationAttributes.USAGE_TOUCH)
                        .build()
                    vib.vibrate(effect, attrs)
                } else {
                    vib.vibrate(effect)
                }
            } else {
                triggerVibration(durationMs, amplitude)
            }
        } catch (_: Exception) {
            // Gracefully ignore OEM vibration errors.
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

    private fun requestNotificationPermissionIfNeeded() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            if (ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS)
                != PackageManager.PERMISSION_GRANTED
            ) {
                try {
                    ActivityCompat.requestPermissions(
                        this,
                        arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                        notifPermissionRequestCode,
                    )
                } catch (_: Exception) {
                    // Gracefully continue download even if prompt cannot be shown.
                }
            }
        }
    }

    private fun isInsideUpdatesDir(file: File): Boolean =
        ApkVerifier.isInsideUpdatesDir(applicationContext, file)

    private fun extractArchiveCertSha256List(pkgInfo: android.content.pm.PackageInfo): List<String> =
        ApkVerifier.extractArchiveCertSha256List(pkgInfo)

    private fun canRequestPackageInstalls(): Boolean {
        return try {
            Build.VERSION.SDK_INT < Build.VERSION_CODES.O ||
                packageManager.canRequestPackageInstalls()
        } catch (_: Exception) {
            false
        }
    }

    private fun openInstallPermissionSettings(): Boolean {
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val intent = Intent(
                    Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES,
                    Uri.parse("package:$packageName")
                ).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                }
                startActivity(intent)
                true
            } else {
                true
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun installApk(filePath: String): Boolean {
        val file = File(filePath)
        if (!file.exists() || !isInsideUpdatesDir(file)) return false
        return try {
            val uri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                file
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun getSigningCertSha256List(): List<String> {
        return try {
            val pkgInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                val flags = PackageManager.GET_SIGNING_CERTIFICATES
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                    packageManager.getPackageInfo(
                        packageName,
                        PackageManager.PackageInfoFlags.of(flags.toLong())
                    )
                } else {
                    @Suppress("DEPRECATION")
                    packageManager.getPackageInfo(packageName, flags)
                }
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(
                    packageName,
                    PackageManager.GET_SIGNATURES
                )
            }
            extractArchiveCertSha256List(pkgInfo)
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

    private fun triggerVibration(durationMs: Long, amplitude: Int) {
        val vib = cachedVibrator ?: return
        if (!cachedHasVibrator) return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val amp = if (cachedHasAmplitudeControl) {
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
        pool.setOnLoadCompleteListener { _, sampleId, status ->
            if (status == 0) {
                loadedSoundIds.add(sampleId)
                if (sampleId == beadUpId && !audioWarmedUp) {
                    warmUpAudioPipeline()
                }
            }
        }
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

    private fun playSample(soundId: Int, volume: Float, jitter: Boolean = false) {
        if (soundId == 0 || volume <= 0f) return
        // Force 1.0f rate so Android AudioFlinger stays on the FastMixer path.
        val vol = volume.coerceIn(0f, 1f)
        soundPool?.play(soundId, vol, vol, 1, 0, 1.0f)
    }

    override fun onPause() {
        lowLatencyAudio?.onPause()
        super.onPause()
    }

    override fun onResume() {
        super.onResume()
        if (loadedSoundIds.contains(beadUpId)) {
            try {
                soundPool?.play(beadUpId, 0f, 0f, 0, 0, 1.0f)
            } catch (_: Exception) {
            }
        }
    }

    override fun onDestroy() {
        ApkUpdateDownloadService.setEventListener(null)
        lowLatencyAudio?.release()
        lowLatencyAudio = null
        soundPool?.release()
        soundPool = null
        loadedSoundIds.clear()
        audioWarmedUp = false
        super.onDestroy()
    }
}
