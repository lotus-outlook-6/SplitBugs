import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/screens/group_settings_screen.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/utils/color_utils.dart';
import 'package:splitsbug_app/features/groups/widgets/add_expense_dialog.dart';
import 'package:splitsbug_app/core/widgets/hollow_airplane_icon.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/widgets/user_avatar.dart';
import 'package:splitsbug_app/features/groups/widgets/activity_card.dart';
import 'package:splitsbug_app/features/groups/widgets/balances_card.dart';
import 'package:splitsbug_app/features/groups/widgets/comments_card.dart';
import 'package:splitsbug_app/features/groups/widgets/settle_up_dialog.dart';

class GroupDetailsScreen extends StatelessWidget {
  final String groupId;
  final String? initialExpenseId;
  final bool openSettleUp;
  final bool openComments;

  const GroupDetailsScreen({
    super.key,
    required this.groupId,
    this.initialExpenseId,
    this.openSettleUp = false,
    this.openComments = false,
  });

  void _showMembersList(BuildContext context, GroupModel group) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        String searchQuery = '';
        return StatefulBuilder(
          builder: (context, setState) {
            return Consumer<GroupsProvider>(
              builder: (context, groupsProvider, child) {
                final currentGroup = groupsProvider.groups.firstWhere((g) => g.id == group.id, orElse: () => group);
                final displayedMembers = currentGroup.sortedMembers.where((member) {
                  final isMe = member.endsWith('(You)');
                  final displayName = isMe 
                      ? '${StorageService.getString('user_name') ?? member.replaceAll('(You)', '').trim()} (You)' 
                      : member;
                  return displayName.toLowerCase().contains(searchQuery.toLowerCase());
                }).toList();

            return Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.of(context).viewInsets.bottom,
              ),
              child: SafeArea(
                child: Container(
                  height: MediaQuery.of(context).size.height * 0.7,
                  child: ScaffoldMessenger(
                    child: Scaffold(
                      backgroundColor: Colors.transparent,
                      body: Column(
                    children: [
                      MouseRegion(
                        cursor: SystemMouseCursors.click,
                        child: Container(
                          width: 40,
                          height: 4,
                          margin: const EdgeInsets.only(top: 12, bottom: 8),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade300,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    const Text(
                      'Group Members',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 16),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: TextField(
                        onChanged: (value) {
                          setState(() {
                            searchQuery = value;
                          });
                        },
                        decoration: InputDecoration(
                          hintText: 'Search members...',
                          prefixIcon: const Icon(Icons.search, color: Colors.grey),
                          contentPadding: const EdgeInsets.symmetric(vertical: 0, horizontal: 16),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade300)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: Colors.grey.shade400, width: 1.5)),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Flexible(
                      child: ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        shrinkWrap: true,
                        itemCount: displayedMembers.length,
                        itemBuilder: (context, index) {
                          final member = displayedMembers[index];
                          final memberColor = ColorUtils.getColorForString(member);
                          final isMe = member.endsWith('(You)');
                          final displayName = isMe 
                              ? '${StorageService.getString('user_name') ?? member.replaceAll('(You)', '').trim()} (You)' 
                              : member;
                          
                          return Container(
                            key: ValueKey(member),
                            margin: const EdgeInsets.only(bottom: 8),
                            decoration: BoxDecoration(
                              color: Theme.of(context).colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                              leading: isMe 
                                  ? UserAvatar(
                                      radius: 20,
                                      name: StorageService.getString('user_name') ?? member.replaceAll('(You)', '').trim(),
                                      base64Image: StorageService.getString('user_pfp_base64'),
                                      themeColorHex: StorageService.getString('user_pfp_color'),
                                    )
                                  : CircleAvatar(
                                      backgroundColor: memberColor.withValues(alpha: 0.15),
                                      child: Text(
                                        member.isNotEmpty ? member[0].toUpperCase() : '?',
                                        style: TextStyle(
                                          color: memberColor,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                              title: Text(displayName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                              subtitle: Text(
                                member == currentGroup.members[0] ? 'Admin' : (currentGroup.roles[member] ?? 'Viewer'),
                                style: TextStyle(color: Colors.grey.shade500, fontSize: 13)
                              ),
                              trailing: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    children: [
                                      Text(
                                        'SETTLED UP',
                                        style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.bold),
                                      ),
                                      const Text(
                                        '₹0.00',
                                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                  if (member != currentGroup.members[0]) ...[
                                    IconButton(
                                      icon: const Icon(Icons.more_vert, color: Colors.grey, size: 20),
                                      onPressed: () {
                                        _showInviteMemberDialog(context, currentGroup, groupsProvider, member);
                                      },
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
              },
            );
          },
        );
      },
    );
  }

  void _showInviteMemberDialog(BuildContext parentContext, GroupModel group, GroupsProvider groupsProvider, String memberName) {
    final String initialRole = group.roles[memberName] ?? 'Viewer';
    String selectedRole = initialRole;
    final TextEditingController emailController = TextEditingController();
    String? emailError;
    bool isRoleDropdownOpen = false;

    showDialog(
      context: parentContext,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
            final bool hasEmail = emailController.text.trim().isNotEmpty;
            return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Invite Member',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                const Text(
                  'Email Address',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: emailController,
                  onChanged: (value) {
                    setState(() {
                      emailError = null; // Clear error on typing
                    });
                  },
                  decoration: InputDecoration(
                    hintText: "Friend's email",
                    errorText: emailError,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey.shade300),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide(color: Colors.grey.shade200),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Role',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
                ),
                const SizedBox(height: 8),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final theme = Theme.of(context);
                    return PopupMenuButton<String>(
                      position: PopupMenuPosition.under,
                      color: theme.cardColor,
                      elevation: 8,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      constraints: BoxConstraints(
                        minWidth: constraints.maxWidth,
                        maxWidth: constraints.maxWidth,
                      ),
                      offset: const Offset(0, 8),
                      onSelected: (value) {
                        setState(() {
                          selectedRole = value;
                        });
                      },
                      itemBuilder: (context) => ['Editor', 'Admin', 'Viewer'].map((role) {
                        final isSelected = selectedRole == role;
                        final roleText = role == 'Editor' 
                            ? 'Editor (Can add expenses)' 
                            : role == 'Admin' 
                                ? 'Admin (Full access)' 
                                : 'Viewer (Read-only)';
                        return PopupMenuItem<String>(
                          value: role,
                          padding: EdgeInsets.zero,
                          height: 0,
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            decoration: BoxDecoration(
                              color: isSelected ? const Color(0xFF6366F1).withValues(alpha: 0.05) : Colors.transparent,
                              border: Border(
                                bottom: BorderSide(
                                  color: role != 'Viewer' ? theme.dividerColor : Colors.transparent,
                                ),
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  roleText,
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                                    color: isSelected ? const Color(0xFF6366F1) : theme.colorScheme.onSurface,
                                  ),
                                ),
                                if (isSelected)
                                  const Icon(Icons.check, color: Color(0xFF6366F1), size: 18),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                      child: Container(
                        height: 52,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        decoration: BoxDecoration(
                          color: theme.cardColor,
                          border: Border.all(color: theme.dividerColor),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              selectedRole == 'Editor' 
                                  ? 'Editor (Can add expenses)' 
                                  : selectedRole == 'Admin' 
                                      ? 'Admin (Full access)' 
                                      : 'Viewer (Read-only)',
                              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: theme.colorScheme.onSurface),
                            ),
                            Icon(Icons.keyboard_arrow_down, color: theme.colorScheme.onSurface, size: 20),
                          ],
                        ),
                      ),
                    );
                  }
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        final updatedMembers = List<String>.from(group.members)..remove(memberName);
                        final updatedRoles = Map<String, String>.from(group.roles)..remove(memberName);
                        groupsProvider.updateGroup(group.copyWith(members: updatedMembers, roles: updatedRoles));
                        ScaffoldMessenger.of(parentContext).showSnackBar(
                          SnackBar(
                            content: Text('$memberName removed from group'),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: const Color(0xFFEF4444),
                            duration: const Duration(seconds: 2),
                          ),
                        );
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.delete_outline, color: Color(0xFFEF4444), size: 20),
                      label: const Text('Remove', style: TextStyle(color: Color(0xFFEF4444), fontWeight: FontWeight.w500)),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    Row(
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: const Text('Cancel', style: TextStyle(color: Colors.grey, fontSize: 15)),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            if (hasEmail) {
                              final email = emailController.text.trim();
                              final bool isValid = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email);
                              if (!isValid) {
                                setState(() {
                                  emailError = 'Please enter a valid email address';
                                });
                                return;
                              }
                            }
                            
                            final updatedRoles = Map<String, String>.from(group.roles);
                            updatedRoles[memberName] = selectedRole;
                            groupsProvider.updateGroup(group.copyWith(roles: updatedRoles));
                            int getRoleLevel(String role) {
                              if (role == 'Admin') return 3;
                              if (role == 'Editor') return 2;
                              return 1;
                            }
                            int oldLevel = getRoleLevel(initialRole);
                            int newLevel = getRoleLevel(selectedRole);
                            bool isUpgrade = newLevel > oldLevel;
                            Color snackBarColor = isUpgrade ? const Color(0xFF10B981) : Colors.black87;

                            ScaffoldMessenger.of(parentContext).showSnackBar(
                              SnackBar(
                                content: Text('$memberName is now $selectedRole'),
                                behavior: SnackBarBehavior.floating,
                                backgroundColor: snackBarColor,
                                duration: const Duration(seconds: 2),
                              ),
                            );
                            Navigator.pop(context);
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF6366F1), // Purple-blue button color from mockup
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            elevation: 0,
                          ),
                          child: Text(hasEmail ? 'Send Invite' : 'Save'),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
            );
          },
        );
      },
    );
  }


  static Widget buildTypeBackgroundIcon(String type) {
    IconData iconData;
    switch (type) {
      case 'Home':
        iconData = Icons.home_outlined;
        break;
      case 'Couple':
        iconData = Icons.favorite_border;
        break;
      case 'Other':
        iconData = Icons.list;
        break;
      case 'Trip':
      default:
        return const HollowAirplaneIcon(
          color: Colors.white24,
          size: 240,
          strokeWidth: 2.0,
        );
    }
    return Icon(
      iconData,
      color: Colors.white24,
      size: 240,
    );
  }

  Widget _buildActionButtons(BuildContext context, GroupModel group, bool applyExpiryRules) {
    final myName = StorageService.getString('user_name');
    final displayName = (myName != null && myName.trim().isNotEmpty) ? myName : 'Me';
    final currentUserName = group.members.firstWhere(
      (m) => m.contains(displayName) && m.contains('(You)'), 
      orElse: () => group.members.isNotEmpty ? group.members.first : 'Me'
    );
    final isAdmin = currentUserName == group.members.first || group.roles[currentUserName] == 'Admin';
    final isLocked = applyExpiryRules && !isAdmin;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 16.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: Theme.of(context).dividerColor),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: MouseRegion(
              cursor: isLocked ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
              child: InkWell(
                onTap: isLocked ? () {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Contact group admin to make changes')));
                } : () {
                final allDebts = BalancesCard.calculatePairwiseDebts(group, currentUserName);
                
                if (allDebts.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('There are no balances to settle.')),
                  );
                  return;
                }

                showGeneralDialog(
                  context: context,
                  barrierDismissible: true,
                  barrierLabel: 'Dismiss',
                  transitionDuration: const Duration(milliseconds: 300),
                  pageBuilder: (context, animation, secondaryAnimation) {
                    return SettleUpDialog(group: group, allDebts: allDebts);
                  },
                  transitionBuilder: (context, animation, secondaryAnimation, child) {
                    final curvedAnimation = CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                      reverseCurve: Curves.easeInCubic,
                    );
                    return SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.0, 0.25),
                        end: Offset.zero,
                      ).animate(curvedAnimation),
                      child: FadeTransition(
                        opacity: curvedAnimation,
                        child: child,
                      ),
                    );
                  },
                );
              },
              borderRadius: BorderRadius.circular(24),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Text(
                  'Settle Up',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurface,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
          ),
          const SizedBox(width: 12),
          Container(
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.onSurface,
              borderRadius: BorderRadius.circular(24),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.1),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: MouseRegion(
              cursor: isLocked ? SystemMouseCursors.forbidden : SystemMouseCursors.click,
              child: InkWell(
                onTap: isLocked ? () {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Contact group admin to make changes')));
                } : () {
                showGeneralDialog(
                  context: context,
                  barrierDismissible: true,
                  barrierLabel: 'AddExpense',
                  barrierColor: Colors.black54,
                  transitionDuration: const Duration(milliseconds: 300),
                  pageBuilder: (context, animation, secondaryAnimation) => AddExpenseDialog(group: group),
                  transitionBuilder: (context, animation, secondaryAnimation, child) {
                    final curvedAnimation = CurvedAnimation(
                      parent: animation,
                      curve: Curves.easeOutCubic,
                      reverseCurve: Curves.easeInCubic,
                    );
                    return SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0.0, 0.25),
                        end: Offset.zero,
                      ).animate(curvedAnimation),
                      child: FadeTransition(
                        opacity: curvedAnimation,
                        child: child,
                      ),
                    );
                  },
                );
              },
              borderRadius: BorderRadius.circular(24),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: Row(
                  children: [
                    const Icon(Icons.add_box_outlined, color: Colors.white, size: 18),
                    const SizedBox(width: 8),
                    const Text(
                      'Add Expense',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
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
  }







  @override
  Widget build(BuildContext context) {
    return Consumer<GroupsProvider>(
      builder: (context, groupsProvider, child) {
        final GroupModel? group = groupsProvider.groups.cast<GroupModel?>().firstWhere(
              (g) => g?.id == groupId,
              orElse: () => null,
            );

        if (group == null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (context.mounted) {
              Navigator.of(context).popUntil((route) => route.isFirst);
              context.go('/groups');
            }
          });
          return Scaffold(
            backgroundColor: Theme.of(context).scaffoldBackgroundColor,
            body: const SizedBox.shrink(),
          );
        }

        final hasPending = BalancesCard.calculatePairwiseDebts(group, '').isNotEmpty;
        bool isExpired = false;
        int daysLeft = 0;
        if (group.endDate != null) {
          final now = DateTime.now();
          final today = DateTime(now.year, now.month, now.day);
          final endDate = DateTime(group.endDate!.year, group.endDate!.month, group.endDate!.day);
          daysLeft = endDate.difference(today).inDays;
          if (daysLeft < 0) {
            isExpired = true;
          }
        }
        final applyExpiryRules = isExpired && hasPending;
        final groupColor = applyExpiryRules ? Colors.grey.shade600 : group.avatarColor;

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: _GroupDetailsScrollBody(
            group: group,
            groupColor: groupColor,
            onMembersTap: () => _showMembersList(context, group),
            actionButtons: _buildActionButtons(context, group, applyExpiryRules),
            initialExpenseId: initialExpenseId,
            openSettleUp: openSettleUp,
            openComments: openComments,
          ),
        );
      },
    );
  }
}

class _GroupDetailsScrollBody extends StatefulWidget {
  final GroupModel group;
  final Color groupColor;
  final VoidCallback onMembersTap;
  final Widget actionButtons;
  final String? initialExpenseId;
  final bool openSettleUp;
  final bool openComments;

  const _GroupDetailsScrollBody({
    required this.group,
    required this.groupColor,
    required this.onMembersTap,
    required this.actionButtons,
    this.initialExpenseId,
    this.openSettleUp = false,
    this.openComments = false,
  });

  @override
  State<_GroupDetailsScrollBody> createState() => _GroupDetailsScrollBodyState();
}

class _GroupDetailsScrollBodyState extends State<_GroupDetailsScrollBody> {
  final ScrollController _scrollController = ScrollController();
  final GlobalKey<CommentsCardState> _commentsKey = GlobalKey<CommentsCardState>();

  @override
  void initState() {
    super.initState();
    if (widget.openSettleUp || widget.openComments) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (widget.openSettleUp) {
          final myName = StorageService.getString('user_name') ?? 'You';
          String userIdentifier = '$myName (You)';
          for (final m in widget.group.members) {
            if (m.endsWith('(You)')) {
              userIdentifier = m;
              break;
            }
          }
          final allDebts = BalancesCard.calculatePairwiseDebts(widget.group, userIdentifier);
          if (allDebts.isNotEmpty) {
            showGeneralDialog(
              context: context,
              barrierDismissible: true,
              barrierLabel: 'Dismiss',
              transitionDuration: const Duration(milliseconds: 300),
              pageBuilder: (context, animation, secondaryAnimation) {
                return SettleUpDialog(group: widget.group, allDebts: allDebts);
              },
            );
          }
        } else if (widget.openComments) {
          _commentsKey.currentState?.expandComments();
          if (_scrollController.hasClients) {
            _scrollController.animateTo(
              _scrollController.position.maxScrollExtent,
              duration: const Duration(milliseconds: 400),
              curve: Curves.easeOut,
            );
          }
        }
      });
    }
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (scrollInfo) {
        final commentsState = _commentsKey.currentState;
        if (commentsState == null) return false;

        if (scrollInfo is ScrollUpdateNotification && scrollInfo.depth == 0) {
          // Close comments only if the user explicitly overscrolls (pulls down) at the top
          if (scrollInfo.metrics.pixels < scrollInfo.metrics.minScrollExtent) {
            if (commentsState.isExpanded) {
              commentsState.closeComments();
            }
          }
        }

        return false;
      },
      child: CustomScrollView(
        controller: _scrollController,
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: _GroupHeaderDelegate(
              context: context,
              group: widget.group,
              groupColor: widget.groupColor,
              topPadding: MediaQuery.of(context).padding.top,
              onMembersTap: widget.onMembersTap,
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Column(
                children: [
                  _SlideInCard(
                    delayMs: 80,
                    child: widget.actionButtons,
                  ),
                  _SlideInCard(
                    delayMs: 140,
                    child: BalancesCard(group: widget.group),
                  ),
                  const SizedBox(height: 16),
                  _SlideInCard(
                    delayMs: 200,
                    child: ActivityCard(
                      group: widget.group,
                      parentScrollController: _scrollController,
                      initialExpandedExpenseId: widget.initialExpenseId,
                    ),
                  ),
                  const SizedBox(height: 16),
                  _SlideInCard(
                    delayMs: 260,
                    child: CommentsCard(
                      key: _commentsKey,
                      group: widget.group,
                      groupColor: widget.groupColor,
                      parentScrollController: _scrollController,
                    ),
                  ),
                  SizedBox(height: 56.0 + math.max(MediaQuery.paddingOf(context).bottom, 16.0)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GroupHeaderDelegate extends SliverPersistentHeaderDelegate {
  final BuildContext context;
  final GroupModel group;
  final Color groupColor;
  final double topPadding;
  final VoidCallback onMembersTap;

  _GroupHeaderDelegate({
    required this.context,
    required this.group,
    required this.groupColor,
    required this.topPadding,
    required this.onMembersTap,
  });

  @override
  double get minExtent => 60.0 + topPadding;

  @override
  double get maxExtent => 210.0 + topPadding;

  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) {
    final double collapseRange = maxExtent - minExtent;
    final double progress = collapseRange > 0 ? (shrinkOffset / collapseRange).clamp(0.0, 1.0) : 0.0;
    // Fade out title, badge, and watermark smoothly as user scrolls down
    final double fadeOut = (1.0 - progress * 1.5).clamp(0.0, 1.0);

    return SizedBox.expand(
      child: Material(
        color: groupColor,
        elevation: progress > 0.9 ? 2.0 : 0.0,
        shadowColor: Colors.black26,
        child: Stack(
          clipBehavior: Clip.hardEdge,
          children: [
          // Faded background icon
          if (fadeOut > 0.01)
            Positioned(
              right: -50,
              top: 0,
              bottom: -50,
              child: Opacity(
                opacity: fadeOut,
                child: Transform.rotate(
                  angle: -0.3,
                  child: GroupDetailsScreen.buildTypeBackgroundIcon(group.type),
                ),
              ),
            ),

          // Pinned Top Bar (circular back button & circular settings gear button)
          Positioned(
            top: topPadding + 10,
            left: 16,
            right: 16,
            height: 40,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  onTap: () => Navigator.of(context).pop(),
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(Icons.arrow_back, color: Colors.white, size: 22),
                    ),
                  ),
                ),
                InkWell(
                  onTap: () {
                    SystemNavigator.routeInformationUpdated(uri: Uri.parse('/groups/${group.id}/settings'));
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => GroupSettingsScreen(groupId: group.id),
                        settings: RouteSettings(name: '/groups/${group.id}/settings'),
                      ),
                    ).then((_) {
                      SystemNavigator.routeInformationUpdated(uri: Uri.parse('/groups/${group.id}'));
                    });
                  },
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.15),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(Icons.settings_outlined, color: Colors.white, size: 22),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Title & Members Badge (smoothly fade out during collapse)
          if (fadeOut > 0.01)
            Positioned(
              top: topPadding + 62,
              left: 16,
              right: 16,
              child: Opacity(
                opacity: fadeOut,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      group.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        GestureDetector(
                          onTap: onMembersTap,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(Icons.people_outline, color: Colors.white, size: 16),
                                const SizedBox(width: 6),
                                Text(
                                  '${group.members.length} ${group.members.length == 1 ? 'person' : 'people'}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        Builder(
                          builder: (context) {
                            final hasPending = BalancesCard.calculatePairwiseDebts(group, '').isNotEmpty;
                            if (group.endDate != null && hasPending) {
                              final now = DateTime.now();
                              final today = DateTime(now.year, now.month, now.day);
                              final endDate = DateTime(group.endDate!.year, group.endDate!.month, group.endDate!.day);
                              final daysLeft = endDate.difference(today).inDays;
                              final isExpired = daysLeft < 0;

                              return Padding(
                                padding: const EdgeInsets.only(left: 8.0),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.15),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(Icons.calendar_today_outlined, color: Colors.white, size: 14),
                                      const SizedBox(width: 6),
                                      Text(
                                        isExpired ? 'Expired' : '$daysLeft days left',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 14,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }
                            return const SizedBox.shrink();
                          }
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _GroupHeaderDelegate oldDelegate) {
    return oldDelegate.group != group ||
        oldDelegate.groupColor != groupColor ||
        oldDelegate.topPadding != topPadding;
  }
}

class _SlideInCard extends StatefulWidget {
  final Widget child;
  final int delayMs;

  const _SlideInCard({
    Key? key,
    required this.child,
    this.delayMs = 0,
  }) : super(key: key);

  @override
  State<_SlideInCard> createState() => _SlideInCardState();
}

class _SlideInCardState extends State<_SlideInCard> with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<Offset> _slideAnimation;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    ));

    if (widget.delayMs > 0) {
      Future.delayed(Duration(milliseconds: widget.delayMs), () {
        if (mounted) _controller.forward();
      });
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: widget.child,
      ),
    );
  }
}

