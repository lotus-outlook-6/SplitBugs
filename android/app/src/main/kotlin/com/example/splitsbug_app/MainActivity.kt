package com.example.splitsbug_app

import android.Manifest
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioAttributes
import android.media.SoundPool
import android.os.Build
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
        private const val REQUEST_NOTIF_CODE = 1001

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
    private var notificationChannel: MethodChannel? = null
    private var initialNotificationPayload: Map<String, Any?>? = null
    private var currentToast: Toast? = null

    private var soundPool: SoundPool? = null
    private var tapSoundId: Int = 0
    private var tapSoundLoaded: Boolean = false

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
                    else -> result.notImplemented()
                }
            }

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

                            NotificationHelper.showNotificationNow(
                                context = this,
                                id = id,
                                type = type,
                                title = title,
                                body = body,
                                groupId = groupId,
                                groupName = groupName,
                                expenseId = expenseId,
                                isDeveloper = isDeveloper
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
                                isDeveloper = isDeveloper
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

    override fun onDestroy() {
        activeNotificationChannel = null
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
            "isDeveloper" to intent.getBooleanExtra("notif_is_dev", false)
        )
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
