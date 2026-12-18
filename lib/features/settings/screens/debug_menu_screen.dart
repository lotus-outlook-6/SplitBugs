import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/services/android_toast_service.dart';
import 'package:splitsbug_app/core/services/app_lock_service.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/services/os_notification_service.dart';
import 'package:splitsbug_app/core/services/reminder_scheduler_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/utils/currency_formatter.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/main/screens/main_screen.dart';
import 'package:splitsbug_app/features/notifications/providers/notifications_provider.dart';
import 'package:splitsbug_app/features/settings/data/dev_dummy_pool.dart';

class DebugMenuScreen extends StatefulWidget {
  const DebugMenuScreen({super.key});

  @override
  State<DebugMenuScreen> createState() => _DebugMenuScreenState();
}

class _DebugMenuScreenState extends State<DebugMenuScreen> {
  String _searchKey = '';
  bool _busy = false;
  late bool _developerModeEnabled;
  final Set<String> _expandedStorageKeys = {};
  Map<String, dynamic> _deviceDiagnostics = {};

  @override
  void initState() {
    super.initState();
    _developerModeEnabled = StorageService.getBool('is_developer_mode') ?? true;
    _loadDeviceDiagnostics();
  }

  Future<void> _loadDeviceDiagnostics() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      final info = await const MethodChannel('com.splitsbug/permissions')
          .invokeMethod<Map<dynamic, dynamic>>('getDeviceDiagnostics');
      if (info != null && mounted) {
        setState(() {
          _deviceDiagnostics = Map<String, dynamic>.from(info);
        });
      }
    } catch (_) {}
  }

  String get _meDisplay {
    final myName = StorageService.getString('user_name');
    final display = (myName != null && myName.trim().isNotEmpty) ? myName.trim() : 'Test User';
    return '$display (You)';
  }

  Future<bool> _confirmAction({
    required String title,
    required String message,
    required String confirmLabel,
    bool isDestructive = false,
  }) async {
    FeedbackService.lightImpact();
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final onSurface = theme.colorScheme.onSurface;
        final secondary = theme.textTheme.bodySmall?.color ?? Colors.grey;

        return Dialog(
          backgroundColor: theme.cardColor,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: theme.dividerColor),
          ),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: (isDestructive ? AppTheme.dangerColor : AppTheme.brandColor)
                            .withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(11),
                      ),
                      child: Icon(
                        isDestructive ? Icons.warning_amber_rounded : Icons.code_rounded,
                        color: isDestructive ? AppTheme.dangerColor : AppTheme.brandColor,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        title,
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  message,
                  style: TextStyle(fontSize: 13.5, color: secondary, height: 1.45),
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          FeedbackService.lightImpact();
                          Navigator.pop(ctx, false);
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          side: BorderSide(color: theme.dividerColor),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          foregroundColor: onSurface,
                        ),
                        child: const Text('Cancel', style: TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: () {
                          FeedbackService.mediumImpact();
                          Navigator.pop(ctx, true);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              isDestructive ? AppTheme.dangerColor : AppTheme.brandColor,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: Text(confirmLabel, style: const TextStyle(fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
    return confirmed == true;
  }

  Future<void> _handleToggleDeveloperMode(bool enabled) async {
    if (enabled) {
      FeedbackService.selectionClick();
      await StorageService.setBool('is_developer_mode', true);
      if (mounted) setState(() => _developerModeEnabled = true);
      return;
    }

    final confirmed = await _confirmAction(
      title: 'Turn off Developer Mode?',
      message:
          'This hides Developer Hub from Account Settings. You will need to tap v1.0.0 again to re-enable it.',
      confirmLabel: 'Turn Off',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    await StorageService.setBool('is_developer_mode', false);
    if (!mounted) return;
    setState(() => _developerModeEnabled = false);
    Navigator.of(context).pop();
  }

  Future<GroupModel> _getOrCreatePersistentTestGroup() async {
    final groupsProvider = context.read<GroupsProvider>();
    final activityProvider = context.read<ActivityProvider>();
    final activeId = DevDummyPool.getActiveTestGroupId();

    if (activeId != null) {
      for (final g in groupsProvider.groups) {
        if (g.id == activeId) return g;
      }
    }

    var indices = await DevDummyPool.pickAndConsumeRandomIndices(1);
    final int chosenIndex =
        indices.isNotEmpty ? indices.first : Random().nextInt(DevDummyPool.poolSize);
    final group = DevDummyPool.buildPoolGroup(chosenIndex, _meDisplay);

    await groupsProvider.addGroup(group);
    await DevDummyPool.setActiveTestGroupId(group.id);

    for (final exp in group.expenses) {
      final isPay = exp.description.toLowerCase() == 'payment';
      activityProvider.logActivity(
        group.id,
        isPay
            ? '${exp.paidBy} paid ${exp.splitWith.isNotEmpty ? exp.splitWith.first : ''} ${exp.currency}${exp.amount.toStringAsFixed(2)}'
            : '${exp.paidBy} added ${exp.description} (${exp.currency}${exp.amount.toStringAsFixed(2)})',
        expenseId: exp.id,
        type: isPay ? 'payment_settled' : 'expense_added',
        groupName: group.name,
        targetName: exp.description,
        amount: exp.amount,
        currency: exp.currency,
        actorName: exp.paidBy,
      );
    }

    return group;
  }

  String _firstName(String name) {
    final cleaned = name.replaceAll('(You)', '').trim();
    if (cleaned.isEmpty) return 'Alex';
    return cleaned.split(RegExp(r'\s+')).first;
  }

  String _truncateMsg(String text, {int maxLen = 48}) {
    final t = text.trim();
    if (t.length <= maxLen) return t;
    return '${t.substring(0, maxLen - 3)}...';
  }

  Future<void> _sendSingleTestNotification(AppNotificationType type) async {
    final confirmed = await _confirmAction(
      title: 'Send Test Notification?',
      message:
          'Sends a ${type.name} notification linked to your active Developer test group.',
      confirmLabel: 'Send',
    );
    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    try {
      final notifProvider = context.read<NotificationsProvider>();
      final group = await _getOrCreatePersistentTestGroup();
      final symbol = CurrencyFormatter.extractSymbol(group.currency);
      final peer = group.members.length > 1 ? _firstName(group.members[1]) : 'Alex';
      final expense = group.expenses.isNotEmpty ? group.expenses.first : null;
      final comment = group.comments.isNotEmpty ? group.comments.last : null;

      late String title;
      late String body;
      String? expenseId;

      switch (type) {
        case AppNotificationType.expense:
          title = 'New Expense';
          body = expense != null
              ? '${_firstName(expense.paidBy)} added ${_truncateMsg(expense.description, maxLen: 26)} · ${CurrencyFormatter.format(expense.amount, symbol: symbol)}'
              : '$peer added Dinner · ${CurrencyFormatter.format(640, symbol: symbol)}';
          expenseId = expense?.id;
          break;
        case AppNotificationType.settlement:
          title = 'Payment Settled';
          body = '$peer paid you ${CurrencyFormatter.format(130, symbol: symbol)}';
          break;
        case AppNotificationType.reminder:
          title = 'Payment Reminder';
          body = 'Pay ${CurrencyFormatter.format(250, symbol: symbol)} to $peer';
          break;
        case AppNotificationType.invite:
          title = 'Group Invite';
          body = '$peer invited you to ${group.name}';
          break;
        case AppNotificationType.comment:
          title = 'New Comment';
          final cAuthor = comment != null ? _firstName(comment.authorName) : peer;
          final cText = comment != null ? comment.text : 'Check the split!';
          body = '$cAuthor: ${_truncateMsg(cText)}';
          break;
      }

      await notifProvider.pushNotification(
        type: type,
        title: title,
        body: body,
        groupId: group.id,
        groupName: group.name,
        expenseId: expenseId,
        isDeveloper: true,
      );
      FeedbackService.playNotificationChime();

      if (!mounted) return;
      await AndroidToastService.show(context, 'Sent to ${group.name}');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sendAllTestNotifications() async {
    final confirmed = await _confirmAction(
      title: 'Send All 5 Notification Types?',
      message:
          'Pushes Expense, Settlement, Reminder, Invite, and Comment notifications targeted to your Developer test group.',
      confirmLabel: 'Send All',
    );
    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    try {
      final notifProvider = context.read<NotificationsProvider>();
      final group = await _getOrCreatePersistentTestGroup();
      final symbol = CurrencyFormatter.extractSymbol(group.currency);
      final peer = group.members.length > 1 ? _firstName(group.members[1]) : 'Alex';
      final expense = group.expenses.isNotEmpty ? group.expenses.first : null;
      final comment = group.comments.isNotEmpty ? group.comments.last : null;

      await notifProvider.pushNotification(
        type: AppNotificationType.expense,
        title: 'New Expense',
        body: expense != null
            ? '${_firstName(expense.paidBy)} added ${_truncateMsg(expense.description, maxLen: 26)} · ${CurrencyFormatter.format(expense.amount, symbol: symbol)}'
            : '$peer added Lunch · ${CurrencyFormatter.format(420, symbol: symbol)}',
        groupId: group.id,
        groupName: group.name,
        expenseId: expense?.id,
        isDeveloper: true,
      );
      await notifProvider.pushNotification(
        type: AppNotificationType.settlement,
        title: 'Payment Settled',
        body: '$peer paid you ${CurrencyFormatter.format(180, symbol: symbol)}',
        groupId: group.id,
        groupName: group.name,
        isDeveloper: true,
      );
      await notifProvider.pushNotification(
        type: AppNotificationType.reminder,
        title: 'Payment Reminder',
        body: 'Pay ${CurrencyFormatter.format(250, symbol: symbol)} to $peer',
        groupId: group.id,
        groupName: group.name,
        isDeveloper: true,
      );
      await notifProvider.pushNotification(
        type: AppNotificationType.invite,
        title: 'Group Invite',
        body: '$peer invited you to ${group.name}',
        groupId: group.id,
        groupName: group.name,
        isDeveloper: true,
      );
      await notifProvider.pushNotification(
        type: AppNotificationType.comment,
        title: 'New Comment',
        body:
            '${comment != null ? _firstName(comment.authorName) : peer}: ${_truncateMsg(comment?.text ?? "Check the split!")}',
        groupId: group.id,
        groupName: group.name,
        isDeveloper: true,
      );

      FeedbackService.playNotificationChime();
      if (!mounted) return;
      await AndroidToastService.show(context, 'Sent all 5 notifications');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _seedDummyData() async {
    final remaining = DevDummyPool.remainingCount();
    final confirmed = await _confirmAction(
      title: 'Seed Demo Groups?',
      message: remaining == 0
          ? 'All demo groups from the pool have already been seeded. Tap Reset Pooled Data & Groups first.'
          : 'Dumps 3 unused demo groups and syncs their notifications.',
      confirmLabel: remaining == 0 ? 'OK' : 'Seed',
    );
    if (!confirmed || !mounted || remaining == 0) return;

    setState(() => _busy = true);
    try {
      final groupsProvider = context.read<GroupsProvider>();
      final activityProvider = context.read<ActivityProvider>();
      final notifProvider = context.read<NotificationsProvider>();

      final indices = await DevDummyPool.pickAndConsumeRandomIndices(3);
      for (final idx in indices) {
        final g = DevDummyPool.buildPoolGroup(idx, _meDisplay);
        await groupsProvider.addGroup(g);

        for (final exp in g.expenses) {
          final isPay = exp.description.toLowerCase() == 'payment';
          activityProvider.logActivity(
            g.id,
            isPay
                ? '${exp.paidBy} paid ${exp.splitWith.isNotEmpty ? exp.splitWith.first : ''} ${exp.currency}${exp.amount.toStringAsFixed(2)}'
                : '${exp.paidBy} added ${exp.description} (${exp.currency}${exp.amount.toStringAsFixed(2)})',
            expenseId: exp.id,
            type: isPay ? 'payment_settled' : 'expense_added',
            groupName: g.name,
            targetName: exp.description,
            amount: exp.amount,
            currency: exp.currency,
            actorName: exp.paidBy,
          );
        }

        await DevDummyPool.pushSyncedNotificationsForGroup(g, notifProvider);
      }

      await ReminderSchedulerService.syncReminders(
        groupsProvider.groups,
        notifProvider,
      );

      FeedbackService.playExpenseAdded();
      if (!mounted) return;
      await AndroidToastService.show(context, 'Seeded ${indices.length} demo groups');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Clears ONLY developer-generated groups, their activities & notifications, and resets pool history.
  /// Preserves all user-created groups, activities, and logged-in state.
  Future<void> _resetPooledDataOnly() async {
    final confirmed = await _confirmAction(
      title: 'Reset Pooled Data & Groups?',
      message:
          'Deletes only developer-generated demo groups, their activities, and notifications. User-created groups and your session remain untouched.',
      confirmLabel: 'Reset Pooled Data',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    try {
      final groupsProvider = context.read<GroupsProvider>();
      final activityProvider = context.read<ActivityProvider>();
      final notifProvider = context.read<NotificationsProvider>();

      final removedIds = await groupsProvider.removeDeveloperGroups();
      activityProvider.removeActivitiesByGroupIds(removedIds);
      await notifProvider.removeDeveloperNotifications(removedIds);
      await DevDummyPool.clearPoolStateOnly();

      await ReminderSchedulerService.syncReminders(
        groupsProvider.groups,
        notifProvider,
      );

      FeedbackService.heavyImpact();
      if (!mounted) return;
      await AndroidToastService.show(context, 'Pooled developer data cleared');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Wipes ALL local storage across the entire app (including user-made & developer-made groups & accounts).
  Future<void> _resetEntireAppLocalStorage() async {
    final confirmed = await _confirmAction(
      title: 'Reset App Local Storage?',
      message:
          'Factory resets the entire app local storage, deleting all user-created and developer-created groups, activities, notifications, and accounts.',
      confirmLabel: 'Wipe Everything',
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;

    setState(() => _busy = true);
    try {
      await OsNotificationService.cancelAllScheduled();
      await StorageService.clear();

      if (!mounted) return;
      context.read<GroupsProvider>().clearAllData();
      context.read<ActivityProvider>().clearAllData();
      await context.read<NotificationsProvider>().clearAll();

      MainScreen.hasFinishedInitialSplash = false;
      MainScreen.showSplashFromLogin = false;
      AppLockService.reset();

      FeedbackService.heavyImpact();
      if (!mounted) return;
      context.go('/welcome');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _copyStorageEntry(String key, String value) async {
    await Clipboard.setData(ClipboardData(text: '$key: $value'));
    FeedbackService.mediumImpact();
    if (!mounted) return;
    await AndroidToastService.showClipboardFeedback(context, 'Copied to clipboard');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final onSurface = cs.onSurface;
    final secondary = theme.textTheme.bodySmall?.color ?? Colors.grey;
    final mq = MediaQuery.of(context);
    final physWidth = (mq.size.width * mq.devicePixelRatio).round();
    final physHeight = (mq.size.height * mq.devicePixelRatio).round();

    final groups = context.watch<GroupsProvider>().groups;
    final activityCount = context.watch<ActivityProvider>().activities.length;
    final activeUserEmail = StorageService.getString('user_email') ?? 'Not signed in';

    final activeTestId = DevDummyPool.getActiveTestGroupId();
    GroupModel? activeTestGroup;
    if (activeTestId != null) {
      for (final g in groups) {
        if (g.id == activeTestId) {
          activeTestGroup = g;
          break;
        }
      }
    }

    final allStorage = StorageService.dumpAll();
    final filteredKeys = allStorage.keys
        .where((k) => _searchKey.isEmpty || k.toLowerCase().contains(_searchKey.toLowerCase()))
        .toList();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leadingWidth: 74,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: Center(
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.cardColor,
                border: Border.all(color: theme.dividerColor),
              ),
              clipBehavior: Clip.antiAlias,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    FeedbackService.lightImpact();
                    Navigator.of(context).pop();
                  },
                  child: Icon(Icons.arrow_back, color: onSurface, size: 20),
                ),
              ),
            ),
          ),
        ),
        titleSpacing: 14,
        title: Row(
          children: [
            Text(
              'Developer Hub',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: onSurface,
                letterSpacing: -0.2,
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppTheme.brandColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Text(
                'DEV',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.brandColor,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: Switch.adaptive(
              value: _developerModeEnabled,
              activeThumbColor: AppTheme.brandColor,
              onChanged: _handleToggleDeveloperMode,
            ),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: theme.dividerColor),
        ),
      ),
      body: ListView(
        padding: EdgeInsets.fromLTRB(
          16,
          16,
          16,
          28 + mq.padding.bottom,
        ),
        children: [
          // Quick Actions Card
          _SectionCard(
            title: 'POOL & DATA ACTIONS',
            child: Column(
              children: [
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _busy ? null : _seedDummyData,
                    icon: const Icon(Icons.archive_outlined, size: 18),
                    label: const Text(
                      'Seed Demo Groups',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.brandColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    onPressed: _busy ? null : _resetPooledDataOnly,
                    icon: const _SlashedArchiveIcon(color: AppTheme.dangerColor, size: 18),
                    label: const Text(
                      'Reset Pooled Data & Groups',
                      style: TextStyle(color: AppTheme.dangerColor, fontWeight: FontWeight.w600),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: AppTheme.dangerColor.withValues(alpha: 0.45)),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Test Notifications Card
          _SectionCard(
            title: 'TEST NOTIFICATIONS',
            subtitle: activeTestGroup != null
                ? 'Targeted at: ${activeTestGroup.name} · Developer'
                : 'Auto-links a random pool group on send (reused until deleted)',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    _TestNotifButton(
                      label: 'Expense Added',
                      icon: Icons.receipt_long_rounded,
                      accent: AppTheme.brandColor,
                      onTap: () => _sendSingleTestNotification(AppNotificationType.expense),
                    ),
                    _TestNotifButton(
                      label: 'Payment Settled',
                      icon: Icons.check_circle_rounded,
                      accent: const Color(0xFF10B981),
                      onTap: () => _sendSingleTestNotification(AppNotificationType.settlement),
                    ),
                    _TestNotifButton(
                      label: 'Payment Reminder',
                      icon: Icons.alarm_rounded,
                      accent: const Color(0xFFF59E0B),
                      onTap: () => _sendSingleTestNotification(AppNotificationType.reminder),
                    ),
                    _TestNotifButton(
                      label: 'Group Invite',
                      icon: Icons.group_add_rounded,
                      accent: const Color(0xFF3B82F6),
                      onTap: () => _sendSingleTestNotification(AppNotificationType.invite),
                    ),
                    _TestNotifButton(
                      label: 'Comment',
                      icon: Icons.chat_bubble_rounded,
                      accent: const Color(0xFFEC4899),
                      onTap: () => _sendSingleTestNotification(AppNotificationType.comment),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: _busy ? null : _sendAllTestNotifications,
                    icon: const Icon(Icons.notifications_active_rounded, size: 18),
                    label: const Text(
                      'Send All Types',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.brandColor,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // System & Diagnostics Card
          _SectionCard(
            title: 'SYSTEM & DIAGNOSTICS',
            child: Column(
              children: [
                _MetricRow(
                  'Device',
                  _deviceDiagnostics.isNotEmpty
                      ? '${_deviceDiagnostics['deviceModel']} (${_deviceDiagnostics['deviceType']})'
                      : (kIsWeb
                          ? 'Web Browser'
                          : '${defaultTargetPlatform.name} (${mq.size.shortestSide >= 600 ? 'Tablet' : 'Phone'})'),
                ),
                _MetricRow(
                  'OS Version',
                  _deviceDiagnostics['osVersion']?.toString() ?? defaultTargetPlatform.name,
                ),
                _MetricRow('Viewport (dp)', '${mq.size.width.toStringAsFixed(0)} × ${mq.size.height.toStringAsFixed(0)} dp'),
                _MetricRow('Screen Resolution', '$physWidth × $physHeight px'),
                _MetricRow('Pixel Ratio', mq.devicePixelRatio.toStringAsFixed(2)),
                _MetricRow('Theme Brightness', theme.brightness.name),
                _MetricRow('Active User', activeUserEmail),
                _MetricRow(
                  'Notification Perm',
                  _deviceDiagnostics.containsKey('notificationsGranted')
                      ? (_deviceDiagnostics['notificationsGranted'] == true ? 'Granted' : 'Denied')
                      : 'N/A',
                ),
                _MetricRow(
                  'Vibration Perm',
                  _deviceDiagnostics.containsKey('vibrateGranted')
                      ? (_deviceDiagnostics['vibrateGranted'] == true ? 'Granted' : 'Denied')
                      : 'N/A',
                ),
                _MetricRow(
                  'Test Dev Group',
                  activeTestGroup != null
                      ? '${activeTestGroup.name} ($physWidth × $physHeight px)'
                      : 'None assigned yet',
                ),
                _MetricRow('Groups / Activities', '${groups.length} / $activityCount'),
                _MetricRow('App Lock Enabled', '${AppLockService.isAppLockEnabled()}'),
                _MetricRow('Sound / Haptics', '${FeedbackService.isSoundEnabled} / ${FeedbackService.isHapticsEnabled}'),
              ],
            ),
          ),

          // Storage Inspector (ALL keys, each own hitbox, >100 chars truncated to 97 + ..., expandable, long-press to copy)
          _SectionCard(
            title: 'STORAGE INSPECTOR (${filteredKeys.length})',
            subtitle: 'Tap arrow to expand long values • Press & hold any entry to copy',
            child: Column(
              children: [
                TextField(
                  onChanged: (v) => setState(() => _searchKey = v),
                  style: TextStyle(fontSize: 13.5, color: onSurface),
                  decoration: InputDecoration(
                    hintText: 'Filter keys...',
                    prefixIcon: Icon(Icons.search, size: 18, color: secondary),
                    isDense: true,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: BorderSide(color: theme.dividerColor),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                if (filteredKeys.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text('No matching keys', style: TextStyle(fontSize: 13, color: secondary)),
                  )
                else
                  ...filteredKeys.map((key) {
                    final raw = '${allStorage[key]}';
                    final isLong = raw.length > 100;
                    final isExpanded = _expandedStorageKeys.contains(key);
                    final displayVal = (isLong && !isExpanded)
                        ? '${raw.substring(0, 97)}...'
                        : raw;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(
                        color: theme.scaffoldBackgroundColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: theme.dividerColor),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          onTap: isLong
                              ? () {
                                  FeedbackService.selectionClick();
                                  setState(() {
                                    if (isExpanded) {
                                      _expandedStorageKeys.remove(key);
                                    } else {
                                      _expandedStorageKeys.add(key);
                                    }
                                  });
                                }
                              : null,
                          onLongPress: () => _copyStorageEntry(key, raw),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        key,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: onSurface,
                                        ),
                                      ),
                                    ),
                                    if (isLong) ...[
                                      const SizedBox(width: 8),
                                      AnimatedRotation(
                                        turns: isExpanded ? 0.5 : 0.0,
                                        duration: const Duration(milliseconds: 220),
                                        curve: Curves.easeOutCubic,
                                        child: Icon(
                                          Icons.keyboard_arrow_down_rounded,
                                          size: 20,
                                          color: secondary,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                const SizedBox(height: 4),
                                AnimatedSize(
                                  duration: const Duration(milliseconds: 220),
                                  curve: Curves.easeOutCubic,
                                  alignment: Alignment.topLeft,
                                  child: Text(
                                    displayVal,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: secondary,
                                      height: 1.4,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }),
              ],
            ),
          ),

          // Full Wipe Button Below Storage Inspector
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _busy ? null : _resetEntireAppLocalStorage,
              icon: const Icon(Icons.delete_forever_outlined, size: 20),
              label: const Text(
                'Reset App Local Storage',
                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.dangerColor,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Renders the dump/archive icon with a clean diagonal `\` slash on top in matching red.
class _SlashedArchiveIcon extends StatelessWidget {
  final Color color;
  final double size;

  const _SlashedArchiveIcon({required this.color, this.size = 18});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size + 2,
      height: size + 2,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(Icons.archive_outlined, color: color, size: size),
          CustomPaint(
            size: Size(size + 2, size + 2),
            painter: _DiagonalSlashPainter(color: color),
          ),
        ],
      ),
    );
  }
}

class _DiagonalSlashPainter extends CustomPainter {
  final Color color;

  const _DiagonalSlashPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.9
      ..strokeCap = StrokeCap.round;
    // Top-left to bottom-right diagonal slash `\`
    canvas.drawLine(
      Offset(size.width * 0.14, size.height * 0.14),
      Offset(size.width * 0.86, size.height * 0.86),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant _DiagonalSlashPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _SectionCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget child;

  const _SectionCard({
    required this.title,
    this.subtitle,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
              color: theme.textTheme.bodySmall?.color,
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(height: 3),
            Text(
              subtitle!,
              style: TextStyle(
                fontSize: 12,
                color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.85),
              ),
            ),
          ],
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
  final Color accent;
  final VoidCallback onTap;

  const _TestNotifButton({
    required this.label,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return OutlinedButton.icon(
      onPressed: onTap,
      icon: Icon(
        icon,
        size: 16,
        color: accent,
      ),
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurface,
        ),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: accent.withValues(alpha: 0.08),
        side: BorderSide(
          color: accent.withValues(alpha: 0.3),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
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
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
