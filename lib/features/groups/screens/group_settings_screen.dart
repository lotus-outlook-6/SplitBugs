import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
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
                    const Text(
                      'Manage members',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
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
                                    style: TextStyle(color: isAdmin ? Colors.white : Colors.black87, fontSize: 13),
                                  ),
                                  backgroundColor: isAdmin ? const Color(0xFF1E1E1E) : Colors.grey.shade200,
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
                                  backgroundColor: const Color(0xFF1E1E1E),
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
                      onSubmitted: (value) {
                        final text = value.trim();
                        if (text.isNotEmpty && !group.members.contains(text) && !newMembers.contains(text)) {
                          setState(() {
                            newMembers.add(text);
                            memberController.clear();
                          });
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
                        hintText: 'Add a person...',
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
                            final updatedMembers = List<String>.from(group.members)..addAll(newMembers);
                            groupsProvider.updateGroup(group.copyWith(members: updatedMembers));
                          }
                          Navigator.pop(context);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF1E1E1E),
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

  void _showInviteMemberDialog(BuildContext context, GroupModel group, GroupsProvider groupsProvider, String memberName) {
    String selectedRole = 'Viewer';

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
                  decoration: InputDecoration(
                    hintText: "Friend's email",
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
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF3F4F6),
                    border: Border.all(color: Colors.grey.shade200),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: selectedRole,
                      isExpanded: true,
                      icon: const Icon(Icons.keyboard_arrow_down, color: Colors.grey),
                      items: [
                        DropdownMenuItem(
                          value: 'Editor',
                          child: Text('Editor (Can add expenses)', style: TextStyle(color: Colors.grey.shade800)),
                        ),
                        DropdownMenuItem(
                          value: 'Admin',
                          child: Text('Admin (Full access)', style: TextStyle(color: Colors.grey.shade800)),
                        ),
                        DropdownMenuItem(
                          value: 'Viewer',
                          child: Text('Viewer (Read-only)', style: TextStyle(color: Colors.grey.shade800)),
                        ),
                      ],
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            selectedRole = val;
                          });
                        }
                      },
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton.icon(
                      onPressed: () {
                        final updatedMembers = List<String>.from(group.members)..remove(memberName);
                        groupsProvider.updateGroup(group.copyWith(members: updatedMembers));
                        Navigator.pop(context);
                      },
                      icon: const Icon(Icons.delete_outline, color: Color(0xFFEF4444), size: 20),
                      label: const Text('Remove', style: TextStyle(color: Color(0xFFEF4444))),
                      style: TextButton.styleFrom(padding: EdgeInsets.zero),
                    ),
                    Row(
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(context),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF6366F1), // Purple-blue button color from mockup
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                            elevation: 0,
                          ),
                          child: const Text('Send Invite'),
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
          return const Scaffold(body: Center(child: Text('Group not found')));
        }

        final groupColor = ColorUtils.getColorForString(group.name);

        return Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.black87),
              onPressed: () => context.pop(),
            ),
            title: const Text(
              'Group settings',
              style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold, fontSize: 18),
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
                        Navigator.push(context, MaterialPageRoute(
                          builder: (context) => CreateGroupScreen(
                            onClose: () => Navigator.pop(context),
                          ),
                        ));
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
                    InkWell(
                      onTap: () => _showManageMembersDialog(context, group, groupsProvider),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Row(
                          children: [
                            const Icon(Icons.person_add_outlined, color: Colors.black87),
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
                    const SizedBox(height: 16),
                    
                    // List of members
                    ...group.members.asMap().entries.map((entry) {
                      final index = entry.key;
                      final member = entry.value;
                      final isCurrentUser = member.endsWith('(You)');
                      final rawName = isCurrentUser ? (StorageService.getString('user_name') ?? member.replaceAll('(You)', '').trim()) : member;
                      final displayName = isCurrentUser ? '$rawName (You)' : rawName;
                      final isAdmin = index == 0;
                      final role = isAdmin ? 'Admin' : 'Member';
                      final memberColor = ColorUtils.getColorForString(rawName);

                      return Container(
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
                              if (!isAdmin) ...[
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: const Icon(Icons.more_vert, color: Colors.grey),
                                  onPressed: () => _showInviteMemberDialog(context, group, groupsProvider, rawName),
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(),
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 32),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          groupsProvider.deleteGroup(group.id);
                          context.go('/groups');
                        },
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
}
