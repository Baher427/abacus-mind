package com.abacusmind.app

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageInfo
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.Log
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import java.io.File
import java.io.FileInputStream
import java.io.IOException
import java.io.RandomAccessFile
import java.net.HttpURLConnection
import java.net.URL
import java.security.MessageDigest
import java.util.Locale
import java.util.concurrent.CountDownLatch
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicInteger
import java.util.concurrent.atomic.AtomicLong
import java.util.concurrent.atomic.AtomicReference

/**
 * Single-sourced APK integrity verifier shared by [ApkUpdateDownloadService]
 * and [MainActivity.verifyDownloadedApk].
 *
 * Security rule: NEVER disable, bypass, or weaken SHA-256 or signing
 * certificate verification. Files are deleted ONLY on confirmed integrity
 * failure, never on transient network errors.
 */
object ApkVerifier {
    private const val TAG = "AbacusApkVerifier"

    private val INTEGRITY_FAILURE_REASONS = setOf(
        "invalid_server_file",
        "sha256_mismatch",
        "corrupt_apk",
        "package_mismatch",
        "version_downgrade",
        "signature_mismatch",
    )

    fun updatesDir(context: Context): File {
        val dir = File(context.cacheDir, "updates")
        if (!dir.exists()) dir.mkdirs()
        return dir
    }

    fun isInsideUpdatesDir(context: Context, file: File): Boolean {
        return try {
            val base = updatesDir(context).canonicalFile
            val canonical = file.canonicalFile
            canonical.path.startsWith(base.path + File.separator)
        } catch (_: Exception) {
            false
        }
    }

    fun hasZipMagicBytes(file: File): Boolean {
        if (!file.exists() || file.length() < 2L) return false
        return try {
            FileInputStream(file).use { fis ->
                val b0 = fis.read()
                val b1 = fis.read()
                b0 == 0x50 && b1 == 0x4B
            }
        } catch (_: Exception) {
            false
        }
    }

    fun computeFileSha256(file: File): String {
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

    fun extractArchiveCertSha256List(pkgInfo: PackageInfo): List<String> {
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

    fun verifyDownloadedApk(
        context: Context,
        filePath: String,
        expectedSha256: String?,
        currentVersionCode: Long,
    ): Map<String, Any> {
        val file = File(filePath)
        if (!file.exists() || !isInsideUpdatesDir(context, file)) {
            return mapOf("valid" to false, "reason" to "invalid_path")
        }

        val normalizedExpected = expectedSha256?.trim()?.lowercase(Locale.US).orEmpty()

        // Early ZIP/APK magic-byte check ('PK' / 0x50 0x4B).
        if (!hasZipMagicBytes(file)) {
            file.delete()
            return mapOf(
                "valid" to false,
                "reason" to "invalid_server_file",
                "expectedSha256" to normalizedExpected,
                "actualSha256" to "",
            )
        }

        // Layer 1: Streamed full-file SHA-256 verification.
        val actualSha = try {
            computeFileSha256(file)
        } catch (_: Exception) {
            ""
        }
        if (normalizedExpected.isNotEmpty() &&
            (actualSha.isEmpty() || actualSha != normalizedExpected)
        ) {
            if (BuildConfig.DEBUG) {
                Log.e(
                    TAG,
                    "SHA-256 mismatch for ${file.name}: expected=$normalizedExpected actual=$actualSha",
                )
            }
            file.delete()
            return mapOf(
                "valid" to false,
                "reason" to "sha256_mismatch",
                "expectedSha256" to normalizedExpected,
                "actualSha256" to actualSha,
            )
        }

        // Layer 2: Verify APK archive package name, anti-downgrade versionCode,
        // and official release signing certificate fingerprint.
        return try {
            val pm = context.packageManager
            val flags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                PackageManager.GET_SIGNING_CERTIFICATES
            } else {
                @Suppress("DEPRECATION")
                PackageManager.GET_SIGNATURES
            }
            val archiveInfo = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                pm.getPackageArchiveInfo(
                    file.absolutePath,
                    PackageManager.PackageInfoFlags.of(flags.toLong()),
                )
            } else {
                @Suppress("DEPRECATION")
                pm.getPackageArchiveInfo(file.absolutePath, flags)
            }
            if (archiveInfo == null) {
                file.delete()
                return mapOf(
                    "valid" to false,
                    "reason" to "corrupt_apk",
                    "expectedSha256" to normalizedExpected,
                    "actualSha256" to actualSha,
                )
            }
            if (archiveInfo.packageName != context.packageName) {
                file.delete()
                return mapOf(
                    "valid" to false,
                    "reason" to "package_mismatch",
                    "expectedSha256" to normalizedExpected,
                    "actualSha256" to actualSha,
                )
            }
            val archiveVersion = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                archiveInfo.longVersionCode
            } else {
                @Suppress("DEPRECATION")
                archiveInfo.versionCode.toLong()
            }
            if (archiveVersion <= currentVersionCode) {
                file.delete()
                return mapOf(
                    "valid" to false,
                    "reason" to "version_downgrade",
                    "expectedSha256" to normalizedExpected,
                    "actualSha256" to actualSha,
                )
            }

            val expectedCert = BuildConfig.EXPECTED_CERT_SHA256.uppercase(Locale.US)
            val sigHashes = extractArchiveCertSha256List(archiveInfo)
            val certMatches = expectedCert.isNotEmpty() &&
                sigHashes.any { it.equals(expectedCert, ignoreCase = true) }
            if (!BuildConfig.DEBUG && !certMatches) {
                file.delete()
                return mapOf(
                    "valid" to false,
                    "reason" to "signature_mismatch",
                    "expectedSha256" to normalizedExpected,
                    "actualSha256" to actualSha,
                )
            }

            mapOf(
                "valid" to true,
                "versionCode" to archiveVersion,
                "reason" to "ok",
                "expectedSha256" to normalizedExpected,
                "actualSha256" to actualSha,
            )
        } catch (_: Exception) {
            // Do NOT delete on transient OS/PM reflection exceptions.
            mapOf(
                "valid" to false,
                "reason" to "verify_exception",
                "expectedSha256" to normalizedExpected,
                "actualSha256" to actualSha,
            )
        }
    }

    fun isConfirmedIntegrityFailure(reason: String?): Boolean =
        reason != null && INTEGRITY_FAILURE_REASONS.contains(reason)
}

/**
 * Persistent Android Foreground Service (`FOREGROUND_SERVICE_DATA_SYNC`) for
 * background GitHub Releases APK downloads.
 *
 * Key guarantees:
 * - Always re-resolves redirects from the canonical GitHub Releases URL on
 *   every start and resume (no expiring signed CDN URLs cached across pauses).
 * - Strict HTTPS allowlist verified on every redirect hop.
 * - Safe `206 Partial Content` resume via `RandomAccessFile("rw")` (never truncates)
 *   plus clean `200 OK` reset (`setLength(0L)` before writing byte 0).
 * - Early `Content-Type` and ZIP/APK magic-byte (`PK` / `0x50 0x4B`) validation.
 * - Persisted state in `SharedPreferences("abacus_update_state")` keyed by
 *   `(targetVersion, apkUrl, expectedSha256)`.
 * - Singleton worker guard: never spawns duplicate concurrent downloads.
 */
class ApkUpdateDownloadService : Service() {

    companion object {
        private const val TAG = "ApkUpdateService"
        private const val PREFS_NAME = "abacus_update_state"
        private const val CHANNEL_ID = "abacus_update_channel"
        private const val NOTIFICATION_ID = 4109
        private const val MAX_REDIRECTS = 8
        private const val STORAGE_SAFETY_MARGIN_BYTES = 15L * 1024L * 1024L
        private const val SEG_COUNT = 3
        private const val MIN_SEGMENTED_SIZE_BYTES = 4L * 1024L * 1024L

        const val ACTION_START = "com.abacusmind.app.action.START_UPDATE"
        const val ACTION_PAUSE = "com.abacusmind.app.action.PAUSE_UPDATE"

        private const val EXTRA_TARGET_VERSION = "targetVersion"
        private const val EXTRA_APK_URL = "apkUrl"
        private const val EXTRA_EXPECTED_SHA = "expectedSha256"
        private const val EXTRA_EXPECTED_SIZE = "expectedSizeBytes"
        private const val EXTRA_CURRENT_VERSION = "currentVersionCode"

        private val TRUSTED_HOSTS = setOf(
            "github.com",
            "objects.githubusercontent.com",
            "release-assets.githubusercontent.com",
            "github-releases.githubusercontent.com",
        )

        private val REJECTED_CONTENT_TYPES = listOf(
            "text/html",
            "text/plain",
            "application/json",
            "application/xml",
            "text/xml",
        )

        private val mainHandler = Handler(Looper.getMainLooper())
        @Volatile
        private var eventListener: ((Map<String, Any?>) -> Unit)? = null

        private val activeGeneration = AtomicInteger(0)
        private val workerRunning = AtomicBoolean(false)
        @Volatile
        private var activeTaskKey: String = ""
        @Volatile
        private var pauseRequested = false
        @Volatile
        private var activeConnection: HttpURLConnection? = null
        private val activeConnections = java.util.Collections.synchronizedSet(mutableSetOf<HttpURLConnection>())

        private fun cancelAllConnections() {
            try {
                activeConnection?.disconnect()
            } catch (_: Exception) {
            }
            val copy = synchronized(activeConnections) { activeConnections.toList() }
            for (c in copy) {
                try {
                    c.disconnect()
                } catch (_: Exception) {
                }
            }
            activeConnections.clear()
        }

        private fun computeDiskDownloadedBytes(context: Context, targetVersion: Int): Long {
            if (targetVersion <= 0) return 0L
            return try {
                val dir = ApkVerifier.updatesDir(context)
                var segSum = 0L
                var anySeg = false
                for (i in 0 until SEG_COUNT) {
                    val seg = File(dir, "update_v$targetVersion.seg$i")
                    if (seg.exists()) {
                        anySeg = true
                        segSum += seg.length()
                    }
                }
                if (anySeg) return segSum
                val part = File(dir, "update_v$targetVersion.apk.part")
                if (part.exists()) part.length() else 0L
            } catch (_: Exception) {
                0L
            }
        }

        private fun taskKey(targetVersion: Int, apkUrl: String, expectedSha: String): String {
            return "$targetVersion|${apkUrl.trim()}|${expectedSha.trim().lowercase(Locale.US)}"
        }

        fun setEventListener(listener: ((Map<String, Any?>) -> Unit)?) {
            eventListener = listener
        }

        fun isTrustedUrl(rawUrl: String): Boolean {
            return try {
                val url = URL(rawUrl.trim())
                url.protocol.equals("https", ignoreCase = true) &&
                    TRUSTED_HOSTS.contains(url.host.lowercase(Locale.US))
            } catch (_: Exception) {
                false
            }
        }

        private fun prefs(context: Context) =
            context.applicationContext.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

        fun getPersistedState(context: Context): Map<String, Any?> {
            val p = prefs(context)
            val targetVersion = p.getInt("targetVersion", 0)
            val apkUrl = p.getString("apkUrl", "") ?: ""
            val expectedSha = p.getString("expectedSha256", "") ?: ""
            var phase = p.getString("phase", "idle") ?: "idle"
            var downloadedBytes = p.getLong("downloadedBytes", 0L)
            var totalBytes = p.getLong("totalBytes", 0L)
            val errorCode = p.getString("errorCode", null)
            var filePath = p.getString("filePath", null)
            val verifiedSha = p.getString("verifiedSha256", null)
            var bytesPerSecond = p.getFloat("bytesPerSecond", 0f).toDouble()

            if (targetVersion > 0) {
                val dir = ApkVerifier.updatesDir(context)
                val finalFile = File(dir, "update_v$targetVersion.apk")
                val savedSize = p.getLong("verifiedFileSize", 0L)
                val savedMtime = p.getLong("verifiedLastModified", 0L)
                if (finalFile.exists() &&
                    !verifiedSha.isNullOrEmpty() &&
                    savedSize == finalFile.length() &&
                    savedMtime == finalFile.lastModified() &&
                    (expectedSha.isEmpty() || verifiedSha.equals(expectedSha, ignoreCase = true)) &&
                    ApkVerifier.hasZipMagicBytes(finalFile)
                ) {
                    phase = "readyToInstall"
                    filePath = finalFile.absolutePath
                    downloadedBytes = finalFile.length()
                    totalBytes = finalFile.length()
                    bytesPerSecond = 0.0
                } else if ((phase == "downloading" || phase == "probing") && !workerRunning.get()) {
                    // Process was killed or device restarted: recover exact on-disk progress!
                    val diskBytes = computeDiskDownloadedBytes(context, targetVersion)
                    phase = if (diskBytes > 0L) "paused" else "idle"
                    downloadedBytes = diskBytes
                    bytesPerSecond = 0.0
                }
            }

            return mapOf(
                "phase" to phase,
                "targetVersion" to targetVersion,
                "apkUrl" to apkUrl,
                "expectedSha256" to expectedSha.ifEmpty { null },
                "downloadedBytes" to downloadedBytes,
                "totalBytes" to totalBytes,
                "bytesPerSecond" to bytesPerSecond,
                "errorCode" to errorCode,
                "filePath" to filePath,
                "verifiedSha256" to verifiedSha,
            )
        }

        private fun saveState(
            context: Context,
            phase: String,
            targetVersion: Int,
            apkUrl: String,
            expectedSha256: String,
            expectedSizeBytes: Long,
            downloadedBytes: Long,
            totalBytes: Long,
            bytesPerSecond: Double,
            errorCode: String? = null,
            filePath: String? = null,
            verifiedSha256: String? = null,
            verifiedFileSize: Long = 0L,
            verifiedLastModified: Long = 0L,
            currentVersionCode: Long? = null,
        ) {
            val editor = prefs(context).edit()
                .putString("phase", phase)
                .putInt("targetVersion", targetVersion)
                .putString("apkUrl", apkUrl)
                .putString("expectedSha256", expectedSha256)
                .putLong("expectedSizeBytes", expectedSizeBytes)
                .putLong("downloadedBytes", downloadedBytes)
                .putLong("totalBytes", totalBytes)
                .putFloat("bytesPerSecond", bytesPerSecond.toFloat())
                .putString("errorCode", errorCode)
                .putString("filePath", filePath)
                .putString("verifiedSha256", verifiedSha256)
                .putLong("verifiedFileSize", verifiedFileSize)
                .putLong("verifiedLastModified", verifiedLastModified)
            if (currentVersionCode != null && currentVersionCode > 0L) {
                editor.putLong("currentVersionCode", currentVersionCode)
            }
            editor.apply()

            val snapshot: Map<String, Any?> = mapOf(
                "phase" to phase,
                "targetVersion" to targetVersion,
                "apkUrl" to apkUrl,
                "expectedSha256" to expectedSha256.ifEmpty { null },
                "downloadedBytes" to downloadedBytes,
                "totalBytes" to totalBytes,
                "bytesPerSecond" to bytesPerSecond,
                "errorCode" to errorCode,
                "filePath" to filePath,
                "verifiedSha256" to verifiedSha256,
            )
            emitSnapshot(snapshot)
        }

        private fun emitSnapshot(snapshot: Map<String, Any?>) {
            val cb = eventListener ?: return
            mainHandler.post {
                try {
                    cb(snapshot)
                } catch (_: Exception) {
                }
            }
        }

        fun startOrResume(
            context: Context,
            targetVersion: Int,
            apkUrl: String,
            expectedSha256: String?,
            expectedSizeBytes: Long?,
            currentVersionCode: Long,
        ) {
            val intent = Intent(context, ApkUpdateDownloadService::class.java).apply {
                action = ACTION_START
                putExtra(EXTRA_TARGET_VERSION, targetVersion)
                putExtra(EXTRA_APK_URL, apkUrl.trim())
                putExtra(EXTRA_EXPECTED_SHA, expectedSha256?.trim()?.lowercase(Locale.US) ?: "")
                putExtra(EXTRA_EXPECTED_SIZE, expectedSizeBytes ?: 0L)
                putExtra(EXTRA_CURRENT_VERSION, currentVersionCode)
            }
            ContextCompat.startForegroundService(context, intent)
        }

        fun pause(context: Context) {
            pauseRequested = true
            cancelAllConnections()
            val p = prefs(context)
            val phase = p.getString("phase", "idle") ?: "idle"
            if (phase == "downloading" || phase == "probing") {
                val tv = p.getInt("targetVersion", 0)
                val url = p.getString("apkUrl", "") ?: ""
                val sha = p.getString("expectedSha256", "") ?: ""
                val expSize = p.getLong("expectedSizeBytes", 0L)
                val dl = maxOf(p.getLong("downloadedBytes", 0L), computeDiskDownloadedBytes(context, tv))
                val total = p.getLong("totalBytes", 0L)
                saveState(
                    context = context,
                    phase = "paused",
                    targetVersion = tv,
                    apkUrl = url,
                    expectedSha256 = sha,
                    expectedSizeBytes = expSize,
                    downloadedBytes = dl,
                    totalBytes = total,
                    bytesPerSecond = 0.0,
                )
                try {
                    val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                    val pct = if (total > 0L) ((dl * 100L) / total).toInt().coerceIn(0, 100) else 0
                    nm?.notify(
                        NOTIFICATION_ID,
                        buildNotification(
                            context,
                            title = "تحديث Abacus Mind متوقف مؤقتاً",
                            body = "تم تحميل $pct% — افتح التطبيق للاستئناف",
                            progress = pct,
                            indeterminate = false,
                            ongoing = false,
                        ),
                    )
                } catch (_: Exception) {
                }
            }
            try {
                context.stopService(Intent(context, ApkUpdateDownloadService::class.java))
            } catch (_: Exception) {
            }
        }

        fun cleanupStaleFiles(context: Context, currentVersionCode: Long) {
            try {
                val dir = ApkVerifier.updatesDir(context)
                val regex = Regex("^update_v(\\d+)\\.")
                dir.listFiles()?.forEach { f ->
                    val match = regex.find(f.name) ?: return@forEach
                    val ver = match.groupValues[1].toLongOrNull() ?: return@forEach
                    if (ver <= currentVersionCode) {
                        f.delete()
                    }
                }
                val p = prefs(context)
                val savedVer = p.getInt("targetVersion", 0).toLong()
                if (savedVer in 1..currentVersionCode) {
                    p.edit().clear().apply()
                }
            } catch (_: Exception) {
            }
        }

        private fun ensureChannel(context: Context) {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                    ?: return
                if (nm.getNotificationChannel(CHANNEL_ID) == null) {
                    val channel = NotificationChannel(
                        CHANNEL_ID,
                        "تحديثات Abacus Mind",
                        NotificationManager.IMPORTANCE_LOW,
                    ).apply {
                        description = "حالة تحميل التحديثات في الخلفية"
                        setShowBadge(false)
                    }
                    nm.createNotificationChannel(channel)
                }
            }
        }

        private fun buildNotification(
            context: Context,
            title: String,
            body: String,
            progress: Int,
            indeterminate: Boolean,
            ongoing: Boolean,
        ): Notification {
            ensureChannel(context)
            val launchIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val piFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            val pendingIntent = PendingIntent.getActivity(context, 0, launchIntent, piFlags)

            val builder = NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(R.mipmap.ic_launcher)
                .setContentTitle(title)
                .setContentText(body)
                .setContentIntent(pendingIntent)
                .setOngoing(ongoing)
                .setOnlyAlertOnce(true)
                .setAutoCancel(!ongoing)
                .setPriority(NotificationCompat.PRIORITY_LOW)

            if (ongoing || progress in 1..99) {
                builder.setProgress(100, progress.coerceIn(0, 100), indeterminate)
            } else {
                builder.setProgress(0, 0, false)
            }
            return builder.build()
        }
    }

    private var workerThread: Thread? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onTaskRemoved(rootIntent: Intent?) {
        // Keep foreground download alive seamlessly when user swipes the app from Recents.
        if (BuildConfig.DEBUG) {
            Log.d(TAG, "onTaskRemoved — keeping active background update download running")
        }
        super.onTaskRemoved(rootIntent)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_PAUSE) {
            pause(applicationContext)
            stopSelfCleanly(removeNotification = false)
            return START_NOT_STICKY
        }

        val p = prefs(applicationContext)
        val targetVersion: Int
        val apkUrl: String
        val expectedSha: String
        val expectedSize: Long
        val currentVersionCode: Long

        if (intent == null) {
            // OS restarted the service after kill: auto-resume persisted active task.
            val savedPhase = p.getString("phase", "idle") ?: "idle"
            if (savedPhase != "downloading" && savedPhase != "probing") {
                stopSelfCleanly(removeNotification = true)
                return START_NOT_STICKY
            }
            targetVersion = p.getInt("targetVersion", 0)
            apkUrl = p.getString("apkUrl", "")?.trim().orEmpty()
            expectedSha = p.getString("expectedSha256", "")?.trim()?.lowercase(Locale.US).orEmpty()
            expectedSize = p.getLong("expectedSizeBytes", 0L)
            currentVersionCode = p.getLong("currentVersionCode", 1L)
        } else {
            targetVersion = intent.getIntExtra(EXTRA_TARGET_VERSION, 0)
            apkUrl = intent.getStringExtra(EXTRA_APK_URL)?.trim().orEmpty()
            expectedSha = intent.getStringExtra(EXTRA_EXPECTED_SHA)?.trim()?.lowercase(Locale.US).orEmpty()
            expectedSize = intent.getLongExtra(EXTRA_EXPECTED_SIZE, 0L)
            currentVersionCode = intent.getLongExtra(EXTRA_CURRENT_VERSION, 1L)
        }

        if (targetVersion <= 0 || !isTrustedUrl(apkUrl)) {
            saveState(
                context = applicationContext,
                phase = "error",
                targetVersion = targetVersion,
                apkUrl = apkUrl,
                expectedSha256 = expectedSha,
                expectedSizeBytes = expectedSize,
                downloadedBytes = 0L,
                totalBytes = expectedSize,
                bytesPerSecond = 0.0,
                errorCode = "untrusted_url",
            )
            stopSelfCleanly(removeNotification = true)
            return START_NOT_STICKY
        }

        val newKey = taskKey(targetVersion, apkUrl, expectedSha)

        // Singleton guard: ignore duplicate start for an actively running task.
        if (workerRunning.get() && activeTaskKey == newKey && !pauseRequested) {
            emitSnapshot(getPersistedState(applicationContext))
            return START_REDELIVER_INTENT
        }

        // Different task identity: cancel prior worker and clear mismatched files.
        if (activeTaskKey.isNotEmpty() && activeTaskKey != newKey) {
            pauseRequested = true
            cancelAllConnections()
            cleanupMismatchedTaskFiles(targetVersion)
        }

        pauseRequested = false
        activeTaskKey = newKey
        val gen = activeGeneration.incrementAndGet()

        val initialNotification = buildNotification(
            applicationContext,
            title = "جارٍ تجهيز تحديث Abacus Mind",
            body = "الاتصال الآمن بخادم التحديث...",
            progress = 0,
            indeterminate = true,
            ongoing = true,
        )
        startForegroundSafe(initialNotification)

        workerRunning.set(true)
        workerThread = Thread {
            try {
                runDownload(
                    gen = gen,
                    targetVersion = targetVersion,
                    apkUrl = apkUrl,
                    expectedSha = expectedSha,
                    expectedSize = expectedSize,
                    currentVersionCode = currentVersionCode,
                )
            } finally {
                if (activeGeneration.get() == gen) {
                    workerRunning.set(false)
                    activeConnection = null
                }
            }
        }.apply {
            name = "AbacusApkDownloader-$gen"
            start()
        }

        return START_REDELIVER_INTENT
    }

    private fun startForegroundSafe(notification: Notification) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                startForeground(
                    NOTIFICATION_ID,
                    notification,
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_DATA_SYNC,
                )
            } else {
                startForeground(NOTIFICATION_ID, notification)
            }
        } catch (e: Exception) {
            if (BuildConfig.DEBUG) Log.w(TAG, "startForeground error", e)
        }
    }

    private fun notifySafe(notification: Notification) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                ContextCompat.checkSelfPermission(this, Manifest.permission.POST_NOTIFICATIONS)
                != PackageManager.PERMISSION_GRANTED
            ) {
                return
            }
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            nm?.notify(NOTIFICATION_ID, notification)
        } catch (_: Exception) {
        }
    }

    private fun stopSelfCleanly(removeNotification: Boolean) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(if (removeNotification) STOP_FOREGROUND_REMOVE else STOP_FOREGROUND_DETACH)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(removeNotification)
            }
        } catch (_: Exception) {
        }
        stopSelf()
    }

    private fun cleanupMismatchedTaskFiles(keepTargetVersion: Int) {
        try {
            val dir = ApkVerifier.updatesDir(applicationContext)
            dir.listFiles()?.forEach { f ->
                if (f.name.startsWith("update_v") && !f.name.startsWith("update_v$keepTargetVersion.")) {
                    f.delete()
                }
            }
        } catch (_: Exception) {
        }
    }

    private fun runDownload(
        gen: Int,
        targetVersion: Int,
        apkUrl: String,
        expectedSha: String,
        expectedSize: Long,
        currentVersionCode: Long,
    ) {
        val ctx = applicationContext
        val dir = ApkVerifier.updatesDir(ctx)
        val partFile = File(dir, "update_v$targetVersion.apk.part")
        val finalFile = File(dir, "update_v$targetVersion.apk")

        fun isCancelled(): Boolean = pauseRequested || activeGeneration.get() != gen

        // Reuse already-verified intact APK immediately if present.
        if (finalFile.exists()) {
            val p = prefs(ctx)
            val savedSha = p.getString("verifiedSha256", null)
            val savedSize = p.getLong("verifiedFileSize", 0L)
            val savedMtime = p.getLong("verifiedLastModified", 0L)
            val fileLen = finalFile.length()
            val fileMtime = finalFile.lastModified()
            val cachedMatches = !savedSha.isNullOrEmpty() &&
                savedSize == fileLen &&
                savedMtime == fileMtime &&
                (expectedSha.isEmpty() || savedSha == expectedSha)

            if (cachedMatches && ApkVerifier.hasZipMagicBytes(finalFile)) {
                finishReady(
                    targetVersion = targetVersion,
                    apkUrl = apkUrl,
                    expectedSha = expectedSha,
                    expectedSize = expectedSize,
                    finalFile = finalFile,
                    verifiedSha = savedSha,
                )
                return
            }

            saveState(
                context = ctx,
                phase = "verifying",
                targetVersion = targetVersion,
                apkUrl = apkUrl,
                expectedSha256 = expectedSha,
                expectedSizeBytes = expectedSize,
                downloadedBytes = fileLen,
                totalBytes = maxOf(expectedSize, fileLen),
                bytesPerSecond = 0.0,
            )
            val check = ApkVerifier.verifyDownloadedApk(ctx, finalFile.absolutePath, expectedSha, currentVersionCode)
            if (check["valid"] == true) {
                finishReady(
                    targetVersion = targetVersion,
                    apkUrl = apkUrl,
                    expectedSha = expectedSha,
                    expectedSize = expectedSize,
                    finalFile = finalFile,
                    verifiedSha = (check["actualSha256"] as? String).orEmpty(),
                )
                return
            }
            // Invalid existing file was deleted by ApkVerifier; proceed to fresh download.
        }

        // Validate existing partial file before attempting resume.
        var existingOffset = 0L
        if (partFile.exists()) {
            val len = partFile.length()
            val oversized = expectedSize > 0L && len > expectedSize
            val badMagic = len >= 2L && !ApkVerifier.hasZipMagicBytes(partFile)
            if (oversized || badMagic) {
                partFile.delete()
                existingOffset = 0L
            } else {
                existingOffset = len
            }
        }

        saveState(
            context = ctx,
            phase = "probing",
            targetVersion = targetVersion,
            apkUrl = apkUrl,
            expectedSha256 = expectedSha,
            expectedSizeBytes = expectedSize,
            downloadedBytes = maxOf(existingOffset, computeDiskDownloadedBytes(ctx, targetVersion)),
            totalBytes = expectedSize,
            bytesPerSecond = 0.0,
            currentVersionCode = currentVersionCode,
        )

        // Try corruption-proof 3-segment isolated-file parallel download for APKs >= 4 MB
        // when no large single-stream .part file is already in progress.
        val hasExistingSinglePart = partFile.exists() && partFile.length() > 0L
        if (!hasExistingSinglePart) {
            val segOutcome = trySegmentedDownload(
                gen = gen,
                targetVersion = targetVersion,
                apkUrl = apkUrl,
                expectedSha = expectedSha,
                expectedSize = expectedSize,
                currentVersionCode = currentVersionCode,
                dir = dir,
                partFile = partFile,
            )
            if (segOutcome == "done" || segOutcome == "paused" || segOutcome == "failed") {
                return
            }
            // "fallback" -> seamlessly fall through to single-stream 206 resume.
        }

        var conn: HttpURLConnection? = null
        var raf: RandomAccessFile? = null
        var retryFromZeroUsed = false

        try {
            while (true) {
                if (isCancelled()) {
                    persistPaused(targetVersion, apkUrl, expectedSha, expectedSize, existingOffset, expectedSize)
                    return
                }

                // Always resolve redirects starting from the canonical GitHub Releases URL.
                val resolved = openTrustedConnection(apkUrl, existingOffset)
                if (resolved == null) {
                    if (isCancelled()) {
                        persistPaused(targetVersion, apkUrl, expectedSha, expectedSize, existingOffset, expectedSize)
                        return
                    }
                    failTask(targetVersion, apkUrl, expectedSha, expectedSize, existingOffset, expectedSize, "network_error")
                    return
                }

                conn = resolved
                activeConnection = resolved
                val code = resolved.responseCode

                if (code == 416 && expectedSize > 0L && existingOffset == expectedSize) {
                    resolved.disconnect()
                    activeConnection = null
                    break
                }
                if (code == 416 && !retryFromZeroUsed) {
                    resolved.disconnect()
                    activeConnection = null
                    partFile.delete()
                    existingOffset = 0L
                    retryFromZeroUsed = true
                    continue
                }
                if (code != HttpURLConnection.HTTP_OK && code != HttpURLConnection.HTTP_PARTIAL) {
                    resolved.disconnect()
                    activeConnection = null
                    failTask(targetVersion, apkUrl, expectedSha, expectedSize, existingOffset, expectedSize, "network_error")
                    return
                }

                // Validate Content-Type early to reject HTML error/login pages immediately.
                val contentType = resolved.contentType?.lowercase(Locale.US).orEmpty()
                if (REJECTED_CONTENT_TYPES.any { contentType.contains(it) }) {
                    resolved.disconnect()
                    activeConnection = null
                    if (existingOffset == 0L) partFile.delete()
                    failTask(targetVersion, apkUrl, expectedSha, expectedSize, 0L, expectedSize, "invalid_server_file")
                    return
                }

                val contentRange = resolved.getHeaderField("Content-Range")
                var writeOffset = 0L
                var totalBytes = expectedSize

                if (code == HttpURLConnection.HTTP_PARTIAL && existingOffset > 0L) {
                    val rangeOk = contentRange != null &&
                        contentRange.lowercase(Locale.US).startsWith("bytes $existingOffset-")
                    if (!rangeOk) {
                        resolved.disconnect()
                        activeConnection = null
                        if (!retryFromZeroUsed) {
                            partFile.delete()
                            existingOffset = 0L
                            retryFromZeroUsed = true
                            continue
                        }
                        failTask(targetVersion, apkUrl, expectedSha, expectedSize, 0L, expectedSize, "network_error")
                        return
                    }
                    writeOffset = existingOffset
                    val slashIdx = contentRange.lastIndexOf('/')
                    if (slashIdx != -1) {
                        val parsedTotal = contentRange.substring(slashIdx + 1).trim().toLongOrNull()
                        if (parsedTotal != null && parsedTotal > 0L) {
                            totalBytes = if (expectedSize > 0L) expectedSize else parsedTotal
                        }
                    }
                } else {
                    // Server returned 200 OK (ignored Range or fresh download).
                    // MUST reset offset and truncate file to 0 before writing byte 0.
                    writeOffset = 0L
                    val contentLen = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                        resolved.contentLengthLong
                    } else {
                        resolved.contentLength.toLong()
                    }
                    if (contentLen > 0L) {
                        totalBytes = if (expectedSize > 0L) expectedSize else contentLen
                    }
                }

                // Storage space guard before writing.
                val remaining = if (totalBytes > 0L) (totalBytes - writeOffset).coerceAtLeast(0L) else 0L
                val usable = dir.usableSpace
                if (usable > 0L && remaining > 0L && remaining + STORAGE_SAFETY_MARGIN_BYTES > usable) {
                    resolved.disconnect()
                    activeConnection = null
                    failTask(targetVersion, apkUrl, expectedSha, expectedSize, writeOffset, totalBytes, "low_storage")
                    return
                }

                // Open with "rw" (never truncates by default on Linux/Android).
                val fileRaf = RandomAccessFile(partFile, "rw")
                raf = fileRaf
                if (writeOffset == 0L) {
                    fileRaf.setLength(0L)
                    fileRaf.seek(0L)
                } else {
                    fileRaf.seek(writeOffset)
                }

                var downloaded = writeOffset
                var checkedMagic = writeOffset >= 2L
                var firstByte = if (writeOffset == 1L && partFile.length() >= 1L) {
                    fileRaf.seek(0L)
                    val b = fileRaf.read()
                    fileRaf.seek(writeOffset)
                    b
                } else {
                    -1
                }

                var lastUiAt = 0L
                var lastSpeedAt = System.currentTimeMillis()
                var lastSpeedBytes = downloaded
                var speedBps = 0.0

                saveState(
                    context = ctx,
                    phase = "downloading",
                    targetVersion = targetVersion,
                    apkUrl = apkUrl,
                    expectedSha256 = expectedSha,
                    expectedSizeBytes = expectedSize,
                    downloadedBytes = downloaded,
                    totalBytes = totalBytes,
                    bytesPerSecond = 0.0,
                )

                val buf = ByteArray(32 * 1024)
                val input = resolved.inputStream
                while (true) {
                    if (isCancelled()) {
                        fileRaf.fd.sync()
                        fileRaf.close()
                        raf = null
                        resolved.disconnect()
                        activeConnection = null
                        persistPaused(targetVersion, apkUrl, expectedSha, expectedSize, downloaded, totalBytes)
                        return
                    }
                    val n = input.read(buf)
                    if (n <= 0) break

                    // Early ZIP/APK magic-byte check on first 2 bytes at offset 0.
                    if (!checkedMagic) {
                        if (downloaded == 0L && n >= 2) {
                            if (buf[0].toInt() and 0xFF != 0x50 || buf[1].toInt() and 0xFF != 0x4B) {
                                fileRaf.close()
                                raf = null
                                partFile.delete()
                                resolved.disconnect()
                                activeConnection = null
                                failTask(targetVersion, apkUrl, expectedSha, expectedSize, 0L, totalBytes, "invalid_server_file")
                                return
                            }
                            checkedMagic = true
                        } else if (downloaded == 0L && n == 1) {
                            firstByte = buf[0].toInt() and 0xFF
                        } else if (downloaded == 1L && n >= 1) {
                            val secondByte = buf[0].toInt() and 0xFF
                            if (firstByte != 0x50 || secondByte != 0x4B) {
                                fileRaf.close()
                                raf = null
                                partFile.delete()
                                resolved.disconnect()
                                activeConnection = null
                                failTask(targetVersion, apkUrl, expectedSha, expectedSize, 0L, totalBytes, "invalid_server_file")
                                return
                            }
                            checkedMagic = true
                        }
                    }

                    fileRaf.write(buf, 0, n)
                    downloaded += n

                    val now = System.currentTimeMillis()
                    val dt = now - lastSpeedAt
                    if (dt >= 350L) {
                        val inst = ((downloaded - lastSpeedBytes) * 1000.0) / dt.toDouble()
                        speedBps = if (speedBps <= 0.0) inst else (speedBps * 0.65 + inst * 0.35)
                        lastSpeedAt = now
                        lastSpeedBytes = downloaded
                    }
                    if (now - lastUiAt >= 280L) {
                        lastUiAt = now
                        saveState(
                            context = ctx,
                            phase = "downloading",
                            targetVersion = targetVersion,
                            apkUrl = apkUrl,
                            expectedSha256 = expectedSha,
                            expectedSizeBytes = expectedSize,
                            downloadedBytes = downloaded,
                            totalBytes = totalBytes,
                            bytesPerSecond = speedBps,
                        )
                        val pct = if (totalBytes > 0L) ((downloaded * 100L) / totalBytes).toInt().coerceIn(0, 100) else 0
                        val doneMb = "%.1f".format(Locale.US, downloaded / (1024.0 * 1024.0))
                        val totalMb = if (totalBytes > 0L) " / %.1f MB".format(Locale.US, totalBytes / (1024.0 * 1024.0)) else " MB"
                        notifySafe(
                            buildNotification(
                                ctx,
                                title = "جارٍ تحميل تحديث Abacus Mind ($pct%)",
                                body = "$doneMb$totalMb",
                                progress = pct,
                                indeterminate = totalBytes <= 0L,
                                ongoing = true,
                            ),
                        )
                    }
                }

                fileRaf.fd.sync()
                fileRaf.close()
                raf = null
                resolved.disconnect()
                activeConnection = null
                existingOffset = downloaded
                break
            }

            if (isCancelled()) {
                persistPaused(targetVersion, apkUrl, expectedSha, expectedSize, existingOffset, expectedSize)
                return
            }

            val finalLen = if (partFile.exists()) partFile.length() else 0L
            if (expectedSize > 0L && finalLen != expectedSize) {
                failTask(targetVersion, apkUrl, expectedSha, expectedSize, finalLen, expectedSize, "incomplete_download")
                return
            }

            if (finalFile.exists()) finalFile.delete()
            if (!partFile.renameTo(finalFile)) {
                partFile.copyTo(finalFile, overwrite = true)
                partFile.delete()
            }

            // Streamed SHA-256 + package/anti-downgrade/cert verification right in service.
            saveState(
                context = ctx,
                phase = "verifying",
                targetVersion = targetVersion,
                apkUrl = apkUrl,
                expectedSha256 = expectedSha,
                expectedSizeBytes = expectedSize,
                downloadedBytes = finalLen,
                totalBytes = maxOf(expectedSize, finalLen),
                bytesPerSecond = 0.0,
            )
            notifySafe(
                buildNotification(
                    ctx,
                    title = "جارٍ التحقق من سلامة التحديث...",
                    body = "التأكد من البصمة الأمنية والتوقيع الرسمي",
                    progress = 100,
                    indeterminate = true,
                    ongoing = true,
                ),
            )

            val verify = ApkVerifier.verifyDownloadedApk(ctx, finalFile.absolutePath, expectedSha, currentVersionCode)
            if (verify["valid"] != true) {
                val reason = (verify["reason"] as? String) ?: "sha256_mismatch"
                if (ApkVerifier.isConfirmedIntegrityFailure(reason) && finalFile.exists()) {
                    finalFile.delete()
                }
                failTask(targetVersion, apkUrl, expectedSha, expectedSize, 0L, expectedSize, reason)
                return
            }

            finishReady(
                targetVersion = targetVersion,
                apkUrl = apkUrl,
                expectedSha = expectedSha,
                expectedSize = expectedSize,
                finalFile = finalFile,
                verifiedSha = (verify["actualSha256"] as? String).orEmpty(),
            )
        } catch (e: IOException) {
            try {
                raf?.fd?.sync()
            } catch (_: Exception) {
            }
            val savedLen = if (partFile.exists()) partFile.length() else existingOffset
            if (isCancelled()) {
                persistPaused(targetVersion, apkUrl, expectedSha, expectedSize, savedLen, expectedSize)
            } else {
                val msg = e.message?.lowercase(Locale.US).orEmpty()
                val code = if (msg.contains("enospc") || msg.contains("no space")) {
                    "low_storage"
                } else {
                    "network_error"
                }
                failTask(targetVersion, apkUrl, expectedSha, expectedSize, savedLen, expectedSize, code)
            }
        } catch (_: Exception) {
            val savedLen = if (partFile.exists()) partFile.length() else existingOffset
            if (isCancelled()) {
                persistPaused(targetVersion, apkUrl, expectedSha, expectedSize, savedLen, expectedSize)
            } else {
                failTask(targetVersion, apkUrl, expectedSha, expectedSize, savedLen, expectedSize, "network_error")
            }
        } finally {
            try {
                raf?.close()
            } catch (_: Exception) {
            }
            try {
                conn?.disconnect()
            } catch (_: Exception) {
            }
            activeConnection = null
        }
    }

    /**
     * Downloads an APK in [SEG_COUNT] isolated files (`update_vN.seg0..2`) using
     * non-truncating `RandomAccessFile("rw")` and merges them sequentially ONLY
     * after every segment reaches its exact expected length.
     *
     * Returns `"done"`, `"paused"`, `"failed"`, or `"fallback"` (when server/CDN
     * rejects concurrent range requests).
     */
    private fun trySegmentedDownload(
        gen: Int,
        targetVersion: Int,
        apkUrl: String,
        expectedSha: String,
        expectedSize: Long,
        currentVersionCode: Long,
        dir: File,
        partFile: File,
    ): String {
        val ctx = applicationContext
        fun isCancelled(): Boolean = pauseRequested || activeGeneration.get() != gen

        // Probe total size & HTTP 206 range support via bytes=0-0.
        val probeTotal: Long = try {
            val probe = openTrustedConnectionRange(apkUrl, 0L, 0L) ?: return "fallback"
            activeConnections.add(probe)
            try {
                val code = probe.responseCode
                val ct = probe.contentType?.lowercase(Locale.US).orEmpty()
                if (REJECTED_CONTENT_TYPES.any { ct.contains(it) }) {
                    failTask(targetVersion, apkUrl, expectedSha, expectedSize, 0L, expectedSize, "invalid_server_file")
                    return "failed"
                }
                if (code != HttpURLConnection.HTTP_PARTIAL) return "fallback"
                val cr = probe.getHeaderField("Content-Range") ?: return "fallback"
                val slash = cr.lastIndexOf('/')
                if (slash == -1) return "fallback"
                val parsed = cr.substring(slash + 1).trim().toLongOrNull() ?: return "fallback"
                parsed
            } finally {
                activeConnections.remove(probe)
                probe.disconnect()
            }
        } catch (_: Exception) {
            return if (isCancelled()) "paused" else "fallback"
        }

        val totalBytes = if (expectedSize > 0L) expectedSize else probeTotal
        if (totalBytes < MIN_SEGMENTED_SIZE_BYTES || (expectedSize > 0L && probeTotal != expectedSize)) {
            return "fallback"
        }

        val usable = dir.usableSpace
        val segFiles = Array(SEG_COUNT) { i -> File(dir, "update_v$targetVersion.seg$i") }
        val baseSegSize = totalBytes / SEG_COUNT
        val segStarts = LongArray(SEG_COUNT) { i -> i * baseSegSize }
        val segEnds = LongArray(SEG_COUNT) { i ->
            if (i == SEG_COUNT - 1) totalBytes - 1L else (i + 1) * baseSegSize - 1L
        }
        val segExpected = LongArray(SEG_COUNT) { i -> segEnds[i] - segStarts[i] + 1L }

        var initialSum = 0L
        for (i in 0 until SEG_COUNT) {
            val f = segFiles[i]
            if (f.exists()) {
                val len = f.length()
                val badMagic = i == 0 && len >= 2L && !ApkVerifier.hasZipMagicBytes(f)
                if (len > segExpected[i] || badMagic) {
                    f.delete()
                } else {
                    initialSum += len
                }
            }
        }

        val remaining = (totalBytes - initialSum).coerceAtLeast(0L)
        if (usable > 0L && remaining > 0L && remaining + STORAGE_SAFETY_MARGIN_BYTES > usable) {
            failTask(targetVersion, apkUrl, expectedSha, expectedSize, initialSum, totalBytes, "low_storage")
            return "failed"
        }

        val totalDownloaded = AtomicLong(initialSum)
        val fallbackNeeded = AtomicBoolean(false)
        val fatalError = AtomicReference<String?>(null)
        val latch = CountDownLatch(SEG_COUNT)
        val uiLock = Any()
        var lastUiAt = 0L
        var lastSpeedAt = System.currentTimeMillis()
        var lastSpeedBytes = initialSum
        var speedBps = 0.0

        fun reportProgress(force: Boolean = false) {
            val now = System.currentTimeMillis()
            synchronized(uiLock) {
                val dl = totalDownloaded.get()
                val dt = now - lastSpeedAt
                if (dt >= 350L) {
                    val inst = ((dl - lastSpeedBytes) * 1000.0) / dt.toDouble()
                    speedBps = if (speedBps <= 0.0) inst else (speedBps * 0.65 + inst * 0.35)
                    lastSpeedAt = now
                    lastSpeedBytes = dl
                }
                if (!force && now - lastUiAt < 280L) return
                lastUiAt = now
                saveState(
                    context = ctx,
                    phase = "downloading",
                    targetVersion = targetVersion,
                    apkUrl = apkUrl,
                    expectedSha256 = expectedSha,
                    expectedSizeBytes = expectedSize,
                    downloadedBytes = dl,
                    totalBytes = totalBytes,
                    bytesPerSecond = speedBps,
                    currentVersionCode = currentVersionCode,
                )
                val pct = ((dl * 100L) / totalBytes).toInt().coerceIn(0, 100)
                val doneMb = "%.1f".format(Locale.US, dl / (1024.0 * 1024.0))
                val totalMb = "%.1f".format(Locale.US, totalBytes / (1024.0 * 1024.0))
                notifySafe(
                    buildNotification(
                        ctx,
                        title = "جارٍ تحميل تحديث Abacus Mind ($pct%)",
                        body = "$doneMb / $totalMb MB",
                        progress = pct,
                        indeterminate = false,
                        ongoing = true,
                    ),
                )
            }
        }

        reportProgress(force = true)

        for (i in 0 until SEG_COUNT) {
            Thread({
                var segConn: HttpURLConnection? = null
                var segRaf: RandomAccessFile? = null
                try {
                    val file = segFiles[i]
                    var done = if (file.exists()) file.length() else 0L
                    if (done >= segExpected[i]) return@Thread

                    val rangeStart = segStarts[i] + done
                    val rangeEnd = segEnds[i]
                    val conn = openTrustedConnectionRange(apkUrl, rangeStart, rangeEnd)
                        ?: run {
                            fallbackNeeded.set(true)
                            return@Thread
                        }
                    segConn = conn
                    activeConnections.add(conn)
                    val code = conn.responseCode
                    if (code != HttpURLConnection.HTTP_PARTIAL) {
                        fallbackNeeded.set(true)
                        return@Thread
                    }
                    val ct = conn.contentType?.lowercase(Locale.US).orEmpty()
                    if (REJECTED_CONTENT_TYPES.any { ct.contains(it) }) {
                        fatalError.compareAndSet(null, "invalid_server_file")
                        return@Thread
                    }
                    val cr = conn.getHeaderField("Content-Range")?.lowercase(Locale.US).orEmpty()
                    if (!cr.startsWith("bytes $rangeStart-")) {
                        fallbackNeeded.set(true)
                        return@Thread
                    }

                    val localRaf = RandomAccessFile(file, "rw")
                    segRaf = localRaf
                    localRaf.seek(done)
                    val buf = ByteArray(32 * 1024)
                    val input = conn.inputStream
                    var checkedMagic = i != 0 || done >= 2L
                    var firstByte = if (i == 0 && done == 1L) {
                        localRaf.seek(0L)
                        val b = localRaf.read()
                        localRaf.seek(done)
                        b
                    } else -1

                    while (done < segExpected[i]) {
                        if (isCancelled() || fallbackNeeded.get() || fatalError.get() != null) {
                            break
                        }
                        val n = input.read(buf, 0, minOf(buf.size.toLong(), segExpected[i] - done).toInt())
                        if (n <= 0) break

                        if (!checkedMagic) {
                            if (done == 0L && n >= 2) {
                                if ((buf[0].toInt() and 0xFF) != 0x50 || (buf[1].toInt() and 0xFF) != 0x4B) {
                                    fatalError.compareAndSet(null, "invalid_server_file")
                                    break
                                }
                                checkedMagic = true
                            } else if (done == 0L && n == 1) {
                                firstByte = buf[0].toInt() and 0xFF
                            } else if (done == 1L) {
                                if (firstByte != 0x50 || (buf[0].toInt() and 0xFF) != 0x4B) {
                                    fatalError.compareAndSet(null, "invalid_server_file")
                                    break
                                }
                                checkedMagic = true
                            }
                        }

                        localRaf.write(buf, 0, n)
                        done += n
                        totalDownloaded.addAndGet(n.toLong())
                        reportProgress(force = false)
                    }
                    localRaf.fd.sync()
                } catch (_: Exception) {
                    if (!isCancelled()) {
                        fallbackNeeded.set(true)
                    }
                } finally {
                    try {
                        segRaf?.close()
                    } catch (_: Exception) {
                    }
                    segConn?.let {
                        activeConnections.remove(it)
                        try {
                            it.disconnect()
                        } catch (_: Exception) {
                        }
                    }
                    latch.countDown()
                }
            }, "AbacusApkSeg-$gen-$i").start()
        }

        try {
            latch.await()
        } catch (_: InterruptedException) {
            return "paused"
        }

        if (isCancelled()) {
            persistPaused(targetVersion, apkUrl, expectedSha, expectedSize, totalDownloaded.get(), totalBytes)
            return "paused"
        }

        val fatal = fatalError.get()
        if (fatal != null) {
            segFiles.forEach { if (it.exists()) it.delete() }
            failTask(targetVersion, apkUrl, expectedSha, expectedSize, 0L, totalBytes, fatal)
            return "failed"
        }

        if (fallbackNeeded.get()) {
            val allComplete = segFiles.indices.all { segFiles[it].exists() && segFiles[it].length() == segExpected[it] }
            if (!allComplete) {
                // Keep saved segment progress if any segment errored due to transient drop;
                // fall back to single-stream only if segments are empty.
                val diskBytes = segFiles.sumOf { if (it.exists()) it.length() else 0L }
                if (diskBytes == 0L) return "fallback"
                failTask(targetVersion, apkUrl, expectedSha, expectedSize, diskBytes, totalBytes, "network_error")
                return "failed"
            }
        }

        // Verify exact length of every isolated segment before sequential merge.
        for (i in 0 until SEG_COUNT) {
            if (!segFiles[i].exists() || segFiles[i].length() != segExpected[i]) {
                val diskBytes = segFiles.sumOf { if (it.exists()) it.length() else 0L }
                failTask(targetVersion, apkUrl, expectedSha, expectedSize, diskBytes, totalBytes, "network_error")
                return "failed"
            }
        }

        // Sequential merge into partFile -> rename -> full SHA-256 & cert check.
        try {
            if (partFile.exists()) partFile.delete()
            val mergeBuf = ByteArray(64 * 1024)
            RandomAccessFile(partFile, "rw").use { out ->
                out.setLength(0L)
                for (seg in segFiles) {
                    FileInputStream(seg).use { fis ->
                        var n = fis.read(mergeBuf)
                        while (n > 0) {
                            out.write(mergeBuf, 0, n)
                            n = fis.read(mergeBuf)
                        }
                    }
                }
                out.fd.sync()
            }
            segFiles.forEach { if (it.exists()) it.delete() }
        } catch (_: Exception) {
            failTask(targetVersion, apkUrl, expectedSha, expectedSize, totalDownloaded.get(), totalBytes, "low_storage")
            return "failed"
        }

        if (partFile.length() != totalBytes) {
            partFile.delete()
            failTask(targetVersion, apkUrl, expectedSha, expectedSize, 0L, totalBytes, "incomplete_download")
            return "failed"
        }

        val finalFile = File(dir, "update_v$targetVersion.apk")
        if (finalFile.exists()) finalFile.delete()
        if (!partFile.renameTo(finalFile)) {
            partFile.copyTo(finalFile, overwrite = true)
            partFile.delete()
        }

        saveState(
            context = ctx,
            phase = "verifying",
            targetVersion = targetVersion,
            apkUrl = apkUrl,
            expectedSha256 = expectedSha,
            expectedSizeBytes = expectedSize,
            downloadedBytes = totalBytes,
            totalBytes = totalBytes,
            bytesPerSecond = 0.0,
            currentVersionCode = currentVersionCode,
        )
        notifySafe(
            buildNotification(
                ctx,
                title = "جارٍ التحقق من سلامة التحديث...",
                body = "التأكد من البصمة الأمنية والتوقيع الرسمي",
                progress = 100,
                indeterminate = true,
                ongoing = true,
            ),
        )

        val verify = ApkVerifier.verifyDownloadedApk(ctx, finalFile.absolutePath, expectedSha, currentVersionCode)
        if (verify["valid"] != true) {
            val reason = (verify["reason"] as? String) ?: "sha256_mismatch"
            if (ApkVerifier.isConfirmedIntegrityFailure(reason) && finalFile.exists()) {
                finalFile.delete()
            }
            failTask(targetVersion, apkUrl, expectedSha, expectedSize, 0L, totalBytes, reason)
            return "failed"
        }

        finishReady(
            targetVersion = targetVersion,
            apkUrl = apkUrl,
            expectedSha = expectedSha,
            expectedSize = expectedSize,
            finalFile = finalFile,
            verifiedSha = (verify["actualSha256"] as? String).orEmpty(),
        )
        return "done"
    }

    private fun openTrustedConnection(canonicalUrl: String, rangeStart: Long): HttpURLConnection? =
        openTrustedConnectionRange(canonicalUrl, rangeStart, -1L)

    private fun openTrustedConnectionRange(
        canonicalUrl: String,
        rangeStart: Long,
        rangeEnd: Long,
    ): HttpURLConnection? {
        var current = canonicalUrl.trim()
        for (hop in 0 until MAX_REDIRECTS) {
            if (!isTrustedUrl(current)) {
                if (BuildConfig.DEBUG) Log.e(TAG, "Blocked untrusted redirect host: $current")
                return null
            }
            val conn = (URL(current).openConnection() as HttpURLConnection).apply {
                instanceFollowRedirects = false
                connectTimeout = 15_000
                readTimeout = 25_000
                requestMethod = "GET"
                setRequestProperty("Accept", "application/vnd.android.package-archive, application/octet-stream, */*")
                setRequestProperty("Accept-Encoding", "identity")
                if (rangeStart >= 0L && rangeEnd >= rangeStart) {
                    setRequestProperty("Range", "bytes=$rangeStart-$rangeEnd")
                } else if (rangeStart > 0L) {
                    setRequestProperty("Range", "bytes=$rangeStart-")
                }
            }
            val code = try {
                conn.responseCode
            } catch (e: Exception) {
                conn.disconnect()
                throw e
            }
            if (code == 301 || code == 302 || code == 303 || code == 307 || code == 308) {
                val loc = conn.getHeaderField("Location")
                conn.disconnect()
                if (loc.isNullOrBlank()) return null
                current = URL(URL(current), loc).toString()
                continue
            }
            return conn
        }
        return null
    }

    private fun persistPaused(
        targetVersion: Int,
        apkUrl: String,
        expectedSha: String,
        expectedSize: Long,
        downloaded: Long,
        total: Long,
    ) {
        saveState(
            context = applicationContext,
            phase = "paused",
            targetVersion = targetVersion,
            apkUrl = apkUrl,
            expectedSha256 = expectedSha,
            expectedSizeBytes = expectedSize,
            downloadedBytes = downloaded,
            totalBytes = total,
            bytesPerSecond = 0.0,
        )
        val pct = if (total > 0L) ((downloaded * 100L) / total).toInt().coerceIn(0, 100) else 0
        notifySafe(
            buildNotification(
                applicationContext,
                title = "تحديث Abacus Mind متوقف مؤقتاً",
                body = "تم تحميل $pct% — افتح التطبيق للاستئناف",
                progress = pct,
                indeterminate = false,
                ongoing = false,
            ),
        )
        stopSelfCleanly(removeNotification = false)
    }

    private fun finishReady(
        targetVersion: Int,
        apkUrl: String,
        expectedSha: String,
        expectedSize: Long,
        finalFile: File,
        verifiedSha: String,
    ) {
        val len = finalFile.length()
        saveState(
            context = applicationContext,
            phase = "readyToInstall",
            targetVersion = targetVersion,
            apkUrl = apkUrl,
            expectedSha256 = expectedSha,
            expectedSizeBytes = expectedSize,
            downloadedBytes = len,
            totalBytes = len,
            bytesPerSecond = 0.0,
            filePath = finalFile.absolutePath,
            verifiedSha256 = verifiedSha.ifEmpty { expectedSha },
            verifiedFileSize = len,
            verifiedLastModified = finalFile.lastModified(),
        )
        notifySafe(
            buildNotification(
                applicationContext,
                title = "تم تحميل التحديث — اضغط للتثبيت",
                body = "تم التحقق من سلامة الملف والتوقيع الرسمي بنجاح",
                progress = 0,
                indeterminate = false,
                ongoing = false,
            ),
        )
        stopSelfCleanly(removeNotification = false)
    }

    private fun failTask(
        targetVersion: Int,
        apkUrl: String,
        expectedSha: String,
        expectedSize: Long,
        downloaded: Long,
        total: Long,
        errorCode: String,
    ) {
        saveState(
            context = applicationContext,
            phase = "error",
            targetVersion = targetVersion,
            apkUrl = apkUrl,
            expectedSha256 = expectedSha,
            expectedSizeBytes = expectedSize,
            downloadedBytes = downloaded,
            totalBytes = total,
            bytesPerSecond = 0.0,
            errorCode = errorCode,
        )
        val body = when (errorCode) {
            "sha256_mismatch" -> "فشل التحقق من بصمة الملف — افتح التطبيق لإعادة المحاولة"
            "invalid_server_file" -> "الملف المستلم من الخادم غير صالح"
            "low_storage" -> "مساحة التخزين غير كافية"
            else -> "انقطع التحميل — افتح التطبيق للاستئناف"
        }
        notifySafe(
            buildNotification(
                applicationContext,
                title = "تعذّر إكمال تحديث Abacus Mind",
                body = body,
                progress = 0,
                indeterminate = false,
                ongoing = false,
            ),
        )
        stopSelfCleanly(removeNotification = false)
    }

    override fun onDestroy() {
        cancelAllConnections()
        super.onDestroy()
    }
}
