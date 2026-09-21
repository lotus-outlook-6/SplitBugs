import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';

class GroupSettingsScreen extends StatelessWidget {
  final String groupId;

  const GroupSettingsScreen({super.key, required this.groupId});

  void _showMemberOptions(BuildContext context, String memberName) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 16),
              Text(
                'Manage $memberName',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.email),
                title: const Text('Add email address'),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.security),
                title: const Text('Change role'),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.remove_circle, color: Colors.red),
                title: const Text('Remove from group', style: TextStyle(color: Colors.red)),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.send),
                title: const Text('Send invite link'),
                onTap: () => Navigator.pop(context),
              ),
              const SizedBox(height: 16),
            ],
          ),
        );
      },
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
          return const Scaffold(body: Center(child: Text('Group not found')));
        }

        return Scaffold(
          appBar: AppBar(
            title: const Text('Group Settings'),
            backgroundColor: AppTheme.brandColor,
            foregroundColor: Colors.white,
            elevation: 0,
          ),
          body: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              const Text(
                'Members',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 16),
              ...group.members.map((member) {
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: CircleAvatar(
                    backgroundColor: AppTheme.brandColor.withValues(alpha: 0.1),
                    child: Text(
                      member.isNotEmpty ? member[0].toUpperCase() : '?',
                      style: const TextStyle(color: AppTheme.brandColor, fontWeight: FontWeight.bold),
                    ),
                  ),
                  title: Text(member, style: const TextStyle(fontWeight: FontWeight.w500)),
                  trailing: IconButton(
                    icon: const Icon(Icons.more_vert),
                    onPressed: () => _showMemberOptions(context, member),
                  ),
                );
              }),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: Color(0xFFE0E7FF),
                  child: Icon(Icons.person_add, color: AppTheme.brandColor),
                ),
                title: const Text(
                  'Add more members',
                  style: TextStyle(color: AppTheme.brandColor, fontWeight: FontWeight.w600),
                ),
                onTap: () {
                  // Logic to add more members
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Add members feature coming soon')),
                  );
                },
              ),
              const Divider(height: 48),
              const Text(
                'Advanced Settings',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.delete_outline, color: Colors.red),
                title: const Text('Delete Group', style: TextStyle(color: Colors.red)),
                onTap: () {
                  // Confirm and delete group
                  groupsProvider.deleteGroup(group.id);
                  context.go('/groups');
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
