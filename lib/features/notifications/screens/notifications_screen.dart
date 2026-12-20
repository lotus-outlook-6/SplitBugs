import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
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

class _NotificationsScreenState extends State<NotificationsScreen>
    with TickerProviderStateMixin {
  static const int _pageSize = 10;
  int _visibleCount = _pageSize;
  String? _openedCardId;
  final Set<String> _restoringIds = {};

  // Bottom notification feedback & 10-second Undo wire-ring countdown state
  late final AnimationController _undoCountdownCtrl;
  Timer? _infoToastTimer;
  String? _infoToastText;
  IconData _infoToastIcon = Icons.check_circle_outline_rounded;
  AppNotification? _pendingUndoItem;
  int _pendingUndoIndex = 0;

  @override
  void initState() {
    super.initState();
    _undoCountdownCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() {
            _pendingUndoItem = null;
          });
        }
      });
  }

  @override
  void dispose() {
    _infoToastTimer?.cancel();
    _undoCountdownCtrl.dispose();
    super.dispose();
  }

  void _showSimpleToast(String text, IconData icon) {
    _infoToastTimer?.cancel();
    _undoCountdownCtrl.stop();
    setState(() {
      _pendingUndoItem = null;
      _infoToastText = text;
      _infoToastIcon = icon;
    });
    _infoToastTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _infoToastText == text) {
        setState(() => _infoToastText = null);
      }
    });
  }

  void _triggerDeleteWithUndo(
    AppNotification item,
    int index,
    NotificationsProvider notifProvider,
  ) {
    _infoToastTimer?.cancel();
    notifProvider.dismissNotification(item.id);
    setState(() {
      _infoToastText = null;
      _pendingUndoItem = item;
      _pendingUndoIndex = index;
    });
    _undoCountdownCtrl.forward(from: 0.0);
  }

  Future<void> _handleUndoDelete(NotificationsProvider notifProvider) async {
    final item = _pendingUndoItem;
    if (item == null) return;
    final targetIndex = _pendingUndoIndex;
    _undoCountdownCtrl.stop();
    FeedbackService.mediumImpact();
    setState(() {
      _pendingUndoItem = null;
      _restoringIds.add(item.id);
    });
    await notifProvider.insertNotificationAt(targetIndex, item);
    Future.delayed(const Duration(milliseconds: 520), () {
      if (mounted) {
        setState(() => _restoringIds.remove(item.id));
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryTextColor =
        theme.textTheme.bodySmall?.color ?? Colors.grey.shade500;
    final topPadding = MediaQuery.paddingOf(context).top;

    return Container(
      color: theme.scaffoldBackgroundColor,
      child: Stack(
        children: [
          Column(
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
                    final isRestoring = _restoringIds.contains(item.id);
                    return _SwipeableNotificationCard(
                      key: ValueKey(item.id),
                      item: item,
                      justRestored: isRestoring,
                      activeOpenId: _openedCardId,
                      onSwipeOpened: (id) {
                        if (_openedCardId != id) {
                          setState(() => _openedCardId = id);
                        }
                      },
                      onTap: () {
                        if (_openedCardId != null) {
                          setState(() => _openedCardId = null);
                        }
                        FeedbackService.lightImpact();
                        notifProvider.markAsRead(item.id);
                        NotificationsScreen.handleNotificationAction(
                          context,
                          item,
                          onBeforeNavigate: widget.onClose,
                        );
                      },
                      onToggleRead: () {
                        final willBeRead = !item.isRead;
                        setState(() => _openedCardId = null);
                        notifProvider.toggleRead(item.id);
                        _showSimpleToast(
                          willBeRead
                              ? 'Notification marked as read'
                              : 'Notification marked as unread',
                          willBeRead
                              ? Icons.mark_chat_read_rounded
                              : Icons.mark_chat_unread_rounded,
                        );
                      },
                      onTogglePin: () {
                        final willPin = !item.isPinned;
                        setState(() => _openedCardId = null);
                        notifProvider.togglePin(item.id);
                        _showSimpleToast(
                          willPin
                              ? 'Notification pinned to top'
                              : 'Notification unpinned',
                          willPin
                              ? Icons.push_pin_rounded
                              : Icons.push_pin_outlined,
                        );
                      },
                      onDelete: () {
                        if (_openedCardId == item.id) {
                          _openedCardId = null;
                        }
                        _triggerDeleteWithUndo(item, index, notifProvider);
                      },
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
          // Floating bottom toast for Pin / Read / Delete + 10s Undo wire ring
          Positioned(
            left: 20,
            right: 20,
            bottom: 84 + MediaQuery.paddingOf(context).bottom,
            child: Consumer<NotificationsProvider>(
              builder: (context, notifProvider, _) {
                final hasUndo = _pendingUndoItem != null;
                final hasInfo = _infoToastText != null;
                if (!hasUndo && !hasInfo) return const SizedBox.shrink();

                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 240),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, anim) => SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0, 0.25),
                      end: Offset.zero,
                    ).animate(anim),
                    child: FadeTransition(opacity: anim, child: child),
                  ),
                  child: hasUndo
                      ? _UndoCountdownToastCard(
                          key: ValueKey('undo_${_pendingUndoItem!.id}'),
                          controller: _undoCountdownCtrl,
                          onUndo: () => _handleUndoDelete(notifProvider),
                        )
                      : Container(
                          key: ValueKey('info_$_infoToastText'),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 13,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF1F2937),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.22),
                                blurRadius: 16,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Icon(
                                _infoToastIcon,
                                color: Colors.white,
                                size: 18,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  _infoToastText!,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _UndoCountdownToastCard extends StatelessWidget {
  final AnimationController controller;
  final VoidCallback onUndo;

  const _UndoCountdownToastCard({
    super.key,
    required this.controller,
    required this.onUndo,
  });

  Color _ringColorForRemaining(double remSeconds) {
    if (remSeconds > 7.0) return const Color(0xFF10B981); // 10s..7s Green
    if (remSeconds > 4.0) return const Color(0xFFF59E0B); // 7s..4s Yellow
    return const Color(0xFFEF4444); // 4s..0s Red
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final progress = controller.value.clamp(0.0, 1.0);
        final remainingSec = 10.0 * (1.0 - progress);
        final ringColor = _ringColorForRemaining(remainingSec);

        return Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
          decoration: BoxDecoration(
            color: const Color(0xFF1F2937),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.24),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            children: [
              const Icon(
                Icons.delete_outline_rounded,
                color: Colors.white70,
                size: 19,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Text(
                      'Notification deleted',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Dismissing in ${remainingSec.ceil().clamp(0, 10)}s',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              CustomPaint(
                foregroundPainter: _SpinningWireRingPainter(
                  progress: progress,
                  color: ringColor,
                ),
                child: Material(
                  color: ringColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(20),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: onUndo,
                    borderRadius: BorderRadius.circular(20),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.undo_rounded,
                            color: Colors.white,
                            size: 15,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Undo',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _SpinningWireRingPainter extends CustomPainter {
  final double progress;
  final Color color;

  const _SpinningWireRingPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(
      rect.deflate(1.5),
      const Radius.circular(20),
    );
    final trackPaint = Paint()
      ..color = color.withValues(alpha: 0.22)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawRRect(rrect, trackPaint);

    final remainingFraction = (1.0 - progress).clamp(0.0, 1.0);
    if (remainingFraction <= 0.002) return;

    final path = Path()..addRRect(rrect);
    final metrics = path.computeMetrics().toList();
    if (metrics.isEmpty) return;
    final ui.PathMetric metric = metrics.first;
    final totalLen = metric.length;
    if (totalLen <= 0) return;

    final drawLen = totalLen * remainingFraction;
    // Spin continuously clockwise around the Undo pill perimeter once per second
    final spinStart = ((progress * 10.0) % 1.0) * totalLen;
    final wirePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;

    final endPos = spinStart + drawLen;
    if (endPos <= totalLen) {
      canvas.drawPath(metric.extractPath(spinStart, endPos), wirePaint);
    } else {
      canvas.drawPath(metric.extractPath(spinStart, totalLen), wirePaint);
      canvas.drawPath(metric.extractPath(0.0, endPos - totalLen), wirePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _SpinningWireRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
}

class _SwipeableNotificationCard extends StatefulWidget {
  final AppNotification item;
  final bool justRestored;
  final String? activeOpenId;
  final ValueChanged<String> onSwipeOpened;
  final VoidCallback onTap;
  final VoidCallback onToggleRead;
  final VoidCallback onTogglePin;
  final VoidCallback onDelete;

  const _SwipeableNotificationCard({
    super.key,
    required this.item,
    this.justRestored = false,
    required this.activeOpenId,
    required this.onSwipeOpened,
    required this.onTap,
    required this.onToggleRead,
    required this.onTogglePin,
    required this.onDelete,
  });

  @override
  State<_SwipeableNotificationCard> createState() =>
      _SwipeableNotificationCardState();
}

class _SwipeableNotificationCardState extends State<_SwipeableNotificationCard>
    with TickerProviderStateMixin {
  static const double _actionWidth = 78.0;
  static const double _pillGap = 8.0;
  static const double _leftOpenX = _actionWidth * 2 + _pillGap * 2; // 172.0
  static const double _rightOpenX = -(_actionWidth + _pillGap); // -86.0

  late final AnimationController _slideCtrl;
  late Animation<double> _slideAnim;
  late final AnimationController _commitCtrl;
  late final AnimationController _removeCtrl;
  late final Animation<double> _sizeFactor;

  double _dragX = 0.0;
  double _dragStartX = 0.0;
  double _lastCardWidth = 340.0;
  bool _isDragging = false;
  bool _isRemoving = false;
  bool _crossedCommit = false;

  @override
  void initState() {
    super.initState();
    _slideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 260),
    );
    _commitCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
    _removeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 230),
      value: widget.justRestored ? 0.0 : 1.0,
    );
    _sizeFactor = CurvedAnimation(
      parent: _removeCtrl,
      curve: Curves.easeOutCubic,
    );
    if (widget.justRestored) {
      _dragX = -_lastCardWidth * 0.55;
      _commitCtrl.value = 0.85;
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        await _removeCtrl.forward();
        if (!mounted) return;
        _commitCtrl.reverse();
        _animateTo(0.0, duration: const Duration(milliseconds: 280));
      });
    }
  }

  @override
  void didUpdateWidget(covariant _SwipeableNotificationCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.activeOpenId != widget.item.id &&
        _dragX != 0.0 &&
        !_isDragging &&
        !_isRemoving) {
      _commitCtrl.reverse();
      _animateTo(0.0);
    }
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    _commitCtrl.dispose();
    _removeCtrl.dispose();
    super.dispose();
  }

  void _animateTo(
    double targetX, {
    Duration duration = const Duration(milliseconds: 260),
    Curve curve = Curves.easeOutCubic,
    VoidCallback? onComplete,
  }) {
    _slideCtrl.stop();
    _slideCtrl.duration = duration;
    final start = _dragX;
    _slideAnim = Tween<double>(begin: start, end: targetX).animate(
      CurvedAnimation(parent: _slideCtrl, curve: curve),
    )..addListener(() {
        if (mounted) {
          setState(() => _dragX = _slideAnim.value);
        }
      });
    _slideCtrl.forward(from: 0.0).then((_) {
      if (mounted) onComplete?.call();
    });
  }

  Future<void> _commitDelete() async {
    if (_isRemoving) return;
    setState(() => _isRemoving = true);
    FeedbackService.heavyImpact();
    _commitCtrl.forward();
    final offLeft = -_lastCardWidth - 16.0;
    _animateTo(
      offLeft,
      duration: const Duration(milliseconds: 210),
      curve: Curves.easeInOutCubic,
      onComplete: () async {
        if (!mounted) return;
        await _removeCtrl.reverse();
        if (mounted) {
          widget.onDelete();
        }
      },
    );
  }

  Widget _buildMatchedActionPill({
    required double slotWidth,
    required double pillHeight,
    required double expandProgress,
    required double maxFullWidth,
    required Color color,
    required IconData icon,
    required IconData commitIcon,
    required String label,
    required VoidCallback? onTap,
  }) {
    final fullStretchWidth = math.max(_actionWidth, maxFullWidth);
    final pillWidth =
        _actionWidth + (fullStretchWidth - _actionWidth) * expandProgress;
    final fitScale =
        slotWidth < pillWidth ? (slotWidth / pillWidth).clamp(0.0, 1.0) : 1.0;
    final scaleT = (slotWidth / _actionWidth).clamp(0.0, 1.0);
    final visualOpacity =
        Curves.easeOut.transform((scaleT * 1.15).clamp(0.0, 1.0));
    final activeIcon = expandProgress > 0.5 ? commitIcon : icon;

    return SizedBox(
      width: slotWidth.clamp(0.0, fullStretchWidth),
      height: pillHeight,
      child: OverflowBox(
        alignment: Alignment.center,
        minWidth: pillWidth,
        maxWidth: pillWidth,
        minHeight: pillHeight,
        maxHeight: pillHeight,
        child: Opacity(
          opacity: visualOpacity,
          child: Transform.scale(
            scale: fitScale,
            child: Container(
              width: pillWidth,
              height: pillHeight,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(16),
              ),
              clipBehavior: Clip.antiAlias,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  borderRadius: BorderRadius.circular(16),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        switchInCurve: Curves.easeOutBack,
                        switchOutCurve: Curves.easeIn,
                        transitionBuilder: (child, anim) => RotationTransition(
                          turns: Tween<double>(begin: -0.14, end: 0.0)
                              .animate(anim),
                          child: ScaleTransition(
                            scale: anim,
                            child: FadeTransition(
                              opacity: anim,
                              child: child,
                            ),
                          ),
                        ),
                        child: Icon(
                          activeIcon,
                          key: ValueKey<IconData>(activeIcon),
                          color: Colors.white,
                          size: expandProgress > 0.5 ? 23 : 20,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        label,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.fade,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final secondaryTextColor =
        theme.textTheme.bodySmall?.color ?? Colors.grey.shade500;
    final item = widget.item;
    final accent = NotificationsScreen._colorForType(item.type);
    final showGroupSuffix = item.isDeveloper &&
        item.groupName != null &&
        item.groupName!.isNotEmpty;

    return SizeTransition(
      sizeFactor: _sizeFactor,
      alignment: Alignment.topCenter,
      child: FadeTransition(
        opacity: _sizeFactor,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: LayoutBuilder(
          builder: (context, constraints) {
            final cardWidth =
                constraints.maxWidth > 0 ? constraints.maxWidth : 340.0;
            _lastCardWidth = cardWidth;
            final commitDist = cardWidth * 0.56;
            final allowSecondDragDelete = _dragStartX <= -40.0;

            return GestureDetector(
              behavior: HitTestBehavior.translucent,
              onHorizontalDragStart: (_) {
                if (_isRemoving) return;
                _slideCtrl.stop();
                _isDragging = true;
                _dragStartX = _dragX;
                _crossedCommit = (_dragX >= commitDist) ||
                    (_dragX <= -commitDist && _dragStartX <= -40.0);
                if (_crossedCommit) {
                  _commitCtrl.value = 1.0;
                } else {
                  _commitCtrl.value = 0.0;
                }
                widget.onSwipeOpened(item.id);
              },
              onHorizontalDragUpdate: (details) {
                if (_isRemoving) return;
                var next = _dragX + (details.primaryDelta ?? 0.0);
                // On 1st drag left (from closed/right), clamp cleanly with rubber feel around
                // the Delete reveal slot so pulling hard on 1st attempt never deletes or glitches.
                if (next < 0 && !allowSecondDragDelete) {
                  if (next < _rightOpenX) {
                    final over = (-next) - (-_rightOpenX);
                    next = _rightOpenX - (over * 0.20).clamp(0.0, 22.0);
                  }
                } else {
                  next = next.clamp(-cardWidth, cardWidth);
                }

                final nowCommit = (next >= commitDist) ||
                    (allowSecondDragDelete && next <= -commitDist);
                if (nowCommit && !_crossedCommit) {
                  _crossedCommit = true;
                  _commitCtrl.forward();
                  if (next < 0) {
                    FeedbackService.heavyImpact();
                  } else {
                    FeedbackService.mediumImpact();
                  }
                } else if (!nowCommit && _crossedCommit) {
                  _crossedCommit = false;
                  _commitCtrl.reverse();
                  FeedbackService.selectionClick();
                }
                setState(() => _dragX = next);
              },
              onHorizontalDragEnd: (details) {
                _isDragging = false;
                if (_isRemoving) return;
                final vx = details.primaryVelocity ?? 0.0;

                if (_dragX < 0) {
                  if (allowSecondDragDelete &&
                      (_dragX <= -commitDist ||
                          (vx < -780 && _dragX < -cardWidth * 0.34))) {
                    _commitDelete();
                  } else if (_dragX <= -64 ||
                      (vx < -520 && _dragX <= -36)) {
                    _commitCtrl.reverse();
                    FeedbackService.selectionClick();
                    _animateTo(_rightOpenX);
                  } else {
                    _commitCtrl.reverse();
                    _animateTo(0.0);
                  }
                } else if (_dragX > 0) {
                  if (_dragX >= commitDist ||
                      (vx > 980 && _dragX > cardWidth * 0.38)) {
                    FeedbackService.mediumImpact();
                    _commitCtrl.reverse();
                    widget.onToggleRead();
                    _animateTo(0.0);
                  } else if (_dragX >= 68 ||
                      (vx > 520 && _dragX >= 40)) {
                    _commitCtrl.reverse();
                    FeedbackService.selectionClick();
                    _animateTo(_leftOpenX);
                  } else {
                    _commitCtrl.reverse();
                    _animateTo(0.0);
                  }
                }
              },
              onHorizontalDragCancel: () {
                _isDragging = false;
                if (!_isRemoving) {
                  _commitCtrl.reverse();
                  _animateTo(0.0);
                }
              },
              child: AnimatedBuilder(
                animation: _commitCtrl,
                builder: (context, cardChild) {
                  final commitT = Curves.easeOutCubic.transform(_commitCtrl.value);

                  return Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.hardEdge,
                    children: [
                      // LEFT SIDE ACTIONS: Same-height Rounded Pills (Read/Unread + Pin)
                      if (_dragX > 0.5)
                        Positioned(
                          left: 0,
                          top: 0,
                          bottom: 0,
                          width: math.min(
                            cardWidth,
                            math.max(0.0, _dragX - _pillGap),
                          ),
                          child: LayoutBuilder(
                            builder: (context, actionBox) {
                              final pillH = actionBox.maxHeight;
                              final availW = math.min(
                                cardWidth,
                                math.max(0.0, _dragX - _pillGap),
                              );
                              final pinBg = isDark
                                  ? const Color(0xFF3F3F46)
                                  : const Color(0xFF64748B);
                              final readLabel = item.isRead ? 'Unread' : 'Read';
                              final readIcon = item.isRead
                                  ? Icons.mark_chat_unread_outlined
                                  : Icons.mark_chat_read_outlined;
                              final readCommitIcon = item.isRead
                                  ? Icons.mark_chat_unread_rounded
                                  : Icons.done_all_rounded;
                              final pinLabel = item.isPinned ? 'Unpin' : 'Pin';
                              final pinIcon = item.isPinned
                                  ? Icons.push_pin_rounded
                                  : Icons.push_pin_outlined;

                              final twoPillsEach = ((availW - _pillGap) / 2)
                                  .clamp(0.0, _actionWidth);
                              final readSlotW = twoPillsEach +
                                  (availW - twoPillsEach) * commitT;
                              final gapBetween = _pillGap *
                                  (1.0 - commitT) *
                                  (availW > _pillGap ? 1.0 : 0.0);
                              final pinSlotW =
                                  twoPillsEach * (1.0 - commitT);

                              return Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _buildMatchedActionPill(
                                    slotWidth: readSlotW,
                                    pillHeight: pillH,
                                    expandProgress: commitT,
                                    maxFullWidth: availW,
                                    color: AppTheme.brandColor,
                                    icon: readIcon,
                                    commitIcon: readCommitIcon,
                                    label: readLabel,
                                    onTap: () {
                                      FeedbackService.mediumImpact();
                                      _commitCtrl.reverse();
                                      widget.onToggleRead();
                                      _animateTo(0.0);
                                    },
                                  ),
                                  if (gapBetween > 0.2)
                                    SizedBox(width: gapBetween),
                                  if (pinSlotW > 0.2)
                                    Opacity(
                                      opacity: (1.0 - commitT * 1.4)
                                          .clamp(0.0, 1.0),
                                      child: _buildMatchedActionPill(
                                        slotWidth: pinSlotW,
                                        pillHeight: pillH,
                                        expandProgress: 0.0,
                                        maxFullWidth: _actionWidth,
                                        color: pinBg,
                                        icon: pinIcon,
                                        commitIcon: pinIcon,
                                        label: pinLabel,
                                        onTap: commitT > 0.3
                                            ? null
                                            : () {
                                                FeedbackService.mediumImpact();
                                                widget.onTogglePin();
                                                _animateTo(0.0);
                                              },
                                      ),
                                    ),
                                ],
                              );
                            },
                          ),
                        ),

                      // RIGHT SIDE ACTION: Same-height Rounded Pill (Delete)
                      if (_dragX < -0.5)
                        Positioned(
                          right: 0,
                          top: 0,
                          bottom: 0,
                          width: math.min(
                            cardWidth,
                            math.max(0.0, (-_dragX) - _pillGap),
                          ),
                          child: LayoutBuilder(
                            builder: (context, actionBox) {
                              final double pillH = actionBox.maxHeight;
                              final double availW = math.min(
                                cardWidth,
                                math.max(0.0, (-_dragX) - _pillGap),
                              );
                              return Align(
                                alignment: Alignment.centerRight,
                                child: _buildMatchedActionPill(
                                  slotWidth: availW,
                                  pillHeight: pillH,
                                  expandProgress: commitT,
                                  maxFullWidth: availW,
                                  color: AppTheme.dangerColor,
                                  icon: Icons.delete_outline_rounded,
                                  commitIcon: Icons.delete_forever_rounded,
                                  label: 'Delete',
                                  onTap: _commitDelete,
                                ),
                              );
                            },
                          ),
                        ),

                      // FOREGROUND NOTIFICATION CARD
                      cardChild!,
                    ],
                  );
                },
                child: Transform.translate(
                  offset: Offset(_dragX, 0),
                  child: Material(
                    color: item.isRead
                        ? theme.cardColor
                        : accent.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        if (_dragX.abs() > 4.0) {
                          _commitCtrl.reverse();
                          _animateTo(0.0);
                          return;
                        }
                        widget.onTap();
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
                              child: Icon(
                                NotificationsScreen._iconForType(item.type),
                                color: accent,
                                size: 20,
                              ),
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
                                      if (item.isPinned) ...[
                                        const SizedBox(width: 6),
                                        Icon(
                                          Icons.push_pin_rounded,
                                          size: 13.5,
                                          color: AppTheme.brandColor,
                                        ),
                                      ],
                                      if (!item.isRead) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          width: 8,
                                          height: 8,
                                          decoration: BoxDecoration(
                                            color: accent,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ],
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
                                        color: AppTheme.brandColor
                                            .withValues(alpha: 0.12),
                                        borderRadius: BorderRadius.circular(6),
                                        border: Border.all(
                                          color: AppTheme.brandColor
                                              .withValues(alpha: 0.3),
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
                                      color: secondaryTextColor
                                          .withValues(alpha: 0.75),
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
                ),
              ),
            );
          },
          ),
        ),
      ),
    );
  }
}
