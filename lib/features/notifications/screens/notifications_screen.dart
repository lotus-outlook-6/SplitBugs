import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/utils/currency_formatter.dart';
import 'package:splitsbug_app/core/widgets/dashed_border.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/groups/screens/group_details_screen.dart';
import 'package:splitsbug_app/features/notifications/providers/notifications_provider.dart';

class NotificationsScreen extends StatefulWidget {
  final VoidCallback onClose;
  const NotificationsScreen({super.key, required this.onClose});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();

  static IconData _iconForType(AppNotificationType type) {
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

  static Color _colorForType(AppNotificationType type) {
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

  static GroupModel? _resolveGroup(List<GroupModel> groups, AppNotification item) {
    if (groups.isEmpty) return null;
    if (item.groupId != null) {
      for (final g in groups) {
        if (g.id == item.groupId) return g;
      }
    }
    final titleLower = item.title.toLowerCase();
    final bodyLower = item.body.toLowerCase();
    final groupHintLower = (item.groupName ?? '').toLowerCase();
    for (final g in groups) {
      final nameLower = g.name.toLowerCase().replaceAll('(demo)', '').trim();
      if (nameLower.isNotEmpty &&
          (titleLower.contains(nameLower) ||
              bodyLower.contains(nameLower) ||
              groupHintLower.contains(nameLower))) {
        return g;
      }
    }
    return groups.first;
  }

  static String? _extractInvitedGroupName(AppNotification item) {
    if (item.groupName != null && item.groupName!.trim().isNotEmpty) {
      return item.groupName!.trim();
    }
    final match = RegExp(r'join\s+(.+)$', caseSensitive: false).firstMatch(item.body.trim());
    return match?.group(1)?.trim();
  }

  static void handleNotificationAction(
    BuildContext context,
    AppNotification item, {
    VoidCallback? onBeforeNavigate,
  }) {
    final groupsProvider = context.read<GroupsProvider?>();
    final notifProvider = context.read<NotificationsProvider?>();
    final groups = groupsProvider?.groups ?? const <GroupModel>[];
    final targetGroup = _resolveGroup(groups, item);

    if (item.type == AppNotificationType.invite) {
      onBeforeNavigate?.call();
      _showInvitePreviewSheet(
        context,
        item: item,
        existingGroup: targetGroup,
        groupsProvider: groupsProvider,
        notifProvider: notifProvider,
      );
      return;
    }

    if (targetGroup == null) {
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

    String? targetExpenseId = item.expenseId;
    final bodyLower = item.body.toLowerCase();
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
    onBeforeNavigate?.call();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      rootNav.push(
        MaterialPageRoute(
          builder: (_) => GroupDetailsScreen(
            groupId: targetGroup.id,
            initialExpenseId:
                item.type == AppNotificationType.expense ? targetExpenseId : null,
            openSettleUp: item.type == AppNotificationType.reminder,
            openComments: item.type == AppNotificationType.comment,
          ),
        ),
      );
    });
  }

  static void _showInvitePreviewSheet(
    BuildContext context, {
    required AppNotification item,
    required GroupModel? existingGroup,
    required GroupsProvider? groupsProvider,
    required NotificationsProvider? notifProvider,
  }) {
    final inviteName = existingGroup?.name ?? _extractInvitedGroupName(item) ?? 'Invited Group';
    final isDev = item.isDeveloper || existingGroup?.type == 'Developer';
    final myName = StorageService.getString('user_name') ?? 'You';
    final meDisplay = '$myName (You)';
    final rootNav = Navigator.of(context, rootNavigator: true);

    showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final onSurface = theme.colorScheme.onSurface;
        final secondary = theme.textTheme.bodySmall?.color ?? Colors.grey;
        final previewMembers = existingGroup?.members ?? [meDisplay, 'Alex Mercer', 'Sarah Lin'];
        final previewType = existingGroup?.type ?? (isDev ? 'Developer' : 'Trip');

        return SafeArea(
          child: Material(
            color: theme.cardColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: theme.dividerColor,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: const Color(0xFF3B82F6).withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.group_add_rounded,
                          color: Color(0xFF3B82F6),
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Wrap(
                              spacing: 6,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(
                                  inviteName,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: onSurface,
                                  ),
                                ),
                                if (isDev)
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: AppTheme.brandColor.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: const Text(
                                      'Developer',
                                      style: TextStyle(
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w700,
                                        color: AppTheme.brandColor,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              item.body,
                              style: TextStyle(fontSize: 13, color: secondary),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: theme.scaffoldBackgroundColor,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: theme.dividerColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Group Type: $previewType',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: secondary,
                              ),
                            ),
                            Text(
                              '${previewMembers.length} members',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: secondary,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 6,
                          runSpacing: 6,
                          children: previewMembers.take(6).map((m) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                              decoration: BoxDecoration(
                                color: theme.cardColor,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: theme.dividerColor),
                              ),
                              child: Text(
                                m,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w500,
                                  color: onSurface,
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            FeedbackService.heavyImpact();
                            notifProvider?.dismissNotification(item.id);
                            Navigator.of(sheetCtx).pop();
                            ScaffoldMessenger.of(context).clearSnackBars();
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('Group invitation rejected'),
                                duration: Duration(seconds: 2),
                              ),
                            );
                          },
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            side: BorderSide(color: theme.dividerColor),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            foregroundColor: AppTheme.dangerColor,
                          ),
                          child: const Text(
                            'Reject',
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: () async {
                            FeedbackService.mediumImpact();
                            notifProvider?.markAsRead(item.id);
                            String openId;
                            if (existingGroup != null && groupsProvider != null) {
                              final members = List<String>.from(existingGroup.members);
                              final hasMe = members.any((m) => m.endsWith('(You)'));
                              if (!hasMe) {
                                members.insert(0, meDisplay);
                              }
                              final updatedRoles = Map<String, String>.from(existingGroup.roles);
                              final myKey = members.firstWhere((m) => m.endsWith('(You)'));
                              updatedRoles[myKey] = updatedRoles[myKey] == 'Admin' ? 'Admin' : 'Viewer';
                              await groupsProvider.updateGroup(
                                existingGroup.copyWith(members: members, roles: updatedRoles),
                              );
                              openId = existingGroup.id;
                            } else if (groupsProvider != null) {
                              final newGroup = GroupModel(
                                id: 'invite_${DateTime.now().millisecondsSinceEpoch}',
                                name: inviteName,
                                type: isDev ? 'Developer' : 'Trip',
                                currency: CurrencyFormatter.defaultCurrencyLabelForUser(),
                                members: previewMembers,
                                roles: {for (final m in previewMembers) m: m == meDisplay ? 'Viewer' : 'Admin'},
                                createdAt: DateTime.now(),
                              );
                              await groupsProvider.addGroup(newGroup);
                              openId = newGroup.id;
                            } else {
                              Navigator.of(sheetCtx).pop();
                              return;
                            }

                            if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                            WidgetsBinding.instance.addPostFrameCallback((_) {
                              rootNav.push(
                                MaterialPageRoute(
                                  builder: (_) => GroupDetailsScreen(groupId: openId),
                                ),
                              );
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.brandColor,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          child: const Text(
                            'Join Group',
                            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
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
  }
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const int _pageSize = 10;
  int _visibleCount = _pageSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryTextColor =
        theme.textTheme.bodySmall?.color ?? Colors.grey.shade500;
    final topPadding = MediaQuery.paddingOf(context).top;

    return Container(
      color: theme.scaffoldBackgroundColor,
      child: Column(
        children: [
          Material(
            elevation: 0,
            color: theme.scaffoldBackgroundColor,
            child: Container(
              color: theme.scaffoldBackgroundColor,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 80 + topPadding,
                    child: Padding(
                      padding: EdgeInsets.only(
                        left: 24.0,
                        right: 24.0,
                        top: topPadding + 10.0,
                        bottom: 14.0,
                      ),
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
                                widget.onClose();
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

                final hasMore = items.length > _visibleCount;
                final visibleItems =
                    hasMore ? items.take(_visibleCount).toList() : items;

                return ListView.separated(
                  padding: EdgeInsets.fromLTRB(
                    20,
                    18,
                    20,
                    100 + MediaQuery.paddingOf(context).bottom,
                  ),
                  itemCount: visibleItems.length + (hasMore ? 1 : 0),
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    if (hasMore && index == visibleItems.length) {
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 12, bottom: 16),
                          child: InkWell(
                            onTap: () {
                              FeedbackService.selectionClick();
                              setState(() {
                                _visibleCount += _pageSize;
                              });
                            },
                            borderRadius: BorderRadius.circular(24),
                            child: Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: theme.cardColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: theme.dividerColor,
                                  width: 1,
                                ),
                              ),
                              child: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: theme.colorScheme.onSurface,
                                size: 26,
                              ),
                            ),
                          ),
                        ),
                      );
                    }
                    final item = visibleItems[index];
                    final accent = NotificationsScreen._colorForType(item.type);
                    final showGroupSuffix = item.isDeveloper &&
                        item.groupName != null &&
                        item.groupName!.isNotEmpty;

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
                            NotificationsScreen.handleNotificationAction(
                              context,
                              item,
                              onBeforeNavigate: widget.onClose,
                            );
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
                                  child: Icon(NotificationsScreen._iconForType(item.type), color: accent, size: 20),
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
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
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
                                      if (showGroupSuffix) ...[
                                        const SizedBox(height: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppTheme.brandColor.withValues(alpha: 0.12),
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(
                                              color: AppTheme.brandColor.withValues(alpha: 0.3),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              const Icon(
                                                Icons.code_rounded,
                                                size: 11,
                                                color: AppTheme.brandColor,
                                              ),
                                              const SizedBox(width: 4),
                                              Text(
                                                '${item.groupName} · Developer',
                                                style: const TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: AppTheme.brandColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                      const SizedBox(height: 4),
                                      Text(
                                        item.body,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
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
