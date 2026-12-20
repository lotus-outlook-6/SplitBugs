package com.example.splitsbug_app

import android.app.AlarmManager
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.RemoteInput

object NotificationHelper {
    const val CHANNEL_ID = "splitsbug_alerts"
    const val CHANNEL_NAME = "SplitBugs Alerts & Reminders"
    const val ACTION_SHOW_SCHEDULED = "com.example.splitsbug_app.ACTION_SHOW_SCHEDULED_NOTIFICATION"

    private const val PREFS_NAME = "splitsbug_alarm_registry"
    private const val KEY_ALARM_IDS = "scheduled_alarm_ids"

    fun ensureChannel(context: Context) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val existing = manager.getNotificationChannel(CHANNEL_ID)
            if (existing == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    CHANNEL_NAME,
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Expense alerts, deadline payment reminders, invites & comments"
                    enableVibration(true)
                    enableLights(true)
                }
                manager.createNotificationChannel(channel)
            }
        }
    }

    private fun accentColorForType(type: String): Int {
        return when (type) {
            "settlement" -> Color.parseColor("#10B981")
            "reminder" -> Color.parseColor("#F59E0B")
            "invite" -> Color.parseColor("#3B82F6")
            "comment" -> Color.parseColor("#EC4899")
            "expense" -> Color.parseColor("#6366F1")
            else -> Color.parseColor("#6366F1")
        }
    }

    /**
     * Draws a crisp colored rounded square / circular category badge (matching in-app icons)
     * for Android notification `largeIcon`, while `smallIcon` displays the SplitsBug logo mark.
     */
    private fun createCategoryLargeIcon(context: Context, type: String, isDeveloper: Boolean): Bitmap {
        val density = context.resources.displayMetrics.density
        val size = (48 * density).toInt().coerceAtLeast(96)
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        val accent = accentColorForType(type)
        val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = accent
            style = Paint.Style.FILL
        }
        val radius = size * 0.28f
        canvas.drawRoundRect(RectF(0f, 0f, size.toFloat(), size.toFloat()), radius, radius, bgPaint)

        val strokePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            style = Paint.Style.STROKE
            strokeWidth = size * 0.08f
            strokeCap = Paint.Cap.ROUND
            strokeJoin = Paint.Join.ROUND
        }
        val fillWhitePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            style = Paint.Style.FILL
        }

        val cx = size / 2f
        val cy = size / 2f
        when (type) {
            "settlement" -> {
                // Checkmark
                canvas.drawLine(cx - size * 0.20f, cy + size * 0.02f, cx - size * 0.05f, cy + size * 0.16f, strokePaint)
                canvas.drawLine(cx - size * 0.05f, cy + size * 0.16f, cx + size * 0.22f, cy - size * 0.14f, strokePaint)
            }
            "reminder" -> {
                // Alarm clock circle & hands
                canvas.drawCircle(cx, cy + size * 0.02f, size * 0.23f, strokePaint)
                canvas.drawLine(cx, cy - size * 0.08f, cx, cy + size * 0.04f, strokePaint)
                canvas.drawLine(cx, cy + size * 0.04f, cx + size * 0.10f, cy + size * 0.10f, strokePaint)
            }
            "invite" -> {
                // Person head + shoulders + plus
                canvas.drawCircle(cx - size * 0.06f, cy - size * 0.11f, size * 0.11f, strokePaint)
                canvas.drawArc(
                    RectF(cx - size * 0.26f, cy + size * 0.04f, cx + size * 0.14f, cy + size * 0.34f),
                    195f, 150f, false, strokePaint
                )
                canvas.drawLine(cx + size * 0.20f, cy - size * 0.08f, cx + size * 0.20f, cy + size * 0.08f, strokePaint)
                canvas.drawLine(cx + size * 0.12f, cy, cx + size * 0.28f, cy, strokePaint)
            }
            "comment" -> {
                // Chat bubble outline
                val rect = RectF(cx - size * 0.23f, cy - size * 0.19f, cx + size * 0.23f, cy + size * 0.13f)
                canvas.drawRoundRect(rect, size * 0.08f, size * 0.08f, strokePaint)
                canvas.drawLine(cx - size * 0.10f, cy + size * 0.13f, cx - size * 0.16f, cy + size * 0.24f, strokePaint)
            }
            else -> {
                // Receipt lines
                val rect = RectF(cx - size * 0.18f, cy - size * 0.24f, cx + size * 0.18f, cy + size * 0.24f)
                canvas.drawRoundRect(rect, size * 0.06f, size * 0.06f, strokePaint)
                canvas.drawLine(cx - size * 0.09f, cy - size * 0.08f, cx + size * 0.09f, cy - size * 0.08f, strokePaint)
                canvas.drawLine(cx - size * 0.09f, cy + size * 0.04f, cx + size * 0.09f, cy + size * 0.04f, strokePaint)
            }
        }

        // Small </> code badge dot in bottom-right corner if developer group
        if (isDeveloper) {
            val bx = size * 0.80f
            val by = size * 0.80f
            val br = size * 0.19f
            val badgePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#18181B")
                style = Paint.Style.FILL
            }
            canvas.drawCircle(bx, by, br, badgePaint)
            val codePaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.WHITE
                style = Paint.Style.STROKE
                strokeWidth = size * 0.032f
                strokeCap = Paint.Cap.ROUND
                strokeJoin = Paint.Join.ROUND
            }
            // Left '<'
            canvas.drawLine(bx - size * 0.058f, by - size * 0.050f, bx - size * 0.105f, by, codePaint)
            canvas.drawLine(bx - size * 0.105f, by, bx - size * 0.058f, by + size * 0.050f, codePaint)
            // Center '/'
            canvas.drawLine(bx + size * 0.020f, by - size * 0.068f, bx - size * 0.020f, by + size * 0.068f, codePaint)
            // Right '>'
            canvas.drawLine(bx + size * 0.058f, by - size * 0.050f, bx + size * 0.105f, by, codePaint)
            canvas.drawLine(bx + size * 0.105f, by, bx + size * 0.058f, by + size * 0.050f, codePaint)
        } else {
            val dotBg = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.WHITE
                style = Paint.Style.FILL
            }
            canvas.drawCircle(size * 0.82f, size * 0.82f, size * 0.14f, dotBg)
            val dotFg = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.parseColor("#6366F1")
                style = Paint.Style.FILL
            }
            canvas.drawCircle(size * 0.82f, size * 0.82f, size * 0.10f, dotFg)
            val sbText = Paint(Paint.ANTI_ALIAS_FLAG).apply {
                color = Color.WHITE
                textSize = size * 0.10f
                textAlign = Paint.Align.CENTER
                isFakeBoldText = true
            }
            canvas.drawText("SB", size * 0.82f, size * 0.855f, sbText)
        }
        fillWhitePaint.reset()
        return bitmap
    }

    fun showNotificationNow(
        context: Context,
        id: Int,
        type: String,
        title: String,
        body: String,
        groupId: String?,
        groupName: String?,
        expenseId: String?,
        isDeveloper: Boolean,
        targetUser: String? = null
    ) {
        ensureChannel(context)

        val tapIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra("notif_type", type)
            putExtra("notif_title", title)
            putExtra("notif_body", body)
            if (groupId != null) putExtra("notif_group_id", groupId)
            if (groupName != null) putExtra("notif_group_name", groupName)
            if (expenseId != null) putExtra("notif_expense_id", expenseId)
            putExtra("notif_is_dev", isDeveloper)
            if (!targetUser.isNullOrEmpty()) putExtra("notif_target_user", targetUser)
        }

        val pendingIntent = PendingIntent.getActivity(
            context,
            id,
            tapIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val displayTitle = title

        val accent = accentColorForType(type)
        val largeIcon = createCategoryLargeIcon(context, type, isDeveloper)

        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_splitsbug)
            .setColor(accent)
            .setLargeIcon(largeIcon)
            .setContentTitle(displayTitle)
            .setContentText(body)
            .setSubText(
                if (isDeveloper && !groupName.isNullOrEmpty()) "$groupName · Developer"
                else groupName ?: "SplitBugs"
            )
            .setAutoCancel(true)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            .setContentIntent(pendingIntent)

        // WhatsApp-style inline reply directly from Android notification panel on comments
        if (type == "comment" && !groupId.isNullOrEmpty()) {
            val remoteInput = RemoteInput.Builder(NotificationReplyReceiver.KEY_REPLY_TEXT)
                .setLabel("Reply...")
                .build()
            val replyIntent = Intent(context, NotificationReplyReceiver::class.java).apply {
                action = NotificationReplyReceiver.ACTION_REPLY
                putExtra("notif_id", id)
                putExtra("notif_group_id", groupId)
                putExtra("notif_group_name", groupName ?: "")
                putExtra("notif_is_dev", isDeveloper)
                if (!targetUser.isNullOrEmpty()) putExtra("notif_target_user", targetUser)
            }
            val replyFlags = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
            } else {
                PendingIntent.FLAG_UPDATE_CURRENT
            }
            val replyPendingIntent = PendingIntent.getBroadcast(
                context,
                id xor 0x4f4f,
                replyIntent,
                replyFlags
            )
            val replyAction = NotificationCompat.Action.Builder(
                R.drawable.ic_stat_splitsbug,
                "Reply",
                replyPendingIntent
            )
                .addRemoteInput(remoteInput)
                .setAllowGeneratedReplies(true)
                .build()
            builder.addAction(replyAction)
        }

        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.notify(id, builder.build())
    }

    fun showReplyConfirmation(
        context: Context,
        id: Int,
        groupId: String,
        groupName: String,
        replyText: String,
        isDeveloper: Boolean,
        targetUser: String? = null
    ) {
        ensureChannel(context)
        val tapIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            putExtra("notif_type", "comment")
            putExtra("notif_title", "New Comment")
            putExtra("notif_body", "You: $replyText")
            putExtra("notif_group_id", groupId)
            putExtra("notif_group_name", groupName)
            putExtra("notif_is_dev", isDeveloper)
            if (!targetUser.isNullOrEmpty()) putExtra("notif_target_user", targetUser)
        }
        val pi = PendingIntent.getActivity(
            context,
            id,
            tapIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_splitsbug)
            .setColor(accentColorForType("comment"))
            .setLargeIcon(createCategoryLargeIcon(context, "comment", isDeveloper))
            .setContentTitle("Reply sent")
            .setContentText("You: $replyText")
            .setSubText(if (isDeveloper) "$groupName · Developer" else groupName)
            .setOnlyAlertOnce(true)
            .setAutoCancel(true)
            .setContentIntent(pi)

        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        manager.notify(id, builder.build())
    }

    fun scheduleAlarm(
        context: Context,
        id: Int,
        triggerAtMillis: Long,
        type: String,
        title: String,
        body: String,
        groupId: String?,
        groupName: String?,
        expenseId: String?,
        isDeveloper: Boolean,
        targetUser: String? = null
    ) {
        ensureChannel(context)
        val alarmIntent = Intent(context, NotificationAlarmReceiver::class.java).apply {
            action = ACTION_SHOW_SCHEDULED
            putExtra("notif_id", id)
            putExtra("notif_type", type)
            putExtra("notif_title", title)
            putExtra("notif_body", body)
            if (groupId != null) putExtra("notif_group_id", groupId)
            if (groupName != null) putExtra("notif_group_name", groupName)
            if (expenseId != null) putExtra("notif_expense_id", expenseId)
            putExtra("notif_is_dev", isDeveloper)
            if (!targetUser.isNullOrEmpty()) putExtra("notif_target_user", targetUser)
        }
        val pi = PendingIntent.getBroadcast(
            context,
            id,
            alarmIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        try {
            alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
        } catch (_: SecurityException) {
            alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtMillis, pi)
        }

        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val existing = prefs.getStringSet(KEY_ALARM_IDS, emptySet())?.toMutableSet() ?: mutableSetOf()
        existing.add(id.toString())
        prefs.edit().putStringSet(KEY_ALARM_IDS, existing).apply()
    }

    fun cancelAllAlarms(context: Context) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val ids = prefs.getStringSet(KEY_ALARM_IDS, emptySet()) ?: emptySet()
        for (raw in ids) {
            val id = raw.toIntOrNull() ?: continue
            val intent = Intent(context, NotificationAlarmReceiver::class.java).apply {
                action = ACTION_SHOW_SCHEDULED
            }
            val pi = PendingIntent.getBroadcast(
                context,
                id,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            )
            if (pi != null) {
                alarmManager.cancel(pi)
                pi.cancel()
            }
        }
        prefs.edit().remove(KEY_ALARM_IDS).apply()
    }
}
