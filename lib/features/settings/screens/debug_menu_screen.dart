import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/services/app_lock_service.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';
import 'package:splitsbug_app/features/groups/models/expense_category.dart';
import 'package:splitsbug_app/features/groups/models/expense_model.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/notifications/providers/notifications_provider.dart';

/// Hidden developer & diagnostics screen triggered via 5 taps on app version.
class DebugMenuScreen extends StatefulWidget {
  const DebugMenuScreen({super.key});

  @override
  State<DebugMenuScreen> createState() => _DebugMenuScreenState();
}

class _DebugMenuScreenState extends State<DebugMenuScreen> {
  String _filter = '';

  Future<void> _sendTestNotification(
    AppNotificationType type,
    String title,
    String body,
  ) async {
    final notifProvider = context.read<NotificationsProvider>();
    final groups = context.read<GroupsProvider>().groups;
    final sampleGroup = groups.isNotEmpty ? groups.first : null;
    final sampleExpenseId = (sampleGroup != null && sampleGroup.expenses.isNotEmpty)
        ? sampleGroup.expenses.first.id
        : null;
    await notifProvider.pushNotification(
      type: type,
      title: title,
      body: body,
      groupId: sampleGroup?.id,
      expenseId: type == AppNotificationType.expense ? sampleExpenseId : null,
    );
    FeedbackService.playNotificationChime();
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title — $body'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  Future<void> _sendAllTestNotifications() async {
    final notifProvider = context.read<NotificationsProvider>();
    final groups = context.read<GroupsProvider>().groups;
    final sampleGroup = groups.isNotEmpty ? groups.first : null;
    final sampleExpenseId = (sampleGroup != null && sampleGroup.expenses.isNotEmpty)
        ? sampleGroup.expenses.first.id
        : null;
    await notifProvider.pushNotification(
      type: AppNotificationType.expense,
      title: 'New Expense in Goa Trip',
      body: 'Anupam added Dinner (₹640.00)',
      groupId: sampleGroup?.id,
      expenseId: sampleExpenseId,
    );
    await notifProvider.pushNotification(
      type: AppNotificationType.settlement,
      title: 'Payment Received',
      body: 'Pritam paid you ₹130.00 for Bus',
      groupId: sampleGroup?.id,
    );
    await notifProvider.pushNotification(
      type: AppNotificationType.reminder,
      title: 'Settlement Reminder',
      body: 'Reminder: You owe ₹250.00 to Anupam',
      groupId: sampleGroup?.id,
    );
    await notifProvider.pushNotification(
      type: AppNotificationType.invite,
      title: 'Group Invitation',
      body: 'You were invited to join Silchar',
      groupId: sampleGroup?.id,
    );
    await notifProvider.pushNotification(
      type: AppNotificationType.comment,
      title: 'New Comment',
      body: 'Anupam commented: "Check the split!"',
      groupId: sampleGroup?.id,
    );
    FeedbackService.playNotificationChime();
    if (!mounted) return;
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Sent all 5 test notification types to Bell panel'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _seedDummyData() async {
    final groupsProvider = context.read<GroupsProvider>();
    final activityProvider = context.read<ActivityProvider>();
    final myName = StorageService.getString('user_name');
    final me = (myName != null && myName.trim().isNotEmpty) ? '$myName (You)' : 'Test Mac (You)';
    final now = DateTime.now();

    final dummyGroups = [
      GroupModel(
        id: 'debug_trip_${now.millisecondsSinceEpoch}',
        name: 'Goa Trip (Demo)',
        type: 'Trip',
        currency: 'INR (₹)',
        members: [me, 'Anupam', 'Pritam'],
        roles: {me: 'Admin', 'Anupam': 'Editor', 'Pritam': 'Viewer'},
        createdAt: now,
        expenses: [
          ExpenseModel(
            id: 'exp_${now.millisecondsSinceEpoch}_1',
            description: 'Flight tickets',
            amount: 9000,
            currency: '₹',
            paidBy: me,
            splitWith: [me, 'Anupam', 'Pritam'],
            splits: {me: 3000, 'Anupam': 3000, 'Pritam': 3000},
            categoryItem: ExpenseCategory.findItemByName('Plane'),
            date: now.subtract(const Duration(hours: 2)),
          ),
          ExpenseModel(
            id: 'exp_${now.millisecondsSinceEpoch}_2',
            description: 'Dinner & sweets',
            amount: 1500,
            currency: '₹',
            paidBy: 'Anupam',
            splitWith: [me, 'Anupam', 'Pritam'],
            splits: {me: 500, 'Anupam': 500, 'Pritam': 500},
            categoryItem: ExpenseCategory.findItemByName('Dining out'),
            date: now.subtract(const Duration(minutes: 45)),
          ),
        ],
      ),
      GroupModel(
        id: 'debug_home_${now.millisecondsSinceEpoch}',
        name: 'Flatmates (Demo)',
        type: 'Home',
        currency: 'INR (₹)',
        members: [me, 'Rohan'],
        roles: {me: 'Admin', 'Rohan': 'Editor'},
        createdAt: now.subtract(const Duration(days: 1)),
        expenses: [
          ExpenseModel(
            id: 'exp_${now.millisecondsSinceEpoch}_3',
            description: 'Wifi bill',
            amount: 999,
            currency: '₹',
            paidBy: 'Rohan',
            splitWith: [me, 'Rohan'],
            splits: {me: 499.5, 'Rohan': 499.5},
            categoryItem: ExpenseCategory.findItemByName('wifi'),
            date: now.subtract(const Duration(minutes: 15)),
          ),
        ],
      ),
    ];

    for (final g in dummyGroups) {
      await groupsProvider.addGroup(g);
      for (final e in g.expenses) {
        activityProvider.logActivity(
          g.id,
          '${e.paidBy} added ${e.description} (${e.currency}${e.amount.toStringAsFixed(2)})',
          expenseId: e.id,
          type: 'expense_added',
          groupName: g.name,
          targetName: e.description,
          amount: e.amount,
          currency: e.currency,
          actorName: e.paidBy,
        );
      }
    }

    FeedbackService.playExpenseAdded();
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seeded 2 demo groups with sample expenses')),
      );
    }
  }

  Future<void> _factoryReset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Factory Reset Local Storage?'),
        content: const Text(
          'This clears all locally stored groups, activities, and preferences.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Reset', style: TextStyle(color: Color(0xFFEF4444))),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    FeedbackService.heavyImpact();
    await StorageService.clear();
    if (!mounted) return;
    context.read<ActivityProvider>().clearAllData();
    await context.read<GroupsProvider>().refreshAndSortGroups();
    if (mounted) {
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Local storage cleared')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mq = MediaQuery.of(context);
    final storageEntries = StorageService.dumpAll().entries.where((e) {
      if (_filter.trim().isEmpty) return true;
      return e.key.toLowerCase().contains(_filter.trim().toLowerCase());
    }).toList();

    final groupsCount = context.watch<GroupsProvider>().groups.length;
    final activityCount = context.watch<ActivityProvider>().activities.length;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        titleSpacing: 24,
        title: Row(
          children: [
            Container(
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(
                color: theme.dividerColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface, size: 22),
                onPressed: () {
                  FeedbackService.lightImpact();
                  Navigator.of(context).pop();
                },
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Developer Debug Menu',
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(
            color: theme.dividerColor,
            height: 1.0,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _SectionCard(
            title: 'TEST NOTIFICATIONS',
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _TestNotifButton(
                  label: 'Expense Added',
                  icon: Icons.receipt_long_rounded,
                  onTap: () => _sendTestNotification(
                    AppNotificationType.expense,
                    'New Expense in Goa Trip',
                    'Anupam added Dinner (₹640.00)',
                  ),
                ),
                _TestNotifButton(
                  label: 'Payment Settled',
                  icon: Icons.check_circle_rounded,
                  onTap: () => _sendTestNotification(
                    AppNotificationType.settlement,
                    'Payment Received',
                    'Pritam paid you ₹130.00 for Bus',
                  ),
                ),
                _TestNotifButton(
                  label: 'Payment Reminder',
                  icon: Icons.alarm_rounded,
                  onTap: () => _sendTestNotification(
                    AppNotificationType.reminder,
                    'Settlement Reminder',
                    'Reminder: You owe ₹250.00 to Anupam',
                  ),
                ),
                _TestNotifButton(
                  label: 'Group Invite',
                  icon: Icons.group_add_rounded,
                  onTap: () => _sendTestNotification(
                    AppNotificationType.invite,
                    'Group Invitation',
                    'You were invited to join Silchar',
                  ),
                ),
                _TestNotifButton(
                  label: 'Comment / Mention',
                  icon: Icons.chat_bubble_rounded,
                  onTap: () => _sendTestNotification(
                    AppNotificationType.comment,
                    'New Comment',
                    'Anupam commented: "Check the split!"',
                  ),
                ),
                _TestNotifButton(
                  label: 'Send All Types',
                  icon: Icons.notifications_active_rounded,
                  isPrimary: true,
                  onTap: _sendAllTestNotifications,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: 'DEVICE & APP METRICS',
            child: Column(
              children: [
                _MetricRow('Viewport', '${mq.size.width.toStringAsFixed(0)} x ${mq.size.height.toStringAsFixed(0)} dp'),
                _MetricRow('Pixel Ratio', mq.devicePixelRatio.toStringAsFixed(2)),
                _MetricRow('Theme Brightness', theme.brightness.name),
                _MetricRow('Groups Cached', '$groupsCount'),
                _MetricRow('Activities Cached', '$activityCount'),
                _MetricRow('App Lock Enabled', '${AppLockService.isAppLockEnabled()}'),
                _MetricRow('Sound / Haptics', '${FeedbackService.isSoundEnabled} / ${FeedbackService.isHapticsEnabled}'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: 'QUICK ACTIONS',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ElevatedButton.icon(
                  onPressed: _seedDummyData,
                  icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
                  label: const Text('Seed Dummy Data'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.brandColor,
                    foregroundColor: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                OutlinedButton.icon(
                  onPressed: _factoryReset,
                  icon: const Icon(Icons.delete_forever_outlined, size: 18, color: Color(0xFFEF4444)),
                  label: const Text(
                    'Reset Local Storage',
                    style: TextStyle(color: Color(0xFFEF4444)),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: 'STORAGE INSPECTOR (${storageEntries.length})',
            child: Column(
              children: [
                TextField(
                  decoration: const InputDecoration(
                    hintText: 'Filter keys...',
                    prefixIcon: Icon(Icons.search, size: 18),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _filter = v),
                ),
                const SizedBox(height: 12),
                for (final entry in storageEntries)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 2,
                          child: Text(
                            entry.key,
                            style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 3,
                          child: Text(
                            '${entry.value}',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.textTheme.bodySmall?.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;

  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.0,
              color: theme.textTheme.bodySmall?.color,
            ),
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _TestNotifButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final bool isPrimary;

  const _TestNotifButton({
    required this.label,
    required this.icon,
    required this.onTap,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(
        icon,
        size: 16,
        color: isPrimary ? Colors.white : AppTheme.brandColor,
      ),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: isPrimary ? Colors.white : theme.colorScheme.onSurface,
        ),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: isPrimary ? AppTheme.brandColor : theme.colorScheme.surface,
        side: BorderSide(
          color: isPrimary ? AppTheme.brandColor : theme.dividerColor,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }
}

class _MetricRow extends StatelessWidget {
  final String label;
  final String value;

  const _MetricRow(this.label, this.value);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 13)),
          Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}
