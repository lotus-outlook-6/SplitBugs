package com.example.splitsbug_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import androidx.core.app.RemoteInput
import org.json.JSONArray
import org.json.JSONObject

class NotificationReplyReceiver : BroadcastReceiver() {
    companion object {
        const val ACTION_REPLY = "com.example.splitsbug_app.ACTION_INLINE_REPLY"
        const val KEY_REPLY_TEXT = "key_comment_reply"
        const val PREFS_NAME = "splitsbug_inline_replies"
        const val KEY_QUEUE = "reply_queue_json"
    }

    override fun onReceive(context: Context, intent: Intent) {
        val results = RemoteInput.getResultsFromIntent(intent) ?: return
        val replyText = results.getCharSequence(KEY_REPLY_TEXT)?.toString()?.trim()
        if (replyText.isNullOrEmpty()) return

        val notifId = intent.getIntExtra("notif_id", 0)
        val groupId = intent.getStringExtra("notif_group_id") ?: return
        val groupName = intent.getStringExtra("notif_group_name") ?: "Group"
        val isDeveloper = intent.getBooleanExtra("notif_is_dev", false)
        val targetUser = intent.getStringExtra("notif_target_user") ?: ""
        val timestampMillis = System.currentTimeMillis()

        // 1. Update notification card in Android shade immediately (clears loading spinner)
        NotificationHelper.showReplyConfirmation(
            context = context,
            id = notifId,
            groupId = groupId,
            groupName = groupName,
            replyText = replyText,
            isDeveloper = isDeveloper,
            targetUser = targetUser
        )

        // 2. Dispatch live to MainActivity if running, OR persist to SharedPreferences queue
        val payload = mapOf(
            "groupId" to groupId,
            "groupName" to groupName,
            "text" to replyText,
            "targetUser" to targetUser,
            "timestampMillis" to timestampMillis
        )

        val deliveredLive = MainActivity.emitLiveInlineReply(payload)
        if (!deliveredLive) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val existingStr = prefs.getString(KEY_QUEUE, "[]") ?: "[]"
            val arr = try {
                JSONArray(existingStr)
            } catch (_: Exception) {
                JSONArray()
            }
            arr.put(JSONObject().apply {
                put("groupId", groupId)
                put("groupName", groupName)
                put("text", replyText)
                put("targetUser", targetUser)
                put("timestampMillis", timestampMillis)
            })
            prefs.edit().putString(KEY_QUEUE, arr.toString()).apply()
        }
    }
}
