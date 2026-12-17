import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/widgets/dashed_border.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/groups/screens/group_details_screen.dart';
import 'package:splitsbug_app/features/notifications/providers/notifications_provider.dart';

class NotificationsScreen extends StatelessWidget {
  final VoidCallback onClose;
  const NotificationsScreen({super.key, required this.onClose});

  IconData _iconForType(AppNotificationType type) {
    switch (type) {
      case AppNotificationType.expense:
        return Icons.receipt_long_rounded;
      case AppNotificationType.settlement:
        return Icons.check_circle_rounded;
      case AppNotificationType.reminder:
        return Icons.alarm_rounded;
      case AppNotificationType.invite:
        return Icons.group_add_rounded;
      case AppNotificationType.comment:
        return Icons.chat_bubble_rounded;
    }
  }

  Color _colorForType(AppNotificationType type) {
    switch (type) {
      case AppNotificationType.expense:
        return AppTheme.brandColor;
      case AppNotificationType.settlement:
        return const Color(0xFF10B981);
      case AppNotificationType.reminder:
        return const Color(0xFFF59E0B);
      case AppNotificationType.invite:
        return const Color(0xFF3B82F6);
      case AppNotificationType.comment:
        return const Color(0xFFEC4899);
    }
  }

  void _openNotificationTarget(BuildContext context, AppNotification item) {
    final groups = context.read<GroupsProvider?>()?.groups ?? const <GroupModel>[];
    if (groups.isEmpty) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No group available to open'),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 2),
        ),
      );
      return;
    }

    final titleLower = item.title.toLowerCase();
    final bodyLower = item.body.toLowerCase();
    GroupModel? targetGroup;

    if (item.groupId != null) {
      for (final g in groups) {
        if (g.id == item.groupId) {
          targetGroup = g;
          break;
        }
      }
    }

    targetGroup ??= groups.cast<GroupModel?>().firstWhere(
      (g) {
        if (g == null) return false;
        final nameLower = g.name.toLowerCase().replaceAll('(demo)', '').trim();
        return nameLower.isNotEmpty &&
            (titleLower.contains(nameLower) || bodyLower.contains(nameLower));
      },
      orElse: () => groups.first,
    );

    if (targetGroup == null) return;

    String? targetExpenseId = item.expenseId;
    if (targetExpenseId == null && item.type == AppNotificationType.expense) {
      for (final exp in targetGroup.expenses) {
        if (exp.description.isNotEmpty &&
            bodyLower.contains(exp.description.toLowerCase())) {
          targetExpenseId = exp.id;
          break;
        }
      }
    }

    final rootNav = Navigator.of(context, rootNavigator: true);
    onClose();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      rootNav.push(
        MaterialPageRoute(
          builder: (_) => GroupDetailsScreen(
            groupId: targetGroup!.id,
            initialExpenseId: item.type == AppNotificationType.expense ? targetExpenseId : null,
            openSettleUp: item.type == AppNotificationType.reminder,
            openComments: item.type == AppNotificationType.comment,
          ),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryTextColor = theme.textTheme.bodySmall?.color ?? const Color(0xFF6B7280);

    return Container(
      color: theme.scaffoldBackgroundColor,
      width: double.infinity,
      height: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          SafeArea(
            bottom: false,
            child: Container(
              color: theme.scaffoldBackgroundColor,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 56,
                    child: Padding(
                      padding: const EdgeInsets.only(left: 24, right: 24),
                      child: Row(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: Text(
                                'Notifications',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                            ),
                          ),
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: theme.dividerColor,
                                width: 1,
                              ),
                            ),
                            child: IconButton(
                              icon: Icon(Icons.close,
                                  color: theme.colorScheme.onSurface, size: 24),
                              onPressed: () {
                                FeedbackService.lightImpact();
                                onClose();
                              },
                              splashRadius: 22,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  Container(
                    color: theme.dividerColor,
                    height: 1.0,
                  ),
                ],
              ),
            ),
          ),
          // Content
          Expanded(
            child: Consumer<NotificationsProvider>(
              builder: (context, notifProvider, _) {
                final items = notifProvider.notifications;
                if (items.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.only(left: 24.0, right: 24.0, top: 24.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'Tell someone to ping you!',
                            maxLines: 1,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
                              color: theme.colorScheme.onSurface,
                              letterSpacing: -0.5,
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),
                        DashedBorderContainer(
                          color: theme.dividerColor,
                          strokeWidth: 1.5,
                          borderRadius: 16.0,
                          dashPattern: const [6.0, 4.0],
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 36, horizontal: 16),
                          child: Center(
                            child: Text(
                              'No new notifications to display.',
                              textAlign: TextAlign.center,
                              style: GoogleFonts.plusJakartaSans(
                                color: secondaryTextColor,
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 100),
                  itemCount: items.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final item = items[index];
                    final accent = _colorForType(item.type);
                    return Dismissible(
                      key: ValueKey(item.id),
                      direction: DismissDirection.endToStart,
                      onDismissed: (_) => notifProvider.dismissNotification(item.id),
                      background: Container(
                        alignment: Alignment.centerRight,
                        padding: const EdgeInsets.only(right: 20),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEF4444).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: const Icon(Icons.delete_outline, color: Color(0xFFEF4444)),
                      ),
                      child: Material(
                        color: item.isRead
                            ? theme.cardColor
                            : accent.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            FeedbackService.lightImpact();
                            notifProvider.markAsRead(item.id);
                            _openNotificationTarget(context, item);
                          },
                          borderRadius: BorderRadius.circular(16),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: item.isRead
                                    ? theme.dividerColor
                                    : accent.withValues(alpha: 0.35),
                              ),
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: accent.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(_iconForType(item.type), color: accent, size: 20),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              item.title,
                                              style: TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w600,
                                                color: theme.colorScheme.onSurface,
                                              ),
                                            ),
                                          ),
                                          if (!item.isRead)
                                            Container(
                                              width: 8,
                                              height: 8,
                                              decoration: BoxDecoration(
                                                color: accent,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(height: 3),
                                      Text(
                                        item.body,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: secondaryTextColor,
                                        ),
                                      ),
                                      const SizedBox(height: 5),
                                      Text(
                                        DateFormat('h:mm a').format(item.timestamp),
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: secondaryTextColor.withValues(alpha: 0.75),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
