import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:splitsbug_app/core/services/crypto_service.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/services/android_toast_service.dart';
import 'package:splitsbug_app/core/services/app_lock_service.dart';
import 'package:splitsbug_app/core/services/biometric_auth_service.dart';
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
  final Map<String, String> _expandedRawCache = {};
  final Map<String, String> _expandedFormattedCache = {};

  String _getFormattedExpandedValue(String key, String raw) {
    if (_expandedRawCache[key] == raw && _expandedFormattedCache[key] != null) {
      return _expandedFormattedCache[key]!;
    }
    String formatted = raw;
    try {
      final trimmed = raw.trim();
      if (trimmed.startsWith('{') || trimmed.startsWith('[')) {
        final decoded = jsonDecode(trimmed);
        formatted = const JsonEncoder.withIndent('  ').convert(decoded);
      }
    } catch (_) {}
    if (formatted.length > 3500) {
      final extra = formatted.length - 3500;
      formatted =
          '${formatted.substring(0, 3500)}\n\n... (+$extra more chars — press & hold card to copy full value)';
    }
    _expandedRawCache[key] = raw;
    _expandedFormattedCache[key] = formatted;
    return formatted;
  }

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
    isDestructive
        ? FeedbackService.heavyImpact()
        : FeedbackService.lightImpact();
    final confirmed = await showDialog<bool>(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      builder: (ctx) {
        final theme = Theme.of(ctx);
        final onSurface = theme.colorScheme.onSurface;
        final secondary = theme.textTheme.bodySmall?.color ?? Colors.grey;

        return Dialog(
          backgroundColor: theme.cardColor,
          surfaceTintColor: Colors.transparent,
          elevation: 8,
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(color: theme.dividerColor),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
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
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                            side: BorderSide(color: theme.dividerColor),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            foregroundColor: onSurface,
                          ),
                          child: const FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              'Cancel',
                              maxLines: 1,
                              softWrap: false,
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () {
                            isDestructive
                                ? FeedbackService.heavyImpact()
                                : FeedbackService.mediumImpact();
                            Navigator.pop(ctx, true);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor:
                                isDestructive ? AppTheme.dangerColor : AppTheme.brandColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              confirmLabel,
                              maxLines: 1,
                              softWrap: false,
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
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
            ? '${exp.paidBy} paid ${exp.splitWith.isNotEmpty ? exp.splitWith.first : ''} ${CurrencyFormatter.format(exp.amount, symbol: CurrencyFormatter.extractSymbol(exp.currency))}'
            : '${exp.paidBy} added ${exp.description} (${CurrencyFormatter.format(exp.amount, symbol: CurrencyFormatter.extractSymbol(exp.currency))})',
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
                ? '${exp.paidBy} paid ${exp.splitWith.isNotEmpty ? exp.splitWith.first : ''} ${CurrencyFormatter.format(exp.amount, symbol: CurrencyFormatter.extractSymbol(exp.currency))}'
                : '${exp.paidBy} added ${exp.description} (${CurrencyFormatter.format(exp.amount, symbol: CurrencyFormatter.extractSymbol(exp.currency))})',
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
                    onPressed: _busy
                        ? null
                        : () {
                            FeedbackService.heavyImpact();
                            _resetPooledDataOnly();
                          },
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
                    final isCredentialKey = key == 'user_password' ||
                        key == 'app_lock_passcode' ||
                        key.endsWith('__user_password') ||
                        key.endsWith('__app_lock_passcode');
                    final isPfpEmpty =
                        key == 'user_pfp_base64' && raw.trim().isEmpty;
                    final isPfpColor = key == 'user_pfp_color';
                    final parsedPfpColor =
                        isPfpColor ? int.tryParse(raw.trim()) : null;

                    var isLong = !isCredentialKey && raw.length > 100;
                    final isExpanded = _expandedStorageKeys.contains(key);
                    late final String displayVal;
                    if (isCredentialKey) {
                      final cleanCipher = raw.startsWith('enc_v1:')
                          ? raw.substring(7)
                          : raw;
                      displayVal = cleanCipher.length > 100
                          ? '${cleanCipher.substring(0, 97)}...'
                          : cleanCipher;
                    } else if (isPfpEmpty) {
                      displayVal = '<null: image_buffer_empty (0 bytes)>';
                    } else if (parsedPfpColor != null) {
                      final hex = parsedPfpColor
                          .toRadixString(16)
                          .toUpperCase()
                          .padLeft(8, '0');
                      displayVal = '#$hex · $raw';
                    } else if (isLong && isExpanded) {
                      displayVal = _getFormattedExpandedValue(key, raw);
                    } else {
                      displayVal = (isLong && !isExpanded)
                          ? '${raw.substring(0, 97)}...'
                          : raw;
                    }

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
                          onTap: isCredentialKey
                              ? () {
                                  FeedbackService.selectionClick();
                                  _showCredentialDecryptSheet(
                                      context, key, raw);
                                }
                              : isLong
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
                          onLongPress: () => _copyStorageEntry(
                            key,
                            isCredentialKey && raw.startsWith('enc_v1:')
                                ? raw.substring(7)
                                : raw,
                          ),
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
                                  child: (isLong && isExpanded)
                                      ? Container(
                                          width: double.infinity,
                                          constraints: const BoxConstraints(maxHeight: 220),
                                          margin: const EdgeInsets.only(top: 4),
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: theme.cardColor,
                                            borderRadius: BorderRadius.circular(8),
                                            border: Border.all(
                                              color: theme.dividerColor.withValues(alpha: 0.75),
                                            ),
                                          ),
                                          child: Scrollbar(
                                            thumbVisibility: true,
                                            child: SingleChildScrollView(
                                              physics: const BouncingScrollPhysics(),
                                              child: Text(
                                                displayVal,
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontFamily: 'monospace',
                                                  color: secondary,
                                                  height: 1.4,
                                                ),
                                              ),
                                            ),
                                          ),
                                        )
                                      : Text(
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
              onPressed: _busy
                  ? null
                  : () {
                      FeedbackService.heavyImpact();
                      _resetEntireAppLocalStorage();
                    },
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

void _showCredentialDecryptSheet(
  BuildContext context,
  String storageKey,
  String rawValue,
) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    enableDrag: false,
    builder: (_) => _CredentialDecryptSheet(
      storageKey: storageKey,
      rawValue: rawValue,
    ),
  );
}

class _CredentialDecryptSheet extends StatefulWidget {
  final String storageKey;
  final String rawValue;

  const _CredentialDecryptSheet({
    required this.storageKey,
    required this.rawValue,
  });

  static const double compactExtent = 0.45;
  static const double normalExtent = 0.75;
  static const double peekExtent = 0.93;
  static const double fullExtent = 1.0;

  static double computeRubberExtent(double anchor, double raw) {
    final d = raw - anchor;

    if ((anchor - compactExtent).abs() < 0.01) {
      if (d >= 0) {
        if (d <= 0.10) {
          return (compactExtent + d * 0.40).clamp(0.0, 1.0);
        }
        if (d <= 0.30) {
          return (compactExtent + 0.10 * 0.40 + (d - 0.10) * 1.05).clamp(0.0, 1.0);
        }
        return (normalExtent + (d - 0.30) * 0.75).clamp(0.0, 1.0);
      } else {
        if (d >= -0.06) {
          return (compactExtent + d * 0.50).clamp(0.10, 1.0);
        }
        return (compactExtent - 0.06 * 0.50 + (d + 0.06) * 1.05).clamp(0.10, 1.0);
      }
    }

    if ((anchor - normalExtent).abs() < 0.01) {
      if (d >= 0) {
        if (d <= 0.11) {
          return (normalExtent + d * 0.35).clamp(0.0, 1.0);
        }
        if (d <= 0.25) {
          return (normalExtent + 0.11 * 0.35 + (d - 0.11) * 1.0).clamp(0.0, 1.0);
        }
        return (peekExtent + (d - 0.25) * 0.36).clamp(0.0, 1.0);
      } else {
        if (d >= -0.06) {
          return (normalExtent + d * 0.50).clamp(0.10, 1.0);
        }
        return (normalExtent - 0.06 * 0.50 + (d + 0.06) * 1.05).clamp(0.10, 1.0);
      }
    }

    if ((anchor - peekExtent).abs() < 0.01) {
      if (d >= 0) {
        return (peekExtent + d * 0.36).clamp(0.0, 1.0);
      }
      if (d >= -0.05) {
        return (peekExtent + d * 0.55).clamp(0.10, 1.0);
      }
      return (peekExtent - 0.05 * 0.55 + (d + 0.05) * 1.0).clamp(0.10, 1.0);
    }

    if (d >= 0) return 1.0;
    if (d >= -0.06) {
      return (fullExtent + d * 0.45).clamp(0.10, 1.0);
    }
    return (fullExtent - 0.06 * 0.45 + (d + 0.06) * 1.05).clamp(0.10, 1.0);
  }

  static double resolveSnapTarget({
    required double anchor,
    required double extent,
    required double velocity,
  }) {
    if ((anchor - compactExtent).abs() < 0.01) {
      if (velocity > 420 || extent < 0.31) return 0.0;
      if (velocity < -1400 && extent > 0.85) return fullExtent;
      if (velocity < -950 && extent > 0.65) return peekExtent;
      if (velocity < -500 || extent >= 0.58) return normalExtent;
      return compactExtent;
    }

    if ((anchor - normalExtent).abs() < 0.01) {
      if (velocity > 1100 && extent < 0.55) return 0.0;
      if (velocity > 420 || extent < 0.58) return compactExtent;
      if (velocity < -1400 && extent > 0.90) return fullExtent;
      if (velocity < -900 || extent >= 0.80) return peekExtent;
      return normalExtent;
    }

    if ((anchor - peekExtent).abs() < 0.01) {
      if ((velocity > 1200 && extent < 0.52) || extent < 0.32) return 0.0;
      if (velocity > 850 && extent < 0.68) return compactExtent;
      if (velocity > 350 || extent < 0.85) return normalExtent;
      if (velocity < -950 || extent >= 0.962) return fullExtent;
      return peekExtent;
    }

    if ((velocity > 1300 && extent < 0.65) || extent < 0.32) return 0.0;
    if (extent < 0.56) return compactExtent;
    if (extent < 0.79) return normalExtent;
    if (velocity > 420 || extent < 0.975) return peekExtent;
    return fullExtent;
  }

  @override
  State<_CredentialDecryptSheet> createState() =>
      _CredentialDecryptSheetState();
}

class _CredentialDecryptSheetState extends State<_CredentialDecryptSheet>
    with TickerProviderStateMixin {
  late final AnimationController _controller;
  late final AnimationController _snapAnimController;
  late Animation<double> _snapAnimation;

  double _currentExtent = _CredentialDecryptSheet.compactExtent;
  double _settledExtent = _CredentialDecryptSheet.compactExtent;
  double _dragAnchorExtent = _CredentialDecryptSheet.compactExtent;
  double _rawExtent = _CredentialDecryptSheet.compactExtent;
  bool _isPopping = false;

  bool _decrypted = false;
  bool _isUnlockTransition = false;
  bool _awaitingAppLock = false;
  bool _awaitingDeviceAuth = false;
  bool _deviceNotSecured = false;
  bool _isAuthenticatingDevice = false;
  bool _appBiometricReady = false;
  bool _biometricLockedOut = false;
  int _biometricCooldownSeconds = 0;
  Timer? _biometricCooldownTimer;
  String _appPinInput = '';
  String? _authError;
  late final AnimationController _pinShakeController;
  int _lastTickStep = -1;
  int _lastStageIndex = 0;
  late final String _plainValue;
  late final String _hashValue;

  static const _cipherChars = '0123456789ABCDEF#@*%&';
  static const _tickPattern = <String>[
    'short',
    'short',
    'heavy',
    'medium',
    'short',
    'medium',
    'short',
    'heavy',
  ];

  static const _stageColors = <Color>[
    Color(0xFF6366F1), // Indigo
    Color(0xFF0EA5E9), // Sky Blue
    Color(0xFFD946EF), // Violet Magenta
    Color(0xFFF59E0B), // Warm Amber
    Color(0xFF6366F1), // Locked brand indigo before unlock
  ];

  @override
  void initState() {
    super.initState();
    _plainValue = CryptoService.decrypt(widget.rawValue);
    _hashValue = CryptoService.digestHex(_plainValue);
    _pinShakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _snapAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    )
      ..addListener(_handleDecryptHapticTick)
      ..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          FeedbackService.playDecryptTick('medium');
          _onDecryptCompleted();
        }
      });
    _controller.forward();
  }

  Future<void> _onDecryptCompleted() async {
    if (!mounted || _decrypted) return;
    if (AppLockService.isAppLockEnabled()) {
      final support = AppLockService.isBiometricEnabled()
          ? await BiometricAuthService.checkSupport()
          : const BiometricSupportInfo(
              available: false,
              enrolled: false,
              reason: 'disabled',
            );
      if (!mounted) return;
      final lockedOut = AppLockService.isBiometricLockedOut();
      final hwCooldown =
          AppLockService.remainingBiometricHardwareCooldownSeconds();
      final bioReady =
          AppLockService.isBiometricEnabled() && support.canUse;
      setState(() {
        _awaitingAppLock = true;
        _appBiometricReady = bioReady;
        _biometricLockedOut = bioReady && lockedOut;
        _biometricCooldownSeconds =
            (bioReady && !lockedOut) ? hwCooldown : 0;
        _appPinInput = '';
        _authError = (bioReady && lockedOut)
            ? 'Fingerprint disabled after failed attempts. Enter app passcode to reset.'
            : null;
      });
      if (_currentExtent < _CredentialDecryptSheet.normalExtent) {
        _animateTo(_CredentialDecryptSheet.normalExtent);
      }
      if (!bioReady) return;
      if (lockedOut) return;
      if (hwCooldown > 0) {
        _startSheetBiometricCooldownWatcher();
        return;
      }
      await Future.delayed(const Duration(milliseconds: 200));
      if (mounted &&
          _awaitingAppLock &&
          !_biometricLockedOut &&
          _biometricCooldownSeconds == 0 &&
          _appPinInput.isEmpty) {
        _triggerAppBiometricGate();
      }
    } else {
      setState(() {
        _awaitingDeviceAuth = true;
        _deviceNotSecured = false;
        _authError = null;
      });
      _verifyDeviceOwnerToReveal();
    }
  }

  void _startSheetBiometricCooldownWatcher() {
    _biometricCooldownTimer?.cancel();
    final initial = AppLockService.remainingBiometricHardwareCooldownSeconds();
    if (initial <= 0) {
      if (mounted) {
        setState(() => _biometricCooldownSeconds = 0);
      }
      return;
    }
    setState(() {
      _biometricCooldownSeconds = initial;
      _authError =
          'Phone sensor cooling down (${initial}s). Enter passcode or wait.';
    });
    _biometricCooldownTimer =
        Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || !_awaitingAppLock || _biometricLockedOut || _decrypted) {
        timer.cancel();
        return;
      }
      final remaining =
          AppLockService.remainingBiometricHardwareCooldownSeconds();
      if (remaining <= 0) {
        timer.cancel();
        setState(() {
          _biometricCooldownSeconds = 0;
          _authError = null;
        });
        if (_appPinInput.isEmpty && !_isAuthenticatingDevice) {
          _triggerAppBiometricGate();
        }
      } else {
        setState(() {
          _biometricCooldownSeconds = remaining;
          _authError =
              'Phone sensor cooling down (${remaining}s). Enter passcode or wait.';
        });
      }
    });
  }

  Future<void> _triggerAppBiometricGate() async {
    if (!_appBiometricReady || _isAuthenticatingDevice || !_awaitingAppLock) {
      return;
    }
    if (_biometricLockedOut || AppLockService.isBiometricLockedOut()) {
      FeedbackService.heavyImpact();
      setState(() {
        _biometricLockedOut = true;
        _authError =
            'Fingerprint disabled. Enter your app passcode to reset it.';
      });
      return;
    }
    final hwCooldown = AppLockService.remainingBiometricHardwareCooldownSeconds();
    if (hwCooldown > 0) {
      FeedbackService.lightImpact();
      _startSheetBiometricCooldownWatcher();
      return;
    }
    setState(() {
      _isAuthenticatingDevice = true;
      _authError = null;
    });
    final res = await BiometricAuthService.authenticate(
      title: 'Unlock SplitBugs Credential',
      subtitle: 'Touch the fingerprint sensor to verify app lock',
      negativeText: 'Use PIN',
    );
    if (!mounted) return;
    setState(() => _isAuthenticatingDevice = false);
    if (res.success) {
      _biometricCooldownTimer?.cancel();
      AppLockService.clearBiometricLockout();
      _completeUnlockAndReveal();
    } else if (!res.cancelled && res.error != null) {
      FeedbackService.heavyImpact();
      if (res.isLockout && AppLockService.wasBiometricResetByPasscodeRecently()) {
        AppLockService.recordBiometricLockout();
        AppLockService.resetBiometricsAfterPasscode();
        _startSheetBiometricCooldownWatcher();
      } else {
        AppLockService.recordBiometricLockout();
        _biometricCooldownTimer?.cancel();
        setState(() {
          _biometricLockedOut = true;
          _biometricCooldownSeconds = 0;
          _authError = '${res.error!} Enter app passcode to reset.';
        });
      }
    }
  }

  void _onAppPinDigit(String digit) {
    if (!_awaitingAppLock || _isUnlockTransition || _appPinInput.length >= 4) {
      return;
    }
    FeedbackService.selectionClick();
    setState(() {
      _appPinInput += digit;
      _authError = null;
    });
    if (_appPinInput.length == 4) {
      if (AppLockService.verifyPasscode(_appPinInput)) {
        _biometricCooldownTimer?.cancel();
        AppLockService.resetBiometricsAfterPasscode();
        _completeUnlockAndReveal();
      } else {
        FeedbackService.heavyImpact();
        _pinShakeController.forward(from: 0.0);
        setState(() {
          _appPinInput = '';
          _authError = 'Incorrect app passcode. Try again.';
        });
      }
    }
  }

  void _onAppPinBackspace() {
    if (!_awaitingAppLock || _isUnlockTransition || _appPinInput.isEmpty) {
      return;
    }
    FeedbackService.selectionClick();
    setState(() {
      _appPinInput = _appPinInput.substring(0, _appPinInput.length - 1);
      _authError = null;
    });
  }

  Future<void> _completeUnlockAndReveal() async {
    if (_isUnlockTransition || _decrypted) return;
    FeedbackService.mediumImpact();
    setState(() {
      _isUnlockTransition = true;
      _awaitingAppLock = false;
      _awaitingDeviceAuth = false;
      _authError = null;
    });
    await Future.delayed(const Duration(milliseconds: 500));
    if (!mounted) return;
    setState(() {
      _isUnlockTransition = false;
      _decrypted = true;
    });
    if ((_settledExtent - _CredentialDecryptSheet.normalExtent).abs() < 0.05) {
      _animateTo(_CredentialDecryptSheet.compactExtent);
    }
  }

  Future<void> _verifyDeviceOwnerToReveal() async {
    if (_decrypted || _isAuthenticatingDevice) return;
    final isPasscode = widget.storageKey.contains('passcode');
    final label = isPasscode ? 'passcode' : 'password';
    setState(() {
      _isAuthenticatingDevice = true;
      _deviceNotSecured = false;
      _authError = null;
    });

    final res = await BiometricAuthService.authenticateDeviceOwner(
      title: 'Device Lock Verification',
      subtitle: 'Verify with your phone fingerprint or device PIN to reveal $label',
    );
    if (!mounted) return;
    setState(() {
      _isAuthenticatingDevice = false;
    });

    if (res.success) {
      await _completeUnlockAndReveal();
    } else if (res.notSecured) {
      FeedbackService.heavyImpact();
      setState(() {
        _deviceNotSecured = true;
        _authError =
            'This device is not secured. Cannot show the $label until the user is verified.';
      });
    } else {
      FeedbackService.heavyImpact();
      setState(() {
        _authError = res.cancelled
            ? 'Device verification cancelled. Tap below to unlock.'
            : (res.error ?? 'Device verification failed. Tap below to retry.');
      });
    }
  }

  void _handleDecryptHapticTick() {
    if (_decrypted || !_controller.isAnimating || !mounted) return;
    final t = _controller.value;
    // 48 steps over 6 seconds (~8 ticks/sec) synced 1-to-1 to cipher scramble steps
    final step = (t * 48).floor();
    if (step == _lastTickStep) return;
    _lastTickStep = step;

    final stage = t < 0.22
        ? 0
        : (t < 0.44 ? 1 : (t < 0.68 ? 2 : (t < 0.88 ? 3 : 4)));
    if (stage != _lastStageIndex) {
      _lastStageIndex = stage;
      FeedbackService.playDecryptTick('heavy');
      return;
    }

    final tier = _tickPattern[step % _tickPattern.length];
    FeedbackService.playDecryptTick(tier);
  }

  @override
  void dispose() {
    _biometricCooldownTimer?.cancel();
    if (_isAuthenticatingDevice) {
      BiometricAuthService.cancel();
    }
    _controller.removeListener(_handleDecryptHapticTick);
    _controller.dispose();
    _pinShakeController.dispose();
    _snapAnimController.dispose();
    super.dispose();
  }

  void _safePop() {
    if (!_isPopping && mounted && Navigator.of(context).canPop()) {
      _isPopping = true;
      Navigator.of(context).pop();
    }
  }

  void _animateTo(double targetExtent, {VoidCallback? onComplete}) {
    final start = _currentExtent;
    if (targetExtent > 0) {
      _settledExtent = targetExtent;
    }
    final Curve curve = targetExtent == 0.0
        ? Curves.easeInCubic
        : (targetExtent >= _CredentialDecryptSheet.fullExtent
            ? Curves.easeOutCubic
            : Curves.easeOutBack);
    _snapAnimation = Tween<double>(begin: start, end: targetExtent).animate(
      CurvedAnimation(parent: _snapAnimController, curve: curve),
    )..addListener(() {
        if (mounted) {
          setState(() => _currentExtent = _snapAnimation.value);
        }
      });
    _snapAnimController.forward(from: 0).then((_) {
      if (mounted) onComplete?.call();
    });
  }

  String _scrambleText(double t) {
    final step = (t * 48).floor();
    final buf = StringBuffer();
    for (int i = 0; i < 42; i++) {
      buf.write(_cipherChars[(step * 7 + i * 13) % _cipherChars.length]);
    }
    return buf.toString();
  }

  IconData _morphIconForProgress(double t) {
    if (t < 0.25) return Icons.lock_outline_rounded;
    if (t < 0.50) return Icons.shield_outlined;
    if (t < 0.75) return Icons.key_rounded;
    return Icons.lock_rounded;
  }

  Color _colorForProgress(double t) {
    final scaled = t.clamp(0.0, 1.0) * (_stageColors.length - 1);
    final idx = scaled.floor().clamp(0, _stageColors.length - 2);
    final localT = scaled - idx;
    return Color.lerp(_stageColors[idx], _stageColors[idx + 1], localT) ??
        _stageColors[0];
  }

  Future<void> _copyCardEntry(String entryKey, String entryValue) async {
    await Clipboard.setData(ClipboardData(text: '$entryKey: $entryValue'));
    FeedbackService.mediumImpact();
    if (!mounted) return;
    await AndroidToastService.showClipboardFeedback(
      context,
      'Copied to clipboard',
    );
  }

  Widget _buildInspectorResultCard({
    required BuildContext context,
    required String entryKey,
    required String entryValue,
    int staggerIndex = 0,
  }) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final secondary = theme.textTheme.bodySmall?.color ?? Colors.grey;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 360 + staggerIndex * 110),
      curve: Curves.easeOutCubic,
      builder: (context, animVal, child) => Opacity(
        opacity: animVal.clamp(0.0, 1.0),
        child: Transform.translate(
          offset: Offset(0, 12.0 * (1.0 - animVal)),
          child: child,
        ),
      ),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: theme.dividerColor.withValues(alpha: 0.85),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onLongPress: () => _copyCardEntry(entryKey, entryValue),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entryKey,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: onSurface,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    entryValue,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: secondary,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPinSheetKey(
    BuildContext context,
    String digit, {
    Widget? customChild,
    VoidCallback? onPressed,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed ?? () => _onAppPinDigit(digit),
        borderRadius: BorderRadius.circular(32),
        splashColor: AppTheme.brandColor.withValues(alpha: 0.14),
        child: Container(
          width: 58,
          height: 58,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDark
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.black.withValues(alpha: 0.04),
            border: Border.all(
              color: theme.dividerColor.withValues(alpha: 0.35),
            ),
          ),
          child: Center(
            child: customChild ??
                Text(
                  digit,
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
          ),
        ),
      ),
    );
  }

  Widget _buildInSheetAppLockKeypad(BuildContext context, String label) {
    final theme = Theme.of(context);
    final secondary = theme.textTheme.bodySmall?.color ?? Colors.grey;

    return Column(
      key: const ValueKey('app_lock_gate'),
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 4),
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppTheme.brandColor.withValues(alpha: 0.12),
          ),
          child: const Icon(
            Icons.lock_rounded,
            color: AppTheme.brandColor,
            size: 24,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Enter App Passcode',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          'Verify SplitBugs app lock to view this $label',
          style: TextStyle(fontSize: 12.5, color: secondary),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 16),
        AnimatedBuilder(
          animation: _pinShakeController,
          builder: (context, child) {
            final offsetX = sin(_pinShakeController.value * pi * 4) * 10;
            return Transform.translate(offset: Offset(offsetX, 0), child: child);
          },
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(4, (index) {
              final filled = index < _appPinInput.length;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 7),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutBack,
                  width: filled ? 15 : 14,
                  height: filled ? 15 : 14,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: filled ? AppTheme.brandColor : Colors.transparent,
                    boxShadow: filled
                        ? [
                            BoxShadow(
                              color: AppTheme.brandColor.withValues(alpha: 0.45),
                              blurRadius: 8,
                              spreadRadius: 1,
                            ),
                          ]
                        : null,
                    border: Border.all(
                      color: filled ? AppTheme.brandColor : Colors.grey.shade400,
                      width: 2,
                    ),
                  ),
                ),
              );
            }),
          ),
        ),
        const SizedBox(height: 8),
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 20),
            child: _authError != null
                ? Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text(
                      _authError!,
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.dangerColor,
                      ),
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ),
        const SizedBox(height: 10),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 260),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildPinSheetKey(context, '1'),
                  _buildPinSheetKey(context, '2'),
                  _buildPinSheetKey(context, '3'),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildPinSheetKey(context, '4'),
                  _buildPinSheetKey(context, '5'),
                  _buildPinSheetKey(context, '6'),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _buildPinSheetKey(context, '7'),
                  _buildPinSheetKey(context, '8'),
                  _buildPinSheetKey(context, '9'),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  _appBiometricReady
                      ? _buildPinSheetKey(
                          context,
                          '',
                          customChild: Opacity(
                            opacity: (_biometricLockedOut ||
                                    _biometricCooldownSeconds > 0)
                                ? 0.35
                                : 1.0,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                Icon(
                                  Icons.fingerprint_rounded,
                                  size: 25,
                                  color: _biometricLockedOut
                                      ? Colors.grey
                                      : AppTheme.brandColor,
                                ),
                                if (_biometricLockedOut)
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: Icon(
                                      Icons.lock_rounded,
                                      size: 11,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                          onPressed: () {
                            if (_biometricLockedOut) {
                              FeedbackService.heavyImpact();
                              setState(() {
                                _authError =
                                    'Fingerprint disabled. Enter your app passcode to reset it.';
                              });
                              return;
                            }
                            if (_biometricCooldownSeconds > 0) {
                              FeedbackService.lightImpact();
                              return;
                            }
                            FeedbackService.lightImpact();
                            _triggerAppBiometricGate();
                          },
                        )
                      : const SizedBox(width: 58, height: 58),
                  _buildPinSheetKey(context, '0'),
                  _buildPinSheetKey(
                    context,
                    '',
                    customChild: Icon(
                      Icons.backspace_outlined,
                      size: 20,
                      color: theme.colorScheme.onSurface,
                    ),
                    onPressed: _onAppPinBackspace,
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isPasscode = widget.storageKey.contains('passcode');
    final label = isPasscode ? 'passcode' : 'password';

    final fullScreenProgress = ((_currentExtent - _CredentialDecryptSheet.peekExtent) /
            (_CredentialDecryptSheet.fullExtent - _CredentialDecryptSheet.peekExtent))
        .clamp(0.0, 1.0);
    final topCornerRadius = 24.0 * (1.0 - fullScreenProgress);
    final statusBarHeight = MediaQuery.of(context).viewPadding.top;
    final effectiveTopInset = statusBarHeight > 0 ? statusBarHeight + 8.0 : 32.0;
    final topSafePadding = effectiveTopInset * fullScreenProgress;
    final clampedHeightFactor = _currentExtent.clamp(0.0, 1.0);
    final screenHeight = MediaQuery.sizeOf(context).height;
    final sheetTopY = screenHeight * (1.0 - clampedHeightFactor);
    final coversStatusBar =
        sheetTopY <= (statusBarHeight > 0 ? statusBarHeight : 24.0);
    final topOverlaySurface = coversStatusBar
        ? theme.cardColor
        : Color.alphaBlend(Colors.black54, theme.scaffoldBackgroundColor);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayStyleForSurface(
        topOverlaySurface,
        bottomSurfaceColor: theme.cardColor,
      ),
      child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _safePop,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: FractionallySizedBox(
            heightFactor: clampedHeightFactor,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              child: Container(
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(topCornerRadius),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Drag handle + title pinned to top (matching GroupMembersBottomSheet)
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onVerticalDragStart: (_) {
                        _snapAnimController.stop();
                        _dragAnchorExtent = _settledExtent;
                        _rawExtent = _currentExtent;
                      },
                      onVerticalDragUpdate: (details) {
                        final screenHeight = MediaQuery.of(context).size.height;
                        if (screenHeight <= 0) return;
                        final delta = -(details.primaryDelta ?? 0.0) / screenHeight;
                        setState(() {
                          _rawExtent = (_rawExtent + delta).clamp(0.10, 1.30);
                          _currentExtent = _CredentialDecryptSheet.computeRubberExtent(
                            _dragAnchorExtent,
                            _rawExtent,
                          );
                        });
                      },
                      onVerticalDragEnd: (details) {
                        final velocity = details.primaryVelocity ?? 0;
                        final target = _CredentialDecryptSheet.resolveSnapTarget(
                          anchor: _dragAnchorExtent,
                          extent: _currentExtent,
                          velocity: velocity,
                        );
                        if (target == 0.0) {
                          _animateTo(0.0, onComplete: _safePop);
                        } else {
                          _animateTo(target);
                        }
                      },
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: topSafePadding),
                          MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: Container(
                              width: double.infinity,
                              padding: const EdgeInsets.only(top: 12, bottom: 10),
                              child: Center(
                                child: Container(
                                  width: 40,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade400,
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                            child: Row(
                              children: [
                                AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 420),
                                  switchInCurve: Curves.easeOutBack,
                                  switchOutCurve: Curves.easeIn,
                                  transitionBuilder: (child, anim) =>
                                      RotationTransition(
                                    turns: Tween<double>(
                                      begin: -0.15,
                                      end: 0.0,
                                    ).animate(anim),
                                    child: ScaleTransition(
                                      scale: anim,
                                      child: child,
                                    ),
                                  ),
                                  child: Icon(
                                    (_decrypted || _isUnlockTransition)
                                        ? Icons.lock_open_rounded
                                        : Icons.lock_rounded,
                                    key: ValueKey<bool>(_decrypted || _isUnlockTransition),
                                    size: 19,
                                    color: (_decrypted || _isUnlockTransition)
                                        ? const Color(0xFF10B981)
                                        : AppTheme.brandColor,
                                  ),
                                ),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: Text(
                                    widget.storageKey,
                                    style: TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, thickness: 1, color: theme.dividerColor),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: EdgeInsets.fromLTRB(
                          20,
                          18,
                          20,
                          MediaQuery.paddingOf(context).bottom + 20,
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 420),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          layoutBuilder: (currentChild, previousChildren) {
                            return Stack(
                              alignment: Alignment.topCenter,
                              clipBehavior: Clip.none,
                              children: [
                                ...previousChildren,
                                ?currentChild,
                              ],
                            );
                          },
                          transitionBuilder: (child, anim) {
                            final curved = CurvedAnimation(
                              parent: anim,
                              curve: Curves.easeOutCubic,
                            );
                            return FadeTransition(
                              opacity: curved,
                              child: SlideTransition(
                                position: Tween<Offset>(
                                  begin: const Offset(0, 0.04),
                                  end: Offset.zero,
                                ).animate(curved),
                                child: ScaleTransition(
                                  scale: Tween<double>(begin: 0.97, end: 1.0)
                                      .animate(curved),
                                  child: child,
                                ),
                              ),
                            );
                          },
                          child: _decrypted
                              ? Column(
                                  key: const ValueKey('revealed'),
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    _buildInspectorResultCard(
                                      context: context,
                                      entryKey: 'hash_sha256',
                                      entryValue: _hashValue,
                                      staggerIndex: 0,
                                    ),
                                    _buildInspectorResultCard(
                                      context: context,
                                      entryKey: widget.storageKey,
                                      entryValue: _plainValue.isEmpty
                                          ? '<empty>'
                                          : _plainValue,
                                      staggerIndex: 1,
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.only(top: 4),
                                      child: Row(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Icon(
                                            Icons.touch_app_rounded,
                                            size: 13,
                                            color: theme.textTheme.bodySmall
                                                ?.color
                                                ?.withValues(alpha: 0.65),
                                          ),
                                          const SizedBox(width: 5),
                                          Text(
                                            'Long-press any card to copy to clipboard',
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              color: theme.textTheme.bodySmall
                                                  ?.color
                                                  ?.withValues(alpha: 0.7),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                )
                              : _isUnlockTransition
                                  ? Center(
                                      key: const ValueKey('unlock_anim'),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            vertical: 28),
                                        child: TweenAnimationBuilder<double>(
                                          tween: Tween(begin: 0.0, end: 1.0),
                                          duration:
                                              const Duration(milliseconds: 440),
                                          curve: Curves.easeOutBack,
                                          builder: (context, v, _) {
                                            return Column(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Transform.scale(
                                                  scale: 0.82 + 0.18 * v,
                                                  child: Container(
                                                    width: 84,
                                                    height: 84,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      color: const Color(
                                                              0xFF10B981)
                                                          .withValues(
                                                              alpha: 0.14),
                                                      boxShadow: [
                                                        BoxShadow(
                                                          color: const Color(
                                                                  0xFF10B981)
                                                              .withValues(
                                                                  alpha:
                                                                      0.24 * v),
                                                          blurRadius: 18 * v,
                                                          spreadRadius: 2 * v,
                                                        ),
                                                      ],
                                                      border: Border.all(
                                                        color: const Color(
                                                                0xFF10B981)
                                                            .withValues(
                                                                alpha: 0.48),
                                                        width: 1.6,
                                                      ),
                                                    ),
                                                    child: Transform.rotate(
                                                      angle: -0.14 * (1.0 - v),
                                                      child: const Icon(
                                                        Icons.lock_open_rounded,
                                                        size: 38,
                                                        color:
                                                            Color(0xFF10B981),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 14),
                                                Opacity(
                                                  opacity: v.clamp(0.0, 1.0),
                                                  child: const Text(
                                                    'Identity Verified',
                                                    style: TextStyle(
                                                      fontSize: 14,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: Color(0xFF10B981),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            );
                                          },
                                        ),
                                      ),
                                    )
                                  : _awaitingAppLock
                                      ? _buildInSheetAppLockKeypad(
                                          context,
                                          label,
                                        )
                                      : _awaitingDeviceAuth
                                          ? Padding(
                                              key: const ValueKey(
                                                  'device_lock_gate'),
                                              padding:
                                                  const EdgeInsets.only(top: 10),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.center,
                                                children: [
                                                  Container(
                                                    width: 78,
                                                    height: 78,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      color: (_deviceNotSecured
                                                              ? AppTheme
                                                                  .dangerColor
                                                              : AppTheme
                                                                  .brandColor)
                                                          .withValues(
                                                              alpha: 0.14),
                                                      border: Border.all(
                                                        color: (_deviceNotSecured
                                                                ? AppTheme
                                                                    .dangerColor
                                                                : AppTheme
                                                                    .brandColor)
                                                            .withValues(
                                                                alpha: 0.35),
                                                        width: 1.5,
                                                      ),
                                                    ),
                                                    child: Icon(
                                                      _deviceNotSecured
                                                          ? Icons
                                                              .gpp_bad_rounded
                                                          : Icons.lock_rounded,
                                                      size: 36,
                                                      color: _deviceNotSecured
                                                          ? AppTheme.dangerColor
                                                          : AppTheme.brandColor,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 14),
                                                  Text(
                                                    _deviceNotSecured
                                                        ? 'Device Not Secured'
                                                        : 'Device Lock Verification',
                                                    style: TextStyle(
                                                      fontSize: 15.5,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                      color: theme.colorScheme
                                                          .onSurface,
                                                    ),
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Text(
                                                    _authError ??
                                                        'Verify with your phone fingerprint or screen lock to view this $label.',
                                                    textAlign: TextAlign.center,
                                                    style: TextStyle(
                                                      fontSize: 12.5,
                                                      color: _authError != null
                                                          ? AppTheme.dangerColor
                                                          : (theme.textTheme
                                                                  .bodySmall
                                                                  ?.color ??
                                                              Colors.grey),
                                                      height: 1.35,
                                                    ),
                                                  ),
                                                  if (!_deviceNotSecured) ...[
                                                    const SizedBox(height: 16),
                                                    ElevatedButton.icon(
                                                      onPressed:
                                                          _isAuthenticatingDevice
                                                              ? null
                                                              : () {
                                                                  FeedbackService
                                                                      .lightImpact();
                                                                  _verifyDeviceOwnerToReveal();
                                                                },
                                                      icon: const Icon(
                                                        Icons
                                                            .fingerprint_rounded,
                                                        size: 20,
                                                      ),
                                                      label: Text(
                                                        _isAuthenticatingDevice
                                                            ? 'Waiting for Verification...'
                                                            : 'Unlock with Phone Lock',
                                                        style: const TextStyle(
                                                          fontSize: 13.5,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                      style: ElevatedButton
                                                          .styleFrom(
                                                        backgroundColor:
                                                            AppTheme.brandColor,
                                                        foregroundColor:
                                                            Colors.white,
                                                        elevation: 0,
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                          horizontal: 18,
                                                          vertical: 12,
                                                        ),
                                                        shape:
                                                            RoundedRectangleBorder(
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(12),
                                                        ),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            )
                                          : AnimatedBuilder(
                                  key: const ValueKey('decrypting'),
                                  animation: _controller,
                                  builder: (context, _) {
                                    final t = _controller.value;
                                    final easedFill = Curves.easeInOutCubic
                                        .transform(t)
                                        .clamp(0.05, 1.0);
                                    final morphedIcon = _morphIconForProgress(t);
                                    final activeColor = _colorForProgress(t);

                                    // Smooth continuous breathing + floating motion inside the circle
                                    final floatY = sin(t * 2 * pi * 4) * 3.5;
                                    final pulseScale =
                                        1.0 + 0.065 * sin(t * 2 * pi * 5);
                                    final subtleTilt =
                                        sin(t * 2 * pi * 3) * 0.08;

                                    return Padding(
                                      padding: const EdgeInsets.only(top: 12),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.center,
                                        children: [
                                          // Larger colorful orbiting & morphing emblem ABOVE the bar
                                          SizedBox(
                                            width: 92,
                                            height: 92,
                                            child: Stack(
                                              alignment: Alignment.center,
                                              children: [
                                                CustomPaint(
                                                  size: const Size(92, 92),
                                                  painter: _OrbitRingPainter(
                                                    progress: t,
                                                    color: activeColor,
                                                  ),
                                                ),
                                                Container(
                                                  width: 74,
                                                  height: 74,
                                                  decoration: BoxDecoration(
                                                    shape: BoxShape.circle,
                                                    color: activeColor
                                                        .withValues(
                                                            alpha: 0.16),
                                                  ),
                                                  child: Transform.translate(
                                                    offset: Offset(0, floatY),
                                                    child: Transform.rotate(
                                                      angle: subtleTilt,
                                                      child: Transform.scale(
                                                        scale: pulseScale,
                                                        child: AnimatedSwitcher(
                                                          duration:
                                                              const Duration(
                                                                  milliseconds:
                                                                      420),
                                                          switchInCurve: Curves
                                                              .easeOutBack,
                                                          switchOutCurve:
                                                              Curves.easeIn,
                                                          transitionBuilder:
                                                              (child, anim) =>
                                                                  RotationTransition(
                                                            turns: Tween<double>(
                                                              begin: -0.18,
                                                              end: 0.0,
                                                            ).animate(anim),
                                                            child:
                                                                ScaleTransition(
                                                              scale: anim,
                                                              child:
                                                                  FadeTransition(
                                                                opacity: anim,
                                                                child: child,
                                                              ),
                                                            ),
                                                          ),
                                                          child: Icon(
                                                            morphedIcon,
                                                            key: ValueKey<
                                                                    IconData>(
                                                                morphedIcon),
                                                            size: 40,
                                                            color: activeColor,
                                                          ),
                                                        ),
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          const SizedBox(height: 16),
                                          Text(
                                            'Decrypting your $label...',
                                            style: TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w600,
                                              color:
                                                  theme.colorScheme.onSurface,
                                            ),
                                          ),
                                          const SizedBox(height: 6),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.center,
                                            children: [
                                              Text(
                                                t < 0.25
                                                    ? 'Deriving vault key'
                                                    : (t < 0.52
                                                        ? 'Validating cipher signature'
                                                        : (t < 0.80
                                                            ? 'Decoding payload'
                                                            : 'Finalizing credential')),
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  color: theme
                                                      .textTheme.bodySmall?.color
                                                      ?.withValues(alpha: 0.8),
                                                ),
                                              ),
                                              const SizedBox(width: 8),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                  horizontal: 7,
                                                  vertical: 2,
                                                ),
                                                decoration: BoxDecoration(
                                                  color: activeColor.withValues(
                                                      alpha: 0.12),
                                                  borderRadius:
                                                      BorderRadius.circular(10),
                                                ),
                                                child: Text(
                                                  '${(t * 100).round()}%',
                                                  style: TextStyle(
                                                    fontSize: 10.5,
                                                    fontWeight: FontWeight.w700,
                                                    fontFamily: 'monospace',
                                                    color: activeColor,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 14),

                                          // Ultra-thin neutral brand pill bar with cipher text cleanly inside
                                          LayoutBuilder(
                                            builder: (context, constraints) {
                                              final barWidth =
                                                  constraints.maxWidth;
                                              final fillWidth =
                                                  barWidth * easedFill;
                                              return Container(
                                                height: 15,
                                                width: barWidth,
                                                decoration: BoxDecoration(
                                                  color: theme
                                                      .scaffoldBackgroundColor,
                                                  borderRadius:
                                                      BorderRadius.circular(8),
                                                  border: Border.all(
                                                    color: theme.dividerColor,
                                                  ),
                                                ),
                                                clipBehavior: Clip.antiAlias,
                                                child: Align(
                                                  alignment:
                                                      Alignment.centerLeft,
                                                  child: ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            7),
                                                    child: SizedBox(
                                                      width: fillWidth,
                                                      height: 15,
                                                      child: Stack(
                                                        children: [
                                                          Container(
                                                            width: barWidth,
                                                            height: 15,
                                                            color: AppTheme
                                                                .brandColor,
                                                          ),
                                                          Positioned(
                                                            left: 0,
                                                            top: 0,
                                                            bottom: 0,
                                                            width: barWidth,
                                                            child: Padding(
                                                              padding:
                                                                  const EdgeInsets
                                                                      .symmetric(
                                                                      horizontal:
                                                                          8),
                                                              child: Align(
                                                                alignment: Alignment
                                                                    .centerLeft,
                                                                child: Text(
                                                                  _scrambleText(
                                                                      t),
                                                                  maxLines: 1,
                                                                  softWrap:
                                                                      false,
                                                                  overflow:
                                                                      TextOverflow
                                                                          .clip,
                                                                  style:
                                                                      const TextStyle(
                                                                    fontSize:
                                                                        9.0,
                                                                    height: 1.0,
                                                                    fontFamily:
                                                                        'monospace',
                                                                    fontWeight:
                                                                        FontWeight
                                                                            .w700,
                                                                    letterSpacing:
                                                                        1.1,
                                                                    color: Colors
                                                                        .white,
                                                                  ),
                                                                ),
                                                              ),
                                                            ),
                                                          ),
                                                        ],
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                              );
                                            },
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    );
  }
}

class _OrbitRingPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _OrbitRingPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final basePaint = Paint()
      ..color = color.withValues(alpha: 0.16)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6;
    canvas.drawArc(rect.deflate(2), 0, 2 * pi, false, basePaint);

    final sweepPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round;

    final startAngle = progress * 2 * pi * 3 - pi / 2;
    canvas.drawArc(rect.deflate(2), startAngle, pi * 0.72, false, sweepPaint);
  }

  @override
  bool shouldRepaint(covariant _OrbitRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}
