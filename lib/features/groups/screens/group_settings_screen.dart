import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/utils/color_utils.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/widgets/user_avatar.dart';
import 'package:splitsbug_app/core/widgets/hollow_airplane_icon.dart';
import 'package:splitsbug_app/features/groups/screens/create_group_screen.dart';

class GroupSettingsScreen extends StatefulWidget {
  final String groupId;

  const GroupSettingsScreen({super.key, required this.groupId});

  @override
  State<GroupSettingsScreen> createState() => _GroupSettingsScreenState();
}

class _GroupSettingsScreenState extends State<GroupSettingsScreen> {

  Widget _buildTypeIcon(String type) {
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
          color: Colors.white,
          size: 32,
          strokeWidth: 2.0,
        );
    }
    return Icon(
      iconData,
      color: Colors.white,
      size: 32,
    );
  }

  void _showManageMembersDialog(BuildContext context, GroupModel group, GroupsProvider groupsProvider) {
    final List<String> newMembers = [];
    final TextEditingController memberController = TextEditingController();
    final ScrollController scrollController = ScrollController();
    final FocusNode memberFocusNode = FocusNode();

    showDialog(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setState) {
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
                          'Manage members',
                          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '${group.members.length + newMembers.length}/100',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: (group.members.length + newMembers.length) >= 100
                                ? Colors.red
                                : Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      height: 48,
                      child: SingleChildScrollView(
                        controller: scrollController,
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            // Existing members
                            ...group.members.asMap().entries.map((entry) {
                              final index = entry.key;
                              final member = entry.value;
                              final isAdmin = index == 0;
                              return Padding(
                                padding: const EdgeInsets.only(right: 8.0),
                                child: Chip(
                                  label: Text(
                                    member,
                                    style: TextStyle(color: isAdmin ? Colors.white : null, fontSize: 13),
                                  ),
                                  backgroundColor: isAdmin ? AppTheme.brandColor : Colors.grey.shade200,
                                  side: BorderSide.none,
                                ),
                              );
                            }),
                            // New members
                            ...newMembers.map((member) {
                              return Padding(
                                padding: const EdgeInsets.only(right: 8.0),
                                child: Chip(
                                  label: Text(member, style: const TextStyle(color: Colors.white, fontSize: 13)),
                                  backgroundColor: AppTheme.brandColor,
                                  deleteIcon: const Icon(Icons.close, color: Colors.white, size: 16),
                                  onDeleted: () {
                                    setState(() {
                                      newMembers.remove(member);
                                    });
                                  },
                                ),
                              );
                            }),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text(
                      'PRESS ENTER TO KEEP ADDING MEMBERS',
                      style: TextStyle(fontSize: 10, color: Colors.grey.shade500, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: memberController,
                      focusNode: memberFocusNode,
                      enabled: (group.members.length + newMembers.length) < 100,
                      onSubmitted: (value) {
                        final text = value.trim();
                        if (group.members.length + newMembers.length >= 100) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('A group can have a maximum of 100 members.'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                          return;
                        }
                        if (text.isNotEmpty && !group.members.contains(text) && !newMembers.contains(text)) {
                          setState(() {
                            newMembers.add(text);
                            memberController.clear();
                          });
                          memberFocusNode.requestFocus();
                          WidgetsBinding.instance.addPostFrameCallback((_) {
                            if (scrollController.hasClients) {
                              scrollController.animateTo(
                                scrollController.position.maxScrollExtent,
                                duration: const Duration(milliseconds: 300),
                                curve: Curves.easeOut,
                              );
                            }
                          });
                        }
                      },
                      decoration: InputDecoration(
                        hintText: (group.members.length + newMembers.length) >= 100
                            ? 'Member limit reached (100 max)'
                            : 'Add a person...',
                        hintStyle: TextStyle(color: Colors.grey.shade400),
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
                    const SizedBox(height: 24),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton(
                        onPressed: () {
                          if (newMembers.isNotEmpty) {
                            if (group.members.length + newMembers.length > 100) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('A group can have a maximum of 100 members.')),
                              );
                              return;
                            }
                            final updatedMembers = List<String>.from(group.members)..addAll(newMembers);
                            final updatedRoles = Map<String, String>.from(group.roles);
                            for (var m in newMembers) {
                              updatedRoles[m] = 'Viewer';
                            }
                            groupsProvider.updateGroup(group.copyWith(members: updatedMembers, roles: updatedRoles));
                          }
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.brandColor,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                        ),
                        child: const Text('Done'),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }
        );
      },
    );
  }

  void _showAllMembersPopup(BuildContext context, GroupModel group) {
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
                            final rawName = isMe ? (StorageService.getString('user_name') ?? member.replaceAll('(You)', '').trim()) : member;
                            final displayName = isMe ? '$rawName (You)' : rawName;
                            
                            return Container(
                              key: ValueKey(member),
                              margin: const EdgeInsets.only(bottom: 8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFFAFAFA),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: ListTile(
                                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                                leading: isMe 
                                    ? UserAvatar(
                                        radius: 20,
                                        name: rawName,
                                        base64Image: StorageService.getString('user_pfp_base64'),
                                        themeColorHex: StorageService.getString('user_pfp_color'),
                                      )
                                    : CircleAvatar(
                                        backgroundColor: memberColor.withValues(alpha: 0.15),
                                        child: Text(
                                          rawName.isNotEmpty ? rawName[0].toUpperCase() : '?',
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
                                      const SizedBox(width: 8),
                                      IconButton(
                                        icon: const Icon(Icons.more_vert, color: Colors.grey),
                                        onPressed: () {
                                          // We can use the groupsProvider from Consumer!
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
                        
                        final activityProvider = Provider.of<ActivityProvider>(context, listen: false);
                        activityProvider.logActivity(group.id, 'You removed $memberName from the group');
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
                            
                            if (oldLevel != newLevel) {
                              final activityProvider = Provider.of<ActivityProvider>(context, listen: false);
                              final actionText = isUpgrade ? 'upgraded' : 'downgraded';
                              activityProvider.logActivity(group.id, 'You $actionText $memberName to $selectedRole');
                            }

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

  @override
  Widget build(BuildContext context) {
    return Consumer<GroupsProvider>(
      builder: (context, groupsProvider, child) {
        final GroupModel? group = groupsProvider.groups.cast<GroupModel?>().firstWhere(
              (g) => g?.id == widget.groupId,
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

        final groupColor = group.avatarColor;

        return Scaffold(
          backgroundColor: null,
          appBar: AppBar(
            backgroundColor: null,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: null),
              onPressed: () => context.pop(),
            ),
            title: const Text(
              'Group settings',
              style: TextStyle(color: null, fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
          body: Column(
            children: [
              // Header Banner
              Container(
                color: const Color(0xFF2C2C2E), // Dark grey
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Row(
                  children: [
                    Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        color: groupColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Center(
                        child: _buildTypeIcon(group.type),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        group.name,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: () {
                        SystemNavigator.routeInformationUpdated(uri: Uri.parse('/groups/${group.id}/edit'));
                        Navigator.push(context, MaterialPageRoute(
                          builder: (context) => CreateGroupScreen(
                            existingGroup: group,
                            onClose: () => Navigator.pop(context),
                          ),
                          settings: RouteSettings(name: '/groups/${group.id}/edit'),
                        )).then((_) {
                          SystemNavigator.routeInformationUpdated(uri: Uri.parse('/groups/${group.id}/settings'));
                        });
                      },
                      borderRadius: BorderRadius.circular(24),
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.edit_outlined, color: Colors.white, size: 20),
                      ),
                    ),
                  ],
                ),
              ),
              
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    const Text(
                      'GROUP MEMBERS',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Transform.translate(
                      offset: const Offset(-12, 0),
                      child: InkWell(
                        onTap: () => _showManageMembersDialog(context, group, groupsProvider),
                        borderRadius: BorderRadius.circular(8),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                          child: Row(
                            children: [
                              const Icon(Icons.person_add_outlined, color: null),
                              const SizedBox(width: 16),
                            Text(
                                'Add more members',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Colors.grey.shade800,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // List of members
                    ...group.sortedMembers.take(5).toList().asMap().entries.map((entry) {
                      final index = entry.key;
                      final member = entry.value;
                      final isCurrentUser = member.endsWith('(You)');
                      final rawName = isCurrentUser ? (StorageService.getString('user_name') ?? member.replaceAll('(You)', '').trim()) : member;
                      final displayName = isCurrentUser ? '$rawName (You)' : rawName;
                      final role = member == group.members[0] ? 'Admin' : (group.roles[member] ?? 'Viewer');
                      final memberColor = ColorUtils.getColorForString(rawName);

                      return Container(
                        key: ValueKey(member),
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFAFAFA),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                          leading: isCurrentUser 
                              ? UserAvatar(
                                  radius: 20,
                                  name: rawName,
                                  base64Image: StorageService.getString('user_pfp_base64'),
                                  themeColorHex: StorageService.getString('user_pfp_color'),
                                )
                              : CircleAvatar(
                                  backgroundColor: memberColor.withValues(alpha: 0.15),
                                  child: Text(
                                    rawName.isNotEmpty ? rawName[0].toUpperCase() : '?',
                                    style: TextStyle(color: memberColor, fontWeight: FontWeight.bold),
                                  ),
                                ),
                          title: Text(displayName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                          subtitle: Text(role, style: TextStyle(color: Colors.grey.shade500, fontSize: 13)),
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
                              if (member != group.members[0]) ...[
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: const Icon(Icons.more_vert, color: Colors.grey),
                                  onPressed: () => _showInviteMemberDialog(context, group, groupsProvider, member),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }),
                    if (group.members.length > 5)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        width: double.infinity,
                        child: Material(
                          color: const Color(0xFFFAFAFA),
                          borderRadius: BorderRadius.circular(12),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => _showAllMembersPopup(context, group),
                            child: const Padding(
                              padding: EdgeInsets.symmetric(vertical: 12),
                              child: Icon(Icons.keyboard_arrow_down, color: Colors.grey),
                            ),
                          ),
                        ),
                      ),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: () => _confirmDeleteGroup(context, group, groupsProvider),
                        icon: const Icon(Icons.delete_outline, size: 20),
                        label: const Text('Delete group', style: TextStyle(fontSize: 16)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFEF4444),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _confirmDeleteGroup(BuildContext context, GroupModel group, GroupsProvider groupsProvider) {
    showDialog(
      context: context,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Delete Group?',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Colors.black,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 12),
              Text(
                'Are you sure you want to delete "${group.name}"? This will delete all expenses and records associated with this group.',
                style: const TextStyle(
                  fontSize: 15,
                  color: Color(0xFF6B7280),
                  height: 1.5,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(
                          color: Colors.black,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        final activityProvider = Provider.of<ActivityProvider>(context, listen: false);
                        activityProvider.logActivity(
                          group.id,
                          'You deleted the group "${group.name}"',
                          type: 'group_deleted',
                          groupName: group.name,
                          actorName: 'You',
                        );
                        Navigator.pop(dialogContext);
                        Navigator.of(context).popUntil((route) => route.isFirst);
                        context.go('/groups');
                        groupsProvider.deleteGroup(group.id);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Group "${group.name}" deleted'),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: Colors.black87,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEF4444),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Delete',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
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
  }
}
