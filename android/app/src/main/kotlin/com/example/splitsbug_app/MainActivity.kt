package com.example.splitsbug_app

import android.Manifest
import android.app.Activity
import android.app.KeyguardManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.biometrics.BiometricManager
import android.hardware.biometrics.BiometricPrompt
import android.media.AudioAttributes
import android.media.SoundPool
import android.os.Build
import android.os.CancellationSignal
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.widget.Toast
import androidx.core.app.ActivityCompat
import androidx.core.app.NotificationManagerCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray

class MainActivity : FlutterActivity() {
    companion object {
        private const val PERM_CHANNEL = "com.splitsbug/permissions"
        private const val NOTIF_CHANNEL = "com.splitsbug/notifications"
        private const val TOAST_CHANNEL = "com.splitsbug/toast"
        private const val FEEDBACK_CHANNEL = "com.splitsbug/feedback"
        private const val BIOMETRIC_CHANNEL = "com.splitsbug/biometrics"
        private const val LIFECYCLE_CHANNEL = "com.splitsbug/lifecycle"
        private const val REQUEST_NOTIF_CODE = 1001
        private const val REQUEST_DEVICE_CREDENTIAL_CODE = 1002

        private var activeNotificationChannel: MethodChannel? = null

        fun emitLiveInlineReply(payload: Map<String, Any?>): Boolean {
            val ch = activeNotificationChannel ?: return false
            return try {
                ch.invokeMethod("onInlineReply", payload)
                true
            } catch (_: Exception) {
                false
            }
        }
    }

    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingDeviceCredentialResult: MethodChannel.Result? = null
    private var notificationChannel: MethodChannel? = null
    private var lifecycleChannel: MethodChannel? = null
    private var initialNotificationPayload: Map<String, Any?>? = null
    private var currentToast: Toast? = null

    private var soundPool: SoundPool? = null
    private var tapSoundId: Int = 0
    private var tapSoundLoaded: Boolean = false
    private var activeBiometricSignal: CancellationSignal? = null

    private fun checkBiometricSupport(): Map<String, Any> {
        val isDeviceSecure =
            (getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager)?.isDeviceSecure == true
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            val bm = getSystemService(BiometricManager::class.java)
            val res = bm?.canAuthenticate(
                BiometricManager.Authenticators.BIOMETRIC_STRONG or
                    BiometricManager.Authenticators.BIOMETRIC_WEAK
            ) ?: BiometricManager.BIOMETRIC_ERROR_NO_HARDWARE
            return when (res) {
                BiometricManager.BIOMETRIC_SUCCESS -> mapOf(
                    "available" to true,
                    "enrolled" to true,
                    "deviceSecure" to isDeviceSecure,
                    "reason" to "ready"
                )
                BiometricManager.BIOMETRIC_ERROR_NONE_ENROLLED -> mapOf(
                    "available" to true,
                    "enrolled" to false,
                    "deviceSecure" to isDeviceSecure,
                    "reason" to "none_enrolled"
                )
                else -> mapOf(
                    "available" to false,
                    "enrolled" to false,
                    "deviceSecure" to isDeviceSecure,
                    "reason" to "unavailable"
                )
            }
        }
        if (Build.VERSION.SDK_INT == Build.VERSION_CODES.Q) {
            val bm = getSystemService(BiometricManager::class.java)
            @Suppress("DEPRECATION")
            val res = bm?.canAuthenticate() ?: BiometricManager.BIOMETRIC_ERROR_NO_HARDWARE
            return when (res) {
                BiometricManager.BIOMETRIC_SUCCESS -> mapOf(
                    "available" to true,
                    "enrolled" to true,
                    "deviceSecure" to isDeviceSecure,
                    "reason" to "ready"
                )
                BiometricManager.BIOMETRIC_ERROR_NONE_ENROLLED -> mapOf(
                    "available" to true,
                    "enrolled" to false,
                    "deviceSecure" to isDeviceSecure,
                    "reason" to "none_enrolled"
                )
                else -> mapOf(
                    "available" to false,
                    "enrolled" to false,
                    "deviceSecure" to isDeviceSecure,
                    "reason" to "unavailable"
                )
            }
        }
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val hasFp = packageManager.hasSystemFeature(PackageManager.FEATURE_FINGERPRINT)
            return mapOf(
                "available" to hasFp,
                "enrolled" to hasFp,
                "deviceSecure" to isDeviceSecure,
                "reason" to if (hasFp) "ready" else "unavailable"
            )
        }
        return mapOf(
            "available" to false,
            "enrolled" to false,
            "deviceSecure" to isDeviceSecure,
            "reason" to "unsupported_os"
        )
    }

    private fun authenticateWithBiometrics(
        title: String,
        subtitle: String,
        negativeText: String,
        result: MethodChannel.Result
    ) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) {
            result.success(
                mapOf(
                    "success" to false,
                    "cancelled" to false,
                    "error" to "Biometric authentication requires Android 9 or higher."
                )
            )
            return
        }

        val support = checkBiometricSupport()
        if (support["available"] != true) {
            result.success(
                mapOf(
                    "success" to false,
                    "cancelled" to false,
                    "error" to "Fingerprint hardware is unavailable on this device."
                )
            )
            return
        }
        if (support["enrolled"] != true) {
            result.success(
                mapOf(
                    "success" to false,
                    "cancelled" to false,
                    "error" to "No fingerprint is enrolled in Android Settings."
                )
            )
            return
        }

        activeBiometricSignal?.cancel()
        val signal = CancellationSignal()
        activeBiometricSignal = signal

        var replied = false
        fun finish(payload: Map<String, Any?>) {
            runOnUiThread {
                if (!replied) {
                    replied = true
                    if (activeBiometricSignal === signal) {
                        activeBiometricSignal = null
                    }
                    result.success(payload)
                }
            }
        }

        try {
            val builder = BiometricPrompt.Builder(this)
                .setTitle(title)
                .setNegativeButton(negativeText, mainExecutor) { _, _ ->
                    finish(mapOf("success" to false, "cancelled" to true, "error" to null))
                }
            if (subtitle.isNotEmpty()) {
                builder.setSubtitle(subtitle)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                builder.setAllowedAuthenticators(
                    BiometricManager.Authenticators.BIOMETRIC_STRONG or
                        BiometricManager.Authenticators.BIOMETRIC_WEAK
                )
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                builder.setConfirmationRequired(false)
            }

            builder.build().authenticate(
                signal,
                mainExecutor,
                object : BiometricPrompt.AuthenticationCallback() {
                    override fun onAuthenticationSucceeded(authResult: BiometricPrompt.AuthenticationResult?) {
                        finish(mapOf("success" to true, "cancelled" to false, "error" to null))
                    }

                    override fun onAuthenticationError(errorCode: Int, errString: CharSequence?) {
                        val isCancelled = errorCode == BiometricPrompt.BIOMETRIC_ERROR_USER_CANCELED ||
                            errorCode == BiometricPrompt.BIOMETRIC_ERROR_CANCELED ||
                            errorCode == 13
                        finish(
                            mapOf(
                                "success" to false,
                                "cancelled" to isCancelled,
                                "errorCode" to errorCode,
                                "error" to if (isCancelled) null else (errString?.toString() ?: "Authentication error")
                            )
                        )
                    }
                }
            )
        } catch (e: Exception) {
            finish(
                mapOf(
                    "success" to false,
                    "cancelled" to false,
                    "error" to (e.message ?: "Unable to start fingerprint prompt.")
                )
            )
        }
    }

    private fun authenticateDeviceOwner(
        title: String,
        subtitle: String,
        result: MethodChannel.Result
    ) {
        val km = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
        if (km == null || !km.isDeviceSecure) {
            result.success(
                mapOf(
                    "success" to false,
                    "cancelled" to false,
                    "notSecured" to true,
                    "error" to "This device is not secured. Cannot show the password until the user is verified."
                )
            )
            return
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            activeBiometricSignal?.cancel()
            val signal = CancellationSignal()
            activeBiometricSignal = signal

            var replied = false
            fun finish(payload: Map<String, Any?>) {
                runOnUiThread {
                    if (!replied) {
                        replied = true
                        if (activeBiometricSignal === signal) {
                            activeBiometricSignal = null
                        }
                        result.success(payload)
                    }
                }
            }

            try {
                val builder = BiometricPrompt.Builder(this)
                    .setTitle(title)
                if (subtitle.isNotEmpty()) {
                    builder.setSubtitle(subtitle)
                }
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                    builder.setAllowedAuthenticators(
                        BiometricManager.Authenticators.BIOMETRIC_STRONG or
                            BiometricManager.Authenticators.BIOMETRIC_WEAK or
                            BiometricManager.Authenticators.DEVICE_CREDENTIAL
                    )
                } else {
                    @Suppress("DEPRECATION")
                    builder.setDeviceCredentialAllowed(true)
                }

                builder.build().authenticate(
                    signal,
                    mainExecutor,
                    object : BiometricPrompt.AuthenticationCallback() {
                        override fun onAuthenticationSucceeded(authResult: BiometricPrompt.AuthenticationResult?) {
                            finish(mapOf("success" to true, "cancelled" to false, "error" to null))
                        }

                        override fun onAuthenticationError(errorCode: Int, errString: CharSequence?) {
                            val isCancelled = errorCode == BiometricPrompt.BIOMETRIC_ERROR_USER_CANCELED ||
                                errorCode == BiometricPrompt.BIOMETRIC_ERROR_CANCELED ||
                                errorCode == 13
                            finish(
                                mapOf(
                                    "success" to false,
                                    "cancelled" to isCancelled,
                                    "errorCode" to errorCode,
                                    "error" to if (isCancelled) null else (errString?.toString() ?: "Device verification failed")
                                )
                            )
                        }
                    }
                )
                return
            } catch (_: Exception) {
                // Fall back to Keyguard confirm device credential screen below
            }
        }

        @Suppress("DEPRECATION")
        val confirmIntent = km.createConfirmDeviceCredentialIntent(title, subtitle)
        if (confirmIntent == null) {
            result.success(
                mapOf(
                    "success" to false,
                    "cancelled" to false,
                    "notSecured" to true,
                    "error" to "This device is not secured. Cannot show the password until the user is verified."
                )
            )
            return
        }
        pendingDeviceCredentialResult?.success(
            mapOf("success" to false, "cancelled" to true, "error" to null)
        )
        pendingDeviceCredentialResult = result
        @Suppress("DEPRECATION")
        startActivityForResult(confirmIntent, REQUEST_DEVICE_CREDENTIAL_CODE)
    }

    private fun initSoundPool() {
        try {
            val attrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ASSISTANCE_SONIFICATION)
                .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                .build()
            soundPool = SoundPool.Builder()
                .setMaxStreams(6)
                .setAudioAttributes(attrs)
                .build().apply {
                    setOnLoadCompleteListener { _, sampleId, status ->
                        if (status == 0 && sampleId == tapSoundId) {
                            tapSoundLoaded = true
                        }
                    }
                }
            val afd = assets.openFd("flutter_assets/assets/sounds/tap_click.wav")
            tapSoundId = soundPool?.load(afd, 1) ?: 0
            afd.close()
        } catch (_: Exception) {
            tapSoundLoaded = false
        }
    }

    private fun vibrateByStrength(strength: String): Boolean {
        return try {
            val vibrator: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                vm?.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            }
            if (vibrator == null || !vibrator.hasVibrator()) return false

            val hasAmp = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && vibrator.hasAmplitudeControl()
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                when (strength) {
                    "heavy" -> {
                        if (hasAmp) {
                            vibrator.vibrate(
                                VibrationEffect.createWaveform(
                                    longArrayOf(0L, 62L, 28L, 95L),
                                    intArrayOf(0, 255, 0, 255),
                                    -1
                                )
                            )
                        } else {
                            vibrator.vibrate(
                                VibrationEffect.createWaveform(
                                    longArrayOf(0L, 62L, 28L, 95L),
                                    -1
                                )
                            )
                        }
                    }
                    "strong" -> {
                        val amp = if (hasAmp) 245 else VibrationEffect.DEFAULT_AMPLITUDE
                        vibrator.vibrate(VibrationEffect.createOneShot(68L, amp))
                    }
                    else -> {
                        val amp = if (hasAmp) 175 else VibrationEffect.DEFAULT_AMPLITUDE
                        vibrator.vibrate(VibrationEffect.createOneShot(40L, amp))
                    }
                }
            } else {
                @Suppress("DEPRECATION")
                when (strength) {
                    "heavy" -> vibrator.vibrate(longArrayOf(0L, 62L, 28L, 95L), -1)
                    "strong" -> vibrator.vibrate(68L)
                    else -> vibrator.vibrate(40L)
                }
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun vibrateMedium(): Boolean = vibrateByStrength("medium")

    private fun vibrateDecryptTick(tier: String): Boolean {
        return try {
            val vibrator: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                vm?.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            }
            if (vibrator == null || !vibrator.hasVibrator()) return false

            val hasAmp = Build.VERSION.SDK_INT >= Build.VERSION_CODES.O && vibrator.hasAmplitudeControl()
            val durationMs: Long
            val amplitude: Int
            when (tier) {
                "splash_heavy" -> {
                    durationMs = 72L
                    amplitude = 255
                }
                "splash_medium" -> {
                    durationMs = 48L
                    amplitude = 235
                }
                "splash_short" -> {
                    durationMs = 34L
                    amplitude = 195
                }
                "heavy" -> {
                    durationMs = 50L
                    amplitude = 235
                }
                "medium" -> {
                    durationMs = 38L
                    amplitude = 210
                }
                "soft" -> {
                    durationMs = 22L
                    amplitude = 145
                }
                else -> {
                    durationMs = 28L
                    amplitude = 175
                }
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val amp = if (hasAmp) amplitude else VibrationEffect.DEFAULT_AMPLITUDE
                vibrator.vibrate(VibrationEffect.createOneShot(durationMs, amp))
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(durationMs)
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun vibrateUnlockFinale(): Boolean {
        return try {
            val vibrator: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                vm?.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            }
            if (vibrator == null || !vibrator.hasVibrator()) return false

            val timings = longArrayOf(0L, 62L, 75L, 42L, 75L, 26L)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val hasAmp = vibrator.hasAmplitudeControl()
                if (hasAmp) {
                    vibrator.vibrate(
                        VibrationEffect.createWaveform(
                            timings,
                            intArrayOf(0, 255, 0, 195, 0, 120),
                            -1
                        )
                    )
                } else {
                    vibrator.vibrate(VibrationEffect.createWaveform(timings, -1))
                }
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(timings, -1)
            }
            true
        } catch (_: Exception) {
            false
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initialNotificationPayload = extractPayload(intent)
        initSoundPool()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, TOAST_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "showToast" -> {
                        val message = (call.arguments as? Map<*, *>)?.get("message")?.toString() ?: ""
                        if (message.isNotEmpty()) {
                            currentToast?.cancel()
                            currentToast = Toast.makeText(this, message, Toast.LENGTH_SHORT).also {
                                it.show()
                            }
                        }
                        result.success(true)
                    }
                    "showClipboardToast" -> {
                        // Android 13+ (API 33+) shows a native OS clipboard popup automatically,
                        // so only show an app Toast on Android < 13 to avoid duplicate "copied" popups.
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                            val message = (call.arguments as? Map<*, *>)?.get("message")?.toString() ?: ""
                            if (message.isNotEmpty()) {
                                currentToast?.cancel()
                                currentToast = Toast.makeText(this, message, Toast.LENGTH_SHORT).also {
                                    it.show()
                                }
                            }
                        }
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, BIOMETRIC_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canAuthenticate" -> result.success(checkBiometricSupport())
                    "authenticate" -> {
                        val args = call.arguments as? Map<*, *>
                        val title = args?.get("title")?.toString() ?: "Unlock SplitBugs"
                        val subtitle = args?.get("subtitle")?.toString() ?: "Touch the fingerprint sensor"
                        val negativeText = args?.get("negativeText")?.toString() ?: "Cancel"
                        authenticateWithBiometrics(title, subtitle, negativeText, result)
                    }
                    "authenticateDeviceOwner" -> {
                        val args = call.arguments as? Map<*, *>
                        val title = args?.get("title")?.toString() ?: "Verify Identity"
                        val subtitle = args?.get("subtitle")?.toString()
                            ?: "Confirm with your phone fingerprint, PIN, or pattern"
                        authenticateDeviceOwner(title, subtitle, result)
                    }
                    "cancelAuthentication" -> {
                        activeBiometricSignal?.cancel()
                        activeBiometricSignal = null
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, FEEDBACK_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "triggerTap" -> {
                        val args = call.arguments as? Map<*, *>
                        val playSound = args?.get("sound") == true
                        val playHaptic = args?.get("haptic") == true
                        val strength = args?.get("strength")?.toString() ?: "medium"
                        var playedSound = false
                        var playedHaptic = false
                        if (playSound && tapSoundLoaded && tapSoundId != 0) {
                            soundPool?.play(tapSoundId, 1.0f, 1.0f, 1, 0, 1.0f)
                            playedSound = true
                        }
                        if (playHaptic) {
                            playedHaptic = vibrateByStrength(strength)
                        }
                        result.success(mapOf("sound" to playedSound, "haptic" to playedHaptic))
                    }
                    "vibrateWithStrength" -> {
                        val args = call.arguments as? Map<*, *>
                        val strength = args?.get("strength")?.toString() ?: "medium"
                        result.success(vibrateByStrength(strength))
                    }
                    "vibrateMedium" -> {
                        result.success(vibrateMedium())
                    }
                    "decryptTick" -> {
                        val args = call.arguments as? Map<*, *>
                        val tier = args?.get("tier")?.toString() ?: "short"
                        result.success(vibrateDecryptTick(tier))
                    }
                    "decryptFinale" -> {
                        result.success(vibrateUnlockFinale())
                    }
                    else -> result.notImplemented()
                }
            }

        lifecycleChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, LIFECYCLE_CHANNEL)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PERM_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            val granted = ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.POST_NOTIFICATIONS
                            ) == PackageManager.PERMISSION_GRANTED
                            if (granted) {
                                result.success(true)
                            } else {
                                pendingPermissionResult?.success(false)
                                pendingPermissionResult = result
                                ActivityCompat.requestPermissions(
                                    this,
                                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                    REQUEST_NOTIF_CODE
                                )
                            }
                        } else {
                            result.success(true)
                        }
                    }
                    "getDeviceDiagnostics" -> {
                        val manufacturer = Build.MANUFACTURER?.trim()?.replaceFirstChar { it.uppercase() } ?: ""
                        val model = Build.MODEL?.trim() ?: "Android"
                        val fullModel = if (model.lowercase().startsWith(manufacturer.lowercase())) {
                            model
                        } else {
                            "$manufacturer $model".trim()
                        }
                        val isTablet = resources.configuration.smallestScreenWidthDp >= 600
                        val deviceType = if (isTablet) "Tablet" else "Phone"
                        val androidVer = "Android ${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT})"

                        val notifEnabled = NotificationManagerCompat.from(this).areNotificationsEnabled()
                        val postNotifGranted = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.POST_NOTIFICATIONS
                            ) == PackageManager.PERMISSION_GRANTED && notifEnabled
                        } else {
                            notifEnabled
                        }
                        val vibrateGranted = ContextCompat.checkSelfPermission(
                            this,
                            Manifest.permission.VIBRATE
                        ) == PackageManager.PERMISSION_GRANTED

                        result.success(
                            mapOf(
                                "deviceModel" to fullModel,
                                "deviceType" to deviceType,
                                "osVersion" to androidVer,
                                "notificationsGranted" to postNotifGranted,
                                "vibrateGranted" to vibrateGranted
                            )
                        )
                    }
                    else -> result.notImplemented()
                }
            }

        notificationChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NOTIF_CHANNEL).also { ch ->
            activeNotificationChannel = ch
            ch.setMethodCallHandler { call, result ->
                when (call.method) {
                    "showNotification" -> {
                        val args = call.arguments as? Map<*, *>
                        if (args != null) {
                            val id = (args["id"] as? Number)?.toInt() ?: (System.currentTimeMillis() % 100000).toInt()
                            val type = args["type"]?.toString() ?: "expense"
                            val title = args["title"]?.toString() ?: "SplitBugs"
                            val body = args["body"]?.toString() ?: ""
                            val groupId = args["groupId"]?.toString()
                            val groupName = args["groupName"]?.toString()
                            val expenseId = args["expenseId"]?.toString()
                            val isDeveloper = args["isDeveloper"] == true
                            val targetUser = args["targetUser"]?.toString()

                            NotificationHelper.showNotificationNow(
                                context = this,
                                id = id,
                                type = type,
                                title = title,
                                body = body,
                                groupId = groupId,
                                groupName = groupName,
                                expenseId = expenseId,
                                isDeveloper = isDeveloper,
                                targetUser = targetUser
                            )
                        }
                        result.success(true)
                    }
                    "scheduleNotification" -> {
                        val args = call.arguments as? Map<*, *>
                        if (args != null) {
                            val id = (args["id"] as? Number)?.toInt() ?: (System.currentTimeMillis() % 100000).toInt()
                            val triggerAtMillis = (args["triggerAtMillis"] as? Number)?.toLong() ?: System.currentTimeMillis()
                            val type = args["type"]?.toString() ?: "reminder"
                            val title = args["title"]?.toString() ?: "Settlement Reminder"
                            val body = args["body"]?.toString() ?: ""
                            val groupId = args["groupId"]?.toString()
                            val groupName = args["groupName"]?.toString()
                            val expenseId = args["expenseId"]?.toString()
                            val isDeveloper = args["isDeveloper"] == true
                            val targetUser = args["targetUser"]?.toString()

                            NotificationHelper.scheduleAlarm(
                                context = this,
                                id = id,
                                triggerAtMillis = triggerAtMillis,
                                type = type,
                                title = title,
                                body = body,
                                groupId = groupId,
                                groupName = groupName,
                                expenseId = expenseId,
                                isDeveloper = isDeveloper,
                                targetUser = targetUser
                            )
                        }
                        result.success(true)
                    }
                    "cancelAllScheduled" -> {
                        NotificationHelper.cancelAllAlarms(this)
                        result.success(true)
                    }
                    "getInitialNotification" -> {
                        val payload = initialNotificationPayload
                        initialNotificationPayload = null
                        result.success(payload)
                    }
                    "getPendingInlineReplies" -> {
                        val prefs = getSharedPreferences(
                            NotificationReplyReceiver.PREFS_NAME,
                            Context.MODE_PRIVATE
                        )
                        val raw = prefs.getString(NotificationReplyReceiver.KEY_QUEUE, "[]") ?: "[]"
                        prefs.edit().remove(NotificationReplyReceiver.KEY_QUEUE).apply()
                        val list = mutableListOf<Map<String, Any?>>()
                        try {
                            val arr = JSONArray(raw)
                            for (i in 0 until arr.length()) {
                                val obj = arr.getJSONObject(i)
                                list.add(
                                    mapOf(
                                        "groupId" to obj.optString("groupId"),
                                        "groupName" to obj.optString("groupName"),
                                        "text" to obj.optString("text"),
                                        "targetUser" to obj.optString("targetUser"),
                                        "timestampMillis" to obj.optLong("timestampMillis")
                                    )
                                )
                            }
                        } catch (_: Exception) {}
                        result.success(list)
                    }
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onUserLeaveHint() {
        super.onUserLeaveHint()
        try {
            lifecycleChannel?.invokeMethod("onUserLeftApp", null)
        } catch (_: Exception) {}
    }

    override fun onDestroy() {
        activeBiometricSignal?.cancel()
        activeBiometricSignal = null
        activeNotificationChannel = null
        lifecycleChannel = null
        soundPool?.release()
        soundPool = null
        super.onDestroy()
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        val payload = extractPayload(intent)
        if (payload != null) {
            notificationChannel?.invokeMethod("onNotificationTap", payload)
        }
    }

    private fun extractPayload(intent: Intent?): Map<String, Any?>? {
        if (intent == null) return null
        val type = intent.getStringExtra("notif_type") ?: return null
        return mapOf(
            "type" to type,
            "title" to (intent.getStringExtra("notif_title") ?: ""),
            "body" to (intent.getStringExtra("notif_body") ?: ""),
            "groupId" to intent.getStringExtra("notif_group_id"),
            "groupName" to intent.getStringExtra("notif_group_name"),
            "expenseId" to intent.getStringExtra("notif_expense_id"),
            "isDeveloper" to intent.getBooleanExtra("notif_is_dev", false),
            "targetUser" to intent.getStringExtra("notif_target_user")
        )
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQUEST_DEVICE_CREDENTIAL_CODE) {
            val ok = resultCode == Activity.RESULT_OK
            pendingDeviceCredentialResult?.success(
                mapOf(
                    "success" to ok,
                    "cancelled" to !ok,
                    "error" to null
                )
            )
            pendingDeviceCredentialResult = null
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQUEST_NOTIF_CODE) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }
}
