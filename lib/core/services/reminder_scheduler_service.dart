import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:splitsbug_app/core/services/os_notification_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/services/user_account_service.dart';
import 'package:splitsbug_app/core/utils/currency_formatter.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/widgets/balances_card.dart';
import 'package:splitsbug_app/features/notifications/providers/notifications_provider.dart';

/// Schedules deadline & post-deadline payment reminder notifications per group:
/// - Only runs on groups with a deadline (`endDate != null`) and pending debts owed by current user.
/// - From 10 days before `endDate` down to day 0: schedules every 2 days (days 10, 8, 6, 4, 2, 0).
/// - On/after day 0 (overdue while pending payments exist): schedules 2 reminders per day
///   at random times between 09:00 and 21:00 with a guaranteed minimum gap of 3 hours (180 mins).
class ReminderSchedulerService {
  ReminderSchedulerService._();

  static String _currentUserIdentifierForGroup(GroupModel group) {
    final myName = StorageService.getString('user_name') ?? 'Me';
    for (final m in group.members) {
      if (m.endsWith('(You)')) return m;
    }
    return '$myName (You)';
  }

  /// Generates 2 random times on [dayDate] inside `[09:00, 21:00]` separated by at least 3 hours.
  @visibleForTesting
  static List<DateTime> generatePostDeadlineDailyTimes(
    DateTime dayDate, {
    Random? random,
  }) {
    final rng = random ?? Random();
    // 09:00 = 540 min, 21:00 = 1260 min. Span = 720 min.
    // Subtract mandatory 180-min gap => 540 min slack to partition.
    final a = rng.nextInt(541);
    final b = rng.nextInt(541);
    final lo = min(a, b);
    final hi = max(a, b);
    final min1 = 540 + lo;
    final min2 = 540 + hi + 180; // Guaranteed min2 - min1 >= 180 && min2 <= 1260

    final base = DateTime(dayDate.year, dayDate.month, dayDate.day);
    return [
      base.add(Duration(minutes: min1)),
      base.add(Duration(minutes: min2)),
    ];
  }

  /// Computes all upcoming reminder trigger timestamps for a single group.
  /// Optional [todayPrecomputed] keeps already-chosen overdue random slots for today
  /// deterministic across unrelated group edits/comments.
  @visibleForTesting
  static List<DateTime> computeScheduleForGroup({
    required DateTime now,
    required DateTime endDate,
    Random? random,
    List<DateTime>? todayPrecomputed,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final deadlineDay = DateTime(endDate.year, endDate.month, endDate.day);
    final daysRemaining = deadlineDay.difference(today).inDays;
    final slots = <DateTime>[];

    if (daysRemaining > 0 && daysRemaining <= 10) {
      // Every 2 days from min(10, daysRemaining) down to day 0
      int startDayOffset = daysRemaining.isEven ? daysRemaining : daysRemaining;
      if (startDayOffset > 10) startDayOffset = 10;
      for (int d = startDayOffset; d >= 0; d -= 2) {
        final targetDay = deadlineDay.subtract(Duration(days: d));
        final candidate = DateTime(targetDay.year, targetDay.month, targetDay.day, 10, 0);
        if (candidate.isAfter(now)) {
          slots.add(candidate);
        } else if (targetDay == today) {
          // Still within reminder day -> schedule soon today
          slots.add(now.add(const Duration(minutes: 15)));
        }
      }
      // Also schedule 2 daily post-deadline reminders starting day+1 in case still unpaid
      for (int extraDay = 1; extraDay <= 3; extraDay++) {
        final postDay = deadlineDay.add(Duration(days: extraDay));
        for (final t in generatePostDeadlineDailyTimes(postDay, random: random)) {
          if (t.isAfter(now)) slots.add(t);
        }
      }
    } else if (daysRemaining <= 0) {
      // Overdue (day 0 or past deadline): 2 random times/day (9AM-9PM, >= 3h gap) for next 7 days
      for (int d = 0; d < 7; d++) {
        final targetDay = today.add(Duration(days: d));
        final dailyTimes = (d == 0 && todayPrecomputed != null && todayPrecomputed.isNotEmpty)
            ? todayPrecomputed
            : generatePostDeadlineDailyTimes(targetDay, random: random);
        for (final t in dailyTimes) {
          if (t.isAfter(now)) {
            slots.add(t);
          }
        }
      }
    } else if (daysRemaining > 10) {
      // Schedule starting cleanly at 10 days prior
      for (int d = 10; d >= 0; d -= 2) {
        final targetDay = deadlineDay.subtract(Duration(days: d));
        final candidate = DateTime(targetDay.year, targetDay.month, targetDay.day, 10, 0);
        if (candidate.isAfter(now)) {
          slots.add(candidate);
        }
      }
    }

    return slots;
  }

  /// Syncs OS scheduled alarms & in-app deadline reminders across all groups.
  static Future<void> syncReminders(
    List<GroupModel> groups,
    NotificationsProvider notificationsProvider, {
    bool emitImmediateInAppIfDueToday = true,
  }) async {
    await OsNotificationService.cancelAllScheduled();

    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final rng = Random();
    final todayStampKey = UserAccountService.scopedKey('last_reminder_day_map');
    final sentTodayRaw = StorageService.getObject(todayStampKey) ?? <String, dynamic>{};
    final overdueSlotsKey = UserAccountService.scopedKey('overdue_daily_slots_v1');
    final storedSlotsRaw = StorageService.getObject(overdueSlotsKey) ?? <String, dynamic>{};
    final updatedSlotsRaw = <String, dynamic>{};
    final todayStr = '${today.year}-${today.month}-${today.day}';

    for (final group in groups) {
      if (group.endDate == null) continue;

      final me = _currentUserIdentifierForGroup(group);
      final debts = BalancesCard.calculatePairwiseDebts(group, me);
      // Debts where current user owes someone
      final userOwes = debts.where((d) => d.from == me && d.amount > 0.01).toList();
      if (userOwes.isEmpty) continue;

      final symbol = CurrencyFormatter.extractSymbol(group.currency);
      final summaryText = userOwes
          .map((d) {
            final first = d.to.replaceAll('(You)', '').trim().split(RegExp(r'\s+')).first;
            return '${CurrencyFormatter.format(d.amount, symbol: symbol)} to $first';
          })
          .join(', ');

      final deadlineDay = DateTime(group.endDate!.year, group.endDate!.month, group.endDate!.day);
      final daysLeft = deadlineDay.difference(today).inDays;
      final isDev = group.type == 'Developer';

      final String title;
      final String body;
      if (daysLeft > 0) {
        title = 'Payment Reminder';
        body = 'Pay $summaryText · $daysLeft day${daysLeft == 1 ? '' : 's'} left';
      } else if (daysLeft == 0) {
        title = 'Due Today';
        body = 'Pay $summaryText · Final day';
      } else {
        title = 'Overdue Reminder';
        body = 'Overdue: Pay $summaryText';
      }

      // Emit an immediate in-app reminder once per due cycle if within 10-day window (every 2 days) or overdue
      final shouldNotifyInAppToday =
          (daysLeft >= 0 && daysLeft <= 10 && (daysLeft % 2 == 0 || daysLeft == 0)) ||
              daysLeft < 0;
      if (emitImmediateInAppIfDueToday &&
          shouldNotifyInAppToday &&
          sentTodayRaw[group.id] != todayStr) {
        sentTodayRaw[group.id] = todayStr;
        await notificationsProvider.pushNotification(
          type: AppNotificationType.reminder,
          title: title,
          body: body,
          groupId: group.id,
          groupName: group.name,
          isDeveloper: isDev,
        );
      }

      List<DateTime>? todayFixedOverdueSlots;
      if (daysLeft <= 0) {
        final existingEntry = storedSlotsRaw[group.id];
        if (existingEntry is Map && existingEntry['date'] == todayStr) {
          final list = (existingEntry['times'] as List?)
              ?.map((ms) => DateTime.fromMillisecondsSinceEpoch((ms as num).toInt()))
              .toList();
          if (list != null && list.length == 2) {
            todayFixedOverdueSlots = list;
          }
        }
        todayFixedOverdueSlots ??= generatePostDeadlineDailyTimes(today, random: rng);
        updatedSlotsRaw[group.id] = {
          'date': todayStr,
          'times': todayFixedOverdueSlots.map((d) => d.millisecondsSinceEpoch).toList(),
        };
      }

      final slots = computeScheduleForGroup(
        now: now,
        endDate: group.endDate!,
        random: rng,
        todayPrecomputed: todayFixedOverdueSlots,
      );

      for (int i = 0; i < slots.length; i++) {
        final alarmId = (group.id.hashCode * 31 + i) & 0x7fffffff;
        await OsNotificationService.scheduleNotification(
          id: alarmId,
          triggerAt: slots[i],
          type: AppNotificationType.reminder,
          title: title,
          body: body,
          groupId: group.id,
          groupName: group.name,
          isDeveloper: isDev,
        );
      }
    }

    await StorageService.setObject(todayStampKey, sentTodayRaw);
    await StorageService.setObject(overdueSlotsKey, updatedSlotsRaw);
  }
}
