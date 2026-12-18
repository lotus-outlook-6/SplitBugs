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
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val PERM_CHANNEL = "com.splitsbug/permissions"
        private const val NOTIF_CHANNEL = "com.splitsbug/notifications"
        private const val TOAST_CHANNEL = "com.splitsbug/toast"
        private const val FEEDBACK_CHANNEL = "com.splitsbug/feedback"
        private const val REQUEST_NOTIF_CODE = 1001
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

    private fun vibrateMedium() {
        try {
            val vibrator: Vibrator? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                vm?.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            }
            if (vibrator == null || !vibrator.hasVibrator()) return

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                // Crisp medium tactile pulse (~22ms at moderate-medium amplitude)
                vibrator.vibrate(VibrationEffect.createOneShot(22L, 150))
            } else {
                @Suppress("DEPRECATION")
                vibrator.vibrate(22L)
            }
        } catch (_: Exception) {}
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        initialNotificationPayload = extractPayload(intent)
        initSoundPool()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, TOAST_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "showToast") {
                    val message = (call.arguments as? Map<*, *>)?.get("message")?.toString() ?: ""
                    if (message.isNotEmpty()) {
                        currentToast?.cancel()
                        currentToast = Toast.makeText(this, message, Toast.LENGTH_SHORT).also {
                            it.show()
                        }
                    }
                    result.success(true)
                } else {
                    result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, FEEDBACK_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "triggerTap" -> {
                        val args = call.arguments as? Map<*, *>
                        val playSound = args?.get("sound") == true
                        val playHaptic = args?.get("haptic") == true
                        var playedNative = false
                        if (playSound && tapSoundLoaded && tapSoundId != 0) {
                            soundPool?.play(tapSoundId, 1.0f, 1.0f, 1, 0, 1.0f)
                            playedNative = true
                        }
                        if (playHaptic) {
                            vibrateMedium()
                        }
                        result.success(playedNative)
                    }
                    "vibrateMedium" -> {
                        vibrateMedium()
                        result.success(true)
                    }
                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PERM_CHANNEL)
            .setMethodCallHandler { call, result ->
                if (call.method == "requestNotificationPermission") {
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
                } else {
                    result.notImplemented()
                }
            }

        notificationChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NOTIF_CHANNEL).also { ch ->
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
                    else -> result.notImplemented()
                }
            }
        }
    }

    override fun onDestroy() {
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
