import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});

  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  bool _browserPush = true;
  bool _email = true;
  bool _expenses = true;
  bool _settlements = true;
  bool _reminders = true;
  bool _invites = true;
  bool _comments = true;

  @override
  void initState() {
    super.initState();
    _loadNotificationPreferences();
  }

  void _loadNotificationPreferences() {
    setState(() {
      _browserPush = StorageService.getBool('notif_browser_push') ?? true;
      _email = StorageService.getBool('notif_email') ?? true;
      _expenses = StorageService.getBool('notif_expenses') ?? true;
      _settlements = StorageService.getBool('notif_settlements') ?? true;
      _reminders = StorageService.getBool('notif_reminders') ?? true;
      _invites = StorageService.getBool('notif_invites') ?? true;
      _comments = StorageService.getBool('notif_comments') ?? true;
    });
  }

  bool get _allNotificationsEnabled =>
      _browserPush &&
      _email &&
      _expenses &&
      _settlements &&
      _reminders &&
      _invites &&
      _comments;

  Future<void> _updatePref(String key, bool val, void Function(bool) updateState) async {
    FeedbackService.selectionClick();
    await StorageService.setBool(key, val);
    setState(() {
      updateState(val);
    });
  }

  Future<void> _toggleAllNotifications(bool val) async {
    FeedbackService.selectionClick();
    await Future.wait([
      StorageService.setBool('notif_browser_push', val),
      StorageService.setBool('notif_email', val),
      StorageService.setBool('notif_expenses', val),
      StorageService.setBool('notif_settlements', val),
      StorageService.setBool('notif_reminders', val),
      StorageService.setBool('notif_invites', val),
      StorageService.setBool('notif_comments', val),
    ]);
    if (mounted) {
      setState(() {
        _browserPush = val;
        _email = val;
        _expenses = val;
        _settlements = val;
        _reminders = val;
        _invites = val;
        _comments = val;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
                icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface, size: 24),
                onPressed: () {
                  FeedbackService.lightImpact();
                  context.pop();
                },
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Notification',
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
        padding: EdgeInsets.fromLTRB(
          16,
          20,
          16,
          28 + MediaQuery.paddingOf(context).bottom,
        ),
        children: [
          Container(
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: theme.dividerColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 10,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: _buildToggleRow(
              context,
              'All Notifications',
              'Toggle all notification channels and events at once',
              _allNotificationsEnabled,
              _toggleAllNotifications,
              isLast: true,
            ),
          ),
          const SizedBox(height: 24),
          _buildSection(
            context,
            'NOTIFICATION CHANNELS',
            [
              _buildToggleRow(
                context,
                'Browser & Push Notifications',
                'Receive instant notifications in your browser when away',
                _browserPush,
                (val) => _updatePref('notif_browser_push', val, (v) => _browserPush = v),
              ),
              _buildToggleRow(
                context,
                'Email Notifications',
                'Receive an email whenever a notification is triggered',
                _email,
                (val) => _updatePref('notif_email', val, (v) => _email = v),
                isLast: true,
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildSection(
            context,
            'NOTIFICATION EVENTS',
            [
              _buildToggleRow(
                context,
                'Expenses Added / Edited',
                'When someone adds or edits an expense in your groups',
                _expenses,
                (val) => _updatePref('notif_expenses', val, (v) => _expenses = v),
              ),
              _buildToggleRow(
                context,
                'Settlements Recorded',
                'When a group member records a payment or settlement',
                _settlements,
                (val) => _updatePref('notif_settlements', val, (v) => _settlements = v),
              ),
              _buildToggleRow(
                context,
                'Payment Reminders',
                'Deadline countdown and pending balance reminders',
                _reminders,
                (val) => _updatePref('notif_reminders', val, (v) => _reminders = v),
              ),
              _buildToggleRow(
                context,
                'Group Invites & Activity',
                'When you are invited to a new group or member leaves',
                _invites,
                (val) => _updatePref('notif_invites', val, (v) => _invites = v),
              ),
              _buildToggleRow(
                context,
                'Comments & Replies',
                'When someone comments on a group or replies to you',
                _comments,
                (val) => _updatePref('notif_comments', val, (v) => _comments = v),
                isLast: true,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSection(BuildContext context, String title, List<Widget> children) {
    final theme = Theme.of(context);
    final secondaryText = theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7) ?? Colors.grey.shade500;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 14, bottom: 10),
          child: Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: secondaryText,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.dividerColor),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: children,
          ),
        ),
      ],
    );
  }

  Widget _buildToggleRow(BuildContext context, String title, String subtitle, bool value, ValueChanged<bool> onChanged, {bool isLast = false}) {
    final theme = Theme.of(context);
    final secondaryText = theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7) ?? Colors.grey.shade500;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Switch(
                value: value,
                onChanged: onChanged,
                activeThumbColor: Colors.white,
                activeTrackColor: AppTheme.brandColor,
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: theme.dividerColor,
                trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
              ),
            ],
          ),
        ),
        if (!isLast)
          Divider(
            height: 1,
            thickness: 1,
            color: theme.dividerColor,
            indent: 16,
            endIndent: 16,
          ),
      ],
    );
  }
}
