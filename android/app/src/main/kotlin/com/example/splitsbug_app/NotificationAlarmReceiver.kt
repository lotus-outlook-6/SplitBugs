package com.example.splitsbug_app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class NotificationAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val id = intent.getIntExtra("notif_id", (System.currentTimeMillis() % 100000).toInt())
        val type = intent.getStringExtra("notif_type") ?: "reminder"
        val title = intent.getStringExtra("notif_title") ?: "Settlement Reminder"
        val body = intent.getStringExtra("notif_body") ?: "You have a pending payment in SplitBugs."
        val groupId = intent.getStringExtra("notif_group_id")
        val groupName = intent.getStringExtra("notif_group_name")
        val expenseId = intent.getStringExtra("notif_expense_id")
        val isDeveloper = intent.getBooleanExtra("notif_is_dev", false)
        val targetUser = intent.getStringExtra("notif_target_user")

        NotificationHelper.showNotificationNow(
            context = context,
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
}
