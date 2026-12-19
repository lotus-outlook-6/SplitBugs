import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/utils/email_utils.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';

class InviteMemberDialog extends StatefulWidget {
  final BuildContext parentContext;
  final GroupModel group;
  final GroupsProvider groupsProvider;
  final String memberName;
  final bool logActivity;

  const InviteMemberDialog({
    super.key,
    required this.parentContext,
    required this.group,
    required this.groupsProvider,
    required this.memberName,
    this.logActivity = true,
  });

  static Future<void> show(
    BuildContext parentContext,
    GroupModel group,
    GroupsProvider groupsProvider,
    String memberName, {
    bool logActivity = true,
  }) {
    return showDialog<void>(
      context: parentContext,
      builder: (dialogCtx) => ScaffoldMessenger(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => Navigator.of(dialogCtx).pop(),
            child: Center(
              child: GestureDetector(
                onTap: () {},
                child: InviteMemberDialog(
                  parentContext: parentContext,
                  group: group,
                  groupsProvider: groupsProvider,
                  memberName: memberName,
                  logActivity: logActivity,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  State<InviteMemberDialog> createState() => _InviteMemberDialogState();
}

class _InviteMemberDialogState extends State<InviteMemberDialog> {
  late final TextEditingController _emailController;
  late String _selectedRole;
  late String _initialRole;
  String? _emailError;

  @override
  void initState() {
    super.initState();
    _initialRole = widget.group.roles[widget.memberName] ?? 'No role';
    _selectedRole = _initialRole;
    final savedEmail = widget.group.invitedEmails[widget.memberName] ?? '';
    _emailController = TextEditingController(text: savedEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  GroupModel get _currentGroup {
    return widget.groupsProvider.groups.cast<GroupModel?>().firstWhere(
          (g) => g?.id == widget.group.id,
          orElse: () => widget.group,
        ) ??
        widget.group;
  }

  bool _hasJoined(String role) {
    return role == 'Viewer' || role == 'Editor' || role == 'Admin';
  }

  bool _isEmailWithinCooldown(GroupModel group) {
    final invitedEmail = group.invitedEmails[widget.memberName];
    final invitedAt = group.invitedAt[widget.memberName];
    if (invitedEmail == null || invitedEmail.isEmpty || invitedAt == null) {
      return false;
    }
    return DateTime.now().difference(invitedAt) < const Duration(hours: 24);
  }

  void _showBottomMessage(
    String message, {
    Color backgroundColor = const Color(0xFF1E293B),
    bool onParent = false,
  }) {
    HapticFeedback.lightImpact();
    final targetContext = onParent ? widget.parentContext : context;
    final messenger = ScaffoldMessenger.of(targetContext);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
        backgroundColor: backgroundColor,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  int _roleLevel(String role) {
    if (role == 'Admin') return 3;
    if (role == 'Editor') return 2;
    if (role == 'Viewer') return 1;
    return 0;
  }

  String _roleLabel(String role) {
    switch (role) {
      case 'Editor':
        return 'Editor (Can add expenses)';
      case 'Admin':
        return 'Admin (Full access)';
      case 'Viewer':
        return 'Viewer (Read-only)';
      case 'Invited':
        return 'Invited (Invite sent)';
      default:
        return 'No role (Invite first)';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryText =
        theme.textTheme.bodySmall?.color ?? Colors.grey.shade500;
    final group = _currentGroup;
    final currentRole = group.roles[widget.memberName] ?? 'No role';
    final hasJoined = _hasJoined(currentRole);
    final isEmailLocked = _isEmailWithinCooldown(group);
    final isEmailValid = EmailUtils.isValidEmail(_emailController.text);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              hasJoined ? 'Member Access' : 'Invite Member',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            const Text(
              'Email Address',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            GestureDetector(
              onTap: isEmailLocked
                  ? () {
                      _showBottomMessage(
                        'Please wait 24 hours before sending an invitation to a different email address.',
                      );
                    }
                  : null,
              child: AbsorbPointer(
                absorbing: isEmailLocked,
                child: TextField(
                  controller: _emailController,
                  readOnly: isEmailLocked,
                  keyboardType: TextInputType.emailAddress,
                  style: TextStyle(
                    color: isEmailLocked ? secondaryText : theme.colorScheme.onSurface,
                  ),
                  onChanged: (value) {
                    setState(() {
                      if (value.trim().isEmpty) {
                        _emailError = null;
                      } else if (!EmailUtils.isValidEmail(value)) {
                        _emailError = 'Please enter a valid email address';
                      } else {
                        _emailError = null;
                      }
                    });
                  },
                  decoration: InputDecoration(
                    hintText: "Friend's email",
                    errorText: isEmailLocked ? null : _emailError,
                    filled: isEmailLocked,
                    fillColor: isEmailLocked
                        ? theme.dividerColor.withValues(alpha: 0.14)
                        : null,
                    suffixIcon: isEmailLocked
                        ? Icon(Icons.lock_outline, size: 18, color: secondaryText)
                        : null,
                    contentPadding:
                        const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: theme.dividerColor),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: theme.dividerColor),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Role',
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 8),
            if (!hasJoined)
              Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: theme.dividerColor.withValues(alpha: 0.14),
                  border: Border.all(color: theme.dividerColor),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      _roleLabel(currentRole),
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w400,
                        color: secondaryText,
                      ),
                    ),
                    Icon(Icons.lock_outline, color: secondaryText, size: 18),
                  ],
                ),
              )
            else
              LayoutBuilder(
                builder: (context, constraints) {
                  return Material(
                    color: theme.cardColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: BorderSide(color: theme.dividerColor),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: PopupMenuButton<String>(
                      position: PopupMenuPosition.under,
                      color: theme.cardColor,
                      elevation: 8,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(color: theme.dividerColor),
                      ),
                      constraints: BoxConstraints(
                        minWidth: constraints.maxWidth,
                        maxWidth: constraints.maxWidth,
                      ),
                      offset: const Offset(0, 8),
                      onSelected: (value) {
                        setState(() {
                          _selectedRole = value;
                        });
                      },
                      itemBuilder: (context) => ['Editor', 'Admin', 'Viewer'].map((role) {
                        final isSelected = _selectedRole == role;
                        return PopupMenuItem<String>(
                          value: role,
                          padding: EdgeInsets.zero,
                          height: 0,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 14,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? AppTheme.brandColor.withValues(alpha: 0.06)
                                  : Colors.transparent,
                              border: Border(
                                bottom: BorderSide(
                                  color: role != 'Viewer'
                                      ? theme.dividerColor
                                      : Colors.transparent,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  _roleLabel(role),
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight:
                                        isSelected ? FontWeight.w600 : FontWeight.w400,
                                    color: isSelected
                                        ? AppTheme.brandColor
                                        : theme.colorScheme.onSurface,
                                  ),
                                ),
                                if (isSelected)
                                  const Icon(
                                    Icons.check,
                                    color: AppTheme.brandColor,
                                    size: 18,
                                  ),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                      child: SizedBox(
                        height: 52,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                _roleLabel(_selectedRole),
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w400,
                                  color: theme.colorScheme.onSurface,
                                ),
                              ),
                              Icon(
                                Icons.keyboard_arrow_down,
                                color: theme.colorScheme.onSurface,
                                size: 20,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            const SizedBox(height: 28),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: () => _confirmRemoveMember(group),
                  icon: const Icon(
                    Icons.delete_outline,
                    color: AppTheme.dangerColor,
                    size: 20,
                  ),
                  label: const Text(
                    'Remove',
                    style: TextStyle(
                      color: AppTheme.dangerColor,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                ),
                Row(
                  children: [
                    TextButton(
                      onPressed: () {
                        FeedbackService.lightImpact();
                        Navigator.pop(context);
                      },
                      style: TextButton.styleFrom(
                        padding:
                            const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(color: Colors.grey, fontSize: 15),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (!hasJoined)
                      ElevatedButton(
                        onPressed: isEmailLocked
                            ? () {
                                FeedbackService.mediumImpact();
                                final updatedInvitedAt =
                                    Map<String, DateTime>.from(group.invitedAt);
                                updatedInvitedAt[widget.memberName] = DateTime.now();
                                widget.groupsProvider.updateGroup(
                                  group.copyWith(invitedAt: updatedInvitedAt),
                                );
                                _showBottomMessage(
                                  'Invitation sent! Please wait 24 hours to invite a different email.',
                                  backgroundColor: AppTheme.successColor,
                                );
                              }
                            : (isEmailValid
                                ? () {
                                    FeedbackService.mediumImpact();
                                    final email = _emailController.text.trim();
                                    final updatedEmails =
                                        Map<String, String>.from(group.invitedEmails);
                                    updatedEmails[widget.memberName] = email;
                                    final updatedInvitedAt =
                                        Map<String, DateTime>.from(group.invitedAt);
                                    updatedInvitedAt[widget.memberName] = DateTime.now();
                                    final updatedRoles =
                                        Map<String, String>.from(group.roles);
                                    updatedRoles[widget.memberName] = 'Invited';

                                    widget.groupsProvider.updateGroup(
                                      group.copyWith(
                                        roles: updatedRoles,
                                        invitedEmails: updatedEmails,
                                        invitedAt: updatedInvitedAt,
                                      ),
                                    );
                                    setState(() {
                                      _emailError = null;
                                    });
                                    _showBottomMessage(
                                      'Invitation sent! Please wait 24 hours to invite a different email.',
                                      backgroundColor: AppTheme.successColor,
                                    );
                                  }
                                : null),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.brandColor,
                          foregroundColor: Colors.white,
                          disabledBackgroundColor:
                              AppTheme.brandColor.withValues(alpha: 0.35),
                          disabledForegroundColor: Colors.white.withValues(alpha: 0.7),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          elevation: 0,
                        ),
                        child: Text(isEmailLocked ? 'Re-invite' : 'Send Invite'),
                      )
                    else
                      ElevatedButton(
                        onPressed: () {
                          FeedbackService.mediumImpact();
                          final updatedRoles = Map<String, String>.from(group.roles);
                          updatedRoles[widget.memberName] = _selectedRole;
                          widget.groupsProvider.updateGroup(
                            group.copyWith(roles: updatedRoles),
                          );

                          final oldLevel = _roleLevel(_initialRole);
                          final newLevel = _roleLevel(_selectedRole);
                          final isUpgrade = newLevel > oldLevel;

                          _showBottomMessage(
                            '${widget.memberName} is now $_selectedRole',
                            backgroundColor:
                                isUpgrade ? AppTheme.successColor : Colors.black87,
                            onParent: true,
                          );

                          if (widget.logActivity && oldLevel != newLevel) {
                            try {
                              final activityProvider = Provider.of<ActivityProvider>(
                                context,
                                listen: false,
                              );
                              final actionText = isUpgrade ? 'upgraded' : 'downgraded';
                              activityProvider.logActivity(
                                group.id,
                                'You $actionText ${widget.memberName} to $_selectedRole',
                              );
                            } catch (_) {}
                          }

                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.brandColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                          elevation: 0,
                        ),
                        child: const Text('Save'),
                      ),
                  ],
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _confirmRemoveMember(GroupModel group) {
    final theme = Theme.of(context);
    FeedbackService.heavyImpact();
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.dangerColor.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.person_remove_outlined,
                  color: AppTheme.dangerColor,
                  size: 26,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Remove ${widget.memberName}?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Are you sure you want to remove ${widget.memberName} from "${group.name}"?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: theme.textTheme.bodySmall?.color,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        FeedbackService.selectionClick();
                        Navigator.pop(dialogContext);
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        side: BorderSide(color: theme.dividerColor),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(color: theme.colorScheme.onSurface),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        FeedbackService.heavyImpact();
                        Navigator.pop(dialogContext);
                        final updatedMembers = List<String>.from(group.members)
                          ..remove(widget.memberName);
                        final updatedRoles = Map<String, String>.from(group.roles)
                          ..remove(widget.memberName);
                        final updatedEmails =
                            Map<String, String>.from(group.invitedEmails)
                              ..remove(widget.memberName);
                        final updatedInvitedAt =
                            Map<String, DateTime>.from(group.invitedAt)
                              ..remove(widget.memberName);

                        widget.groupsProvider.updateGroup(
                          group.copyWith(
                            members: updatedMembers,
                            roles: updatedRoles,
                            invitedEmails: updatedEmails,
                            invitedAt: updatedInvitedAt,
                          ),
                        );

                        if (widget.logActivity) {
                          try {
                            final activityProvider = Provider.of<ActivityProvider>(
                              context,
                              listen: false,
                            );
                            activityProvider.logActivity(
                              group.id,
                              'You removed ${widget.memberName} from the group',
                            );
                          } catch (_) {}
                        }

                        _showBottomMessage(
                          '${widget.memberName} removed from group',
                          backgroundColor: AppTheme.dangerColor,
                          onParent: true,
                        );
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.dangerColor,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: const Text('Remove'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
