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
import android.provider.Settings
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.FileInputStream
import java.security.MessageDigest
import kotlin.random.Random

class MainActivity : FlutterActivity() {
    private val soundChannelName = "com.abacusmind.app/sound"
    private val platformChannelName = "com.abacusmind.app/platform"

    private var soundPool: SoundPool? = null
    private val loadedSoundIds = mutableSetOf<Int>()
    private var audioWarmedUp = false

    private var cachedVibrator: Vibrator? = null
    private var cachedHasVibrator: Boolean = false
    private var cachedHasAmplitudeControl: Boolean = false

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
        initSoundPool()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, soundChannelName)
            .setMethodCallHandler { call, result ->
                val volArg = (call.argument<Double>("volume") ?: 1.0).toFloat().coerceIn(0f, 1f)
                when (call.method) {
                    "warmUpAudio" -> {
                        warmUpAudioPipeline()
                        result.success(null)
                    }
                    "playBeadImpact" -> {
                        // Single atomic IPC call: fires sound + physical impact haptic
                        // simultaneously with zero double-channel overhead.
                        val towardBeam = call.argument<Boolean>("towardBeam") ?: true
                        val soundEnabled = call.argument<Boolean>("soundEnabled") ?: true
                        val hapticsEnabled = call.argument<Boolean>("hapticsEnabled") ?: true
                        val durationMs = (call.argument<Int>("durationMs") ?: if (towardBeam) 12 else 9)
                            .toLong().coerceIn(5L, 80L)
                        val amplitude = (call.argument<Int>("amplitude") ?: if (towardBeam) 200 else 155)
                            .coerceIn(1, 255)

                        if (soundEnabled && volArg > 0f) {
                            val id = if (towardBeam) beadUpId else beadDownId
                            val scale = if (towardBeam) 0.94f else 0.92f
                            playSample(id, scale * volArg)
                        }
                        if (hapticsEnabled) {
                            triggerImpactHaptic(towardBeam, durationMs, amplitude)
                        }
                        result.success(null)
                    }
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

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, platformChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "getAppVersionInfo" -> result.success(readVersionInfo())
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
                            val res = verifyDownloadedApk(filePath, expectedSha, currentVersionCode)
                            runOnUiThread { result.success(res) }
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

    private fun triggerImpactHaptic(towardBeam: Boolean, durationMs: Long, amplitude: Int) {
        val vib = cachedVibrator ?: return
        if (!cachedHasVibrator) return
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q && !cachedHasAmplitudeControl) {
                val effectId = if (towardBeam) {
                    VibrationEffect.EFFECT_CLICK
                } else {
                    VibrationEffect.EFFECT_TICK
                }
                val effect = VibrationEffect.createPredefined(effectId)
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

    private fun isInsideUpdatesDir(file: File): Boolean {
        return try {
            val updatesDir = File(cacheDir, "updates").canonicalFile
            val canonical = file.canonicalFile
            canonical.path.startsWith(updatesDir.path + File.separator)
        } catch (_: Exception) {
            false
        }
    }

    private fun verifyDownloadedApk(
        filePath: String,
        expectedSha256: String?,
        currentVersionCode: Long,
    ): Map<String, Any> {
        val file = File(filePath)
        if (!file.exists() || !isInsideUpdatesDir(file)) {
            return mapOf("valid" to false, "reason" to "invalid_path")
        }

        // Layer 1: Stream full file SHA-256 verification.
        if (!expectedSha256.isNullOrBlank()) {
            val normalizedExpected = expectedSha256.trim().lowercase()
            val actualSha = try {
                computeFileSha256(file)
            } catch (_: Exception) {
                ""
            }
            if (actualSha.isEmpty() || actualSha != normalizedExpected) {
                file.delete()
                return mapOf("valid" to false, "reason" to "sha256_mismatch")
            }
        }

        // Layer 2: Verify APK archive package name, anti-downgrade versionCode,
        // and official signing certificate fingerprint.
        return try {
            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                PackageManager.GET_SIGNING_CERTIFICATES
            } else {
                @Suppress("DEPRECATION")
                PackageManager.GET_SIGNATURES
            }
            val archiveInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageArchiveInfo(
                    file.absolutePath,
                    PackageManager.PackageInfoFlags.of(flags.toLong())
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageArchiveInfo(file.absolutePath, flags)
            }
            if (archiveInfo == null) {
                file.delete()
                return mapOf("valid" to false, "reason" to "corrupt_apk")
            }
            if (archiveInfo.packageName != packageName) {
                file.delete()
                return mapOf("valid" to false, "reason" to "package_mismatch")
            }
            val archiveVersion = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                archiveInfo.longVersionCode
            } else {
                @Suppress("DEPRECATION")
                archiveInfo.versionCode.toLong()
            }
            if (archiveVersion <= currentVersionCode) {
                file.delete()
                return mapOf("valid" to false, "reason" to "version_downgrade")
            }

            val expectedCert = BuildConfig.EXPECTED_CERT_SHA256.uppercase()
            val sigHashes = extractArchiveCertSha256List(archiveInfo)
            val certMatches = expectedCert.isNotEmpty() &&
                sigHashes.any { it.equals(expectedCert, ignoreCase = true) }
            if (!BuildConfig.DEBUG && !certMatches) {
                file.delete()
                return mapOf("valid" to false, "reason" to "signature_mismatch")
            }

            mapOf(
                "valid" to true,
                "versionCode" to archiveVersion,
                "reason" to "ok",
            )
        } catch (_: Exception) {
            file.delete()
            mapOf("valid" to false, "reason" to "verify_exception")
        }
    }

    private fun computeFileSha256(file: File): String {
        val md = MessageDigest.getInstance("SHA-256")
        val buf = ByteArray(64 * 1024)
        FileInputStream(file).use { fis ->
            var n = fis.read(buf)
            while (n > 0) {
                md.update(buf, 0, n)
                n = fis.read(buf)
            }
        }
        return md.digest().joinToString("") { "%02x".format(it) }
    }

    private fun extractArchiveCertSha256List(pkgInfo: android.content.pm.PackageInfo): List<String> {
        val signatures = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val signingInfo = pkgInfo.signingInfo ?: return emptyList()
            if (signingInfo.hasMultipleSigners()) {
                signingInfo.apkContentsSigners
            } else {
                signingInfo.signingCertificateHistory
            }
        } else {
            @Suppress("DEPRECATION")
            pkgInfo.signatures ?: emptyArray()
        }
        val md = MessageDigest.getInstance("SHA-256")
        return signatures.map { sig ->
            md.reset()
            md.digest(sig.toByteArray()).joinToString("") { "%02X".format(it) }
        }
    }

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

    private fun playSample(soundId: Int, volume: Float, jitter: Boolean = true) {
        if (soundId == 0 || volume <= 0f) return
        val pitchRate = if (jitter) 0.96f + Random.nextFloat() * 0.08f else 1.0f
        val vol = if (jitter) {
            (volume * (0.92f + Random.nextFloat() * 0.08f)).coerceIn(0f, 1f)
        } else {
            volume.coerceIn(0f, 1f)
        }
        soundPool?.play(soundId, vol, vol, 1, 0, pitchRate)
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
        soundPool?.release()
        soundPool = null
        loadedSoundIds.clear()
        audioWarmedUp = false
        super.onDestroy()
    }
}
