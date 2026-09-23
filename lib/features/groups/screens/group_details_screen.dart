import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/utils/color_utils.dart';
import 'package:splitsbug_app/features/groups/widgets/add_expense_sheet.dart';
import 'package:splitsbug_app/core/widgets/hollow_airplane_icon.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/widgets/user_avatar.dart';

class GroupDetailsScreen extends StatelessWidget {
  final String groupId;

  const GroupDetailsScreen({super.key, required this.groupId});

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
                      Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(top: 12, bottom: 8),
                        decoration: BoxDecoration(
                          color: Colors.grey.shade300,
                          borderRadius: BorderRadius.circular(2),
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
                        decoration: const InputDecoration(
                          hintText: 'Search members...',
                          prefixIcon: Icon(Icons.search, color: Colors.grey),
                          contentPadding: EdgeInsets.symmetric(vertical: 0, horizontal: 16),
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
                    return PopupMenuButton<String>(
                      position: PopupMenuPosition.under,
                      color: Colors.white,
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
                                  color: role != 'Viewer' ? Colors.grey.withValues(alpha: 0.1) : Colors.transparent,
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
                                    color: isSelected ? const Color(0xFF6366F1) : const Color(0xFF1F1F1F),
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
                          color: Colors.white,
                          border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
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
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w400, color: Color(0xFF1F1F1F)),
                            ),
                            const Icon(Icons.keyboard_arrow_down, color: Colors.black87, size: 20),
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


  Widget _buildTypeBackgroundIcon(String type) {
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

  Widget _buildHeader(BuildContext context, GroupModel group, Color groupColor) {
    return Container(
      width: double.infinity,
      color: groupColor,
      child: SafeArea(
        bottom: false,
        child: Stack(
          children: [
            // Faded background icon
            Positioned(
              right: -50,
              top: 0,
              bottom: -50,
              child: Transform.rotate(
                angle: -0.3,
                child: _buildTypeBackgroundIcon(group.type),
              ),
            ),
            
            // Content
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      InkWell(
                        onTap: () => context.pop(),
                        borderRadius: BorderRadius.circular(24),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.arrow_back, color: Colors.white, size: 22),
                        ),
                      ),
                      InkWell(
                        onTap: () => context.go('/groups/${group.id}/settings'),
                        borderRadius: BorderRadius.circular(24),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.settings_outlined, color: Colors.white, size: 22),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Text(
                    group.name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 32,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GestureDetector(
                    onTap: () => _showMembersList(context, group),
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
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, GroupModel group) {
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
            child: InkWell(
              onTap: () {},
              borderRadius: BorderRadius.circular(24),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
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
            child: InkWell(
              onTap: () {
                showModalBottomSheet(
                  context: context,
                  isScrollControlled: true,
                  backgroundColor: Colors.transparent,
                  builder: (context) => AddExpenseSheet(group: group),
                );
              },
              borderRadius: BorderRadius.circular(24),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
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
        ],
      ),
    );
  }

  Widget _buildBalancesCard(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Balances',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 24),
          Text(
            'No balances to settle right now.',
            style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _buildCommentsCard(BuildContext context, Color groupColor) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              'Comments',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              'No comments yet. Start the conversation!',
              style: TextStyle(
                color: Colors.grey.shade500,
                fontSize: 15,
              ),
            ),
          ),
          const SizedBox(height: 48),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(color: Theme.of(context).dividerColor),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Row(
                children: [
                  const SizedBox(width: 8),
                  // User Avatar
                  UserAvatar(
                    radius: 16,
                    name: StorageService.getString('user_name') ?? 'Me',
                    base64Image: StorageService.getString('user_pfp_base64'),
                    themeColorHex: StorageService.getString('user_pfp_color'),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextField(
                      decoration: InputDecoration(
                        hintText: 'Add a comment...',
                        hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 15),
                        filled: false,
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                      ),
                    ),
                  ),
                  Container(
                    margin: const EdgeInsets.all(4),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: groupColor,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.send_rounded, color: Colors.white, size: 16),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityCard(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Theme.of(context).dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 24, left: 24, right: 24, bottom: 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Activity',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Theme.of(context).colorScheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: Theme.of(context).dividerColor),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 64),
            child: Center(
              child: Text(
                'No expenses yet. Add one above!',
                style: TextStyle(
                  color: Colors.grey.shade500,
                  fontSize: 15,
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
          return const Scaffold(
            body: Center(child: Text('Group not found')),
          );
        }

        final groupColor = ColorUtils.getColorForId(group.id);

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: CustomScrollView(
            slivers: [
              SliverToBoxAdapter(
                child: _buildHeader(context, group, groupColor),
              ),
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0),
                  child: Column(
                    children: [
                      _buildActionButtons(context, group),
                      _buildBalancesCard(context),
                      const SizedBox(height: 16),
                      _buildCommentsCard(context, groupColor),
                      const SizedBox(height: 16),
                      _buildActivityCard(context),
                      const SizedBox(height: 32),
                    ],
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
