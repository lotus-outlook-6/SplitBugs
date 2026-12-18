import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/utils/color_utils.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/widgets/photo_options_bottom_sheet.dart';
import 'package:splitsbug_app/core/widgets/user_avatar.dart';
import 'package:splitsbug_app/core/widgets/hollow_airplane_icon.dart';
import 'package:splitsbug_app/features/groups/screens/create_group_screen.dart';
import 'package:splitsbug_app/features/groups/widgets/group_members_bottom_sheet.dart';
import 'package:splitsbug_app/features/groups/widgets/invite_member_dialog.dart';

class GroupSettingsScreen extends StatefulWidget {
  final String groupId;

  const GroupSettingsScreen({super.key, required this.groupId});

  @override
  State<GroupSettingsScreen> createState() => _GroupSettingsScreenState();
}

class _GroupSettingsScreenState extends State<GroupSettingsScreen> {

  Future<void> _pickGroupPhoto(
    BuildContext context,
    GroupModel group,
    GroupsProvider groupsProvider,
    ImageSource source,
  ) async {
    final base64String = await PhotoOptionsBottomSheet.pickAndCropBase64Image(
      context,
      source: source,
      cropTitle: 'Crop Group Photo',
    );
    if (base64String != null) {
      await groupsProvider.updateGroup(group.copyWith(avatarBase64: base64String));
    }
  }

  Future<void> _cycleGroupColor(GroupModel group, GroupsProvider groupsProvider) async {
    const palette = [
      Color(0xFF3B82F6),
      Color(0xFF8B5CF6),
      Color(0xFFEC4899),
      Color(0xFFEF4444),
      Color(0xFFF59E0B),
      Color(0xFF10B981),
      Color(0xFF06B6D4),
      Color(0xFF6366F1),
      Color(0xFFEA580C),
      Color(0xFF0D9488),
    ];
    final current = group.avatarColor.toARGB32();
    final candidates = palette.where((c) => c.toARGB32() != current).toList();
    final nextColor = candidates[Random().nextInt(candidates.length)];
    await groupsProvider.updateGroup(
      group.copyWith(
        avatarColorValue: nextColor.toARGB32(),
        clearAvatar: true,
      ),
    );
  }

  Future<void> _confirmRemoveGroupPhoto(
    GroupModel group,
    GroupsProvider groupsProvider,
  ) async {
    final theme = Theme.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: theme.cardColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: theme.dividerColor),
        ),
        title: Text(
          'Remove group icon?',
          style: TextStyle(
            color: theme.colorScheme.onSurface,
            fontWeight: FontWeight.w600,
          ),
        ),
        content: Text(
          'This will reset the group icon back to its default style.',
          style: TextStyle(
            color: theme.textTheme.bodySmall?.color ?? Colors.grey.shade500,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(
              'Cancel',
              style: TextStyle(color: theme.colorScheme.onSurface),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text(
              'Remove',
              style: TextStyle(
                color: Color(0xFFEF4444),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await groupsProvider.updateGroup(group.copyWith(clearAvatar: true));
    }
  }

  void _showGroupPhotoSheet(
    GroupModel group,
    GroupsProvider groupsProvider,
  ) {
    final hasCustomPhoto = group.avatarBase64 != null && group.avatarBase64!.isNotEmpty;

    PhotoOptionsBottomSheet.show(
      context,
      title: 'Group picture',
      canRemove: hasCustomPhoto,
      onCamera: () => _pickGroupPhoto(context, group, groupsProvider, ImageSource.camera),
      onGallery: () => _pickGroupPhoto(context, group, groupsProvider, ImageSource.gallery),
      onChangeColor: () => _cycleGroupColor(group, groupsProvider),
      onRemove: () => _confirmRemoveGroupPhoto(group, groupsProvider),
    );
  }

  Widget _buildGroupBannerAvatar(GroupModel group, Color groupColor, GroupsProvider groupsProvider) {
    Widget avatarBox;
    Uint8List? photoBytes;
    if (group.avatarBase64 != null && group.avatarBase64!.isNotEmpty) {
      try {
        photoBytes = base64Decode(group.avatarBase64!);
      } catch (_) {}
    }

    if (photoBytes != null) {
      avatarBox = ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(
          photoBytes,
          width: 56,
          height: 56,
          fit: BoxFit.cover,
        ),
      );
    } else {
      avatarBox = Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          color: groupColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: _buildTypeIcon(group.type),
        ),
      );
    }

    if (group.type == 'Developer') {
      return avatarBox;
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          FeedbackService.lightImpact();
          _showGroupPhotoSheet(group, groupsProvider);
        },
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            avatarBox,
            Positioned(
              bottom: -5,
              right: -5,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.grey.shade300, width: 1),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.18),
                      blurRadius: 4,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.camera_alt_outlined,
                  size: 13,
                  color: Color(0xFF1F2937),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeIcon(String type) {
    IconData iconData;
    switch (type) {
      case 'Home':
        iconData = Icons.home_outlined;
        break;
      case 'Couple':
        iconData = Icons.favorite_border;
        break;
      case 'Developer':
        iconData = Icons.code_rounded;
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
                                    style: TextStyle(
                                      color: isAdmin ? Colors.white : Theme.of(context).colorScheme.onSurface, 
                                      fontSize: 13,
                                    ),
                                  ),
                                  backgroundColor: isAdmin ? AppTheme.brandColor : Theme.of(context).cardColor,
                                  side: isAdmin ? BorderSide.none : BorderSide(color: Theme.of(context).dividerColor),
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
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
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
                        hintStyle: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey.shade400),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Theme.of(context).dividerColor),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                          borderSide: BorderSide(color: Theme.of(context).dividerColor),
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
                              updatedRoles[m] = 'No role';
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
      backgroundColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (bottomSheetContext) {
        return GroupMembersBottomSheet(
          group: group,
          onInviteMember: (ctx, g, gp, m) => _showInviteMemberDialog(ctx, g, gp, m),
        );
      },
    );
  }

  void _showInviteMemberDialog(BuildContext parentContext, GroupModel group, GroupsProvider groupsProvider, String memberName) {
    InviteMemberDialog.show(parentContext, group, groupsProvider, memberName, logActivity: true);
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
              onPressed: () {
                FeedbackService.lightImpact();
                context.pop();
              },
            ),
            title: const Text(
              'Group settings',
              style: TextStyle(color: null, fontWeight: FontWeight.bold, fontSize: 18),
            ),
          ),
          body: Column(
            children: [
              // Header Banner
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                color: Color.alphaBlend(
                  groupColor.withValues(alpha: 0.18),
                  const Color(0xFF2C2C2E),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Row(
                  children: [
                    _buildGroupBannerAvatar(group, groupColor, groupsProvider),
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
                    if (group.type != 'Developer')
                      InkWell(
                        onTap: () {
                          FeedbackService.lightImpact();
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
                  padding: EdgeInsets.fromLTRB(
                    24,
                    24,
                    24,
                    24 + MediaQuery.paddingOf(context).bottom + 16,
                  ),
                  children: [
                    if (group.type == 'Developer') ...[
                      Container(
                        margin: const EdgeInsets.only(bottom: 16),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppTheme.brandColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: AppTheme.brandColor.withValues(alpha: 0.3),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.code_rounded, color: AppTheme.brandColor, size: 20),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text(
                                    'Developer Generated Group',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: AppTheme.brandColor,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    'This is a developer generated group. Name, type, members, and deadline date are locked.',
                                    style: TextStyle(
                                      fontSize: 12.5,
                                      color: Theme.of(context).textTheme.bodySmall?.color,
                                      height: 1.4,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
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
                    if (group.type != 'Developer')
                      InkWell(
                        onTap: () {
                          FeedbackService.lightImpact();
                          _showManageMembersDialog(context, group, groupsProvider);
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                          child: Row(
                            children: [
                              Icon(Icons.person_add_outlined, color: Theme.of(context).colorScheme.onSurface),
                              const SizedBox(width: 16),
                              Text(
                                'Add more members',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: Theme.of(context).colorScheme.onSurface,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (group.type != 'Developer') const SizedBox(height: 16),
                    
                    // List of members
                    ...group.sortedMembers.take(5).toList().asMap().entries.map((entry) {
                      final index = entry.key;
                      final member = entry.value;
                      final isCurrentUser = member.endsWith('(You)');
                      final rawName = isCurrentUser ? (StorageService.getString('user_name') ?? member.replaceAll('(You)', '').trim()) : member;
                      final displayName = isCurrentUser ? '$rawName (You)' : rawName;
                      final role = member == group.members[0] ? 'Admin' : (group.roles[member] ?? 'No role');
                      final memberColor = ColorUtils.getColorForString(rawName);
                      final theme = Theme.of(context);

                      return Container(
                        key: ValueKey(member),
                        margin: const EdgeInsets.only(bottom: 8),
                        decoration: BoxDecoration(
                          color: theme.cardColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: theme.dividerColor),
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
                          title: Text(
                            displayName, 
                            style: TextStyle(
                              fontWeight: FontWeight.bold, 
                              fontSize: 15,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          subtitle: Text(
                            role, 
                            style: TextStyle(
                              color: theme.textTheme.bodySmall?.color ?? Colors.grey.shade500, 
                              fontSize: 13,
                            ),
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
                                    style: TextStyle(
                                      fontSize: 10, 
                                      color: theme.textTheme.bodySmall?.color ?? Colors.grey.shade500, 
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '₹0.00',
                                    style: TextStyle(
                                      fontSize: 15, 
                                      fontWeight: FontWeight.bold,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                              if (member != group.members[0] && group.type != 'Developer') ...[
                                const SizedBox(width: 8),
                                IconButton(
                                  icon: Icon(Icons.more_vert, color: theme.colorScheme.onSurface.withValues(alpha: 0.6)),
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
                          color: Theme.of(context).cardColor,
                          borderRadius: BorderRadius.circular(12),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () => _showAllMembersPopup(context, group),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              child: Icon(Icons.keyboard_arrow_down, color: Theme.of(context).colorScheme.onSurface),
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
      builder: (dialogContext) {
        final theme = Theme.of(dialogContext);
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: theme.dividerColor),
          ),
          backgroundColor: theme.dialogTheme.backgroundColor ?? theme.cardColor,
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Delete Group?',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'Are you sure you want to delete "${group.name}"? This will delete all expenses and records associated with this group.',
                  style: TextStyle(
                    fontSize: 15,
                    color: theme.textTheme.bodySmall?.color ?? const Color(0xFF6B7280),
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          FeedbackService.lightImpact();
                          Navigator.pop(dialogContext);
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          side: BorderSide(color: theme.dividerColor),
                        ),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            color: theme.colorScheme.onSurface,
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
                        FeedbackService.mediumImpact();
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
      );
    },
  );
}
}
