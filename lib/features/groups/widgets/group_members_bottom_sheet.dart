import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/utils/color_utils.dart';
import 'package:splitsbug_app/core/widgets/user_avatar.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/groups/widgets/split_breakdown_bottom_sheet.dart';

class GroupMembersBottomSheet extends StatefulWidget {
  final GroupModel group;
  final void Function(BuildContext context, GroupModel group, GroupsProvider groupsProvider, String member) onInviteMember;

  const GroupMembersBottomSheet({
    super.key,
    required this.group,
    required this.onInviteMember,
  });

  @override
  State<GroupMembersBottomSheet> createState() => _GroupMembersBottomSheetState();
}

class _GroupMembersBottomSheetState extends State<GroupMembersBottomSheet> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _animation;
  double _currentExtent = 0.75;
  String _searchQuery = '';
  bool _isPopping = false;

  void _safePop() {
    if (!_isPopping && mounted && Navigator.of(context).canPop()) {
      _isPopping = true;
      Navigator.of(context).pop();
    }
  }

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _animateTo(double targetExtent, {VoidCallback? onComplete}) {
    final start = _currentExtent;
    _animation = Tween<double>(begin: start, end: targetExtent).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeOutCubic),
    )..addListener(() {
        if (mounted) {
          setState(() {
            _currentExtent = _animation.value;
          });
        }
      });
    _animController.forward(from: 0).then((_) {
      if (mounted) onComplete?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final cardBg = isDark ? theme.colorScheme.surfaceContainerHighest : Colors.white;
    final cardBorder = isDark 
        ? Colors.white.withValues(alpha: 0.12) 
        : Colors.black.withValues(alpha: 0.08);
    final cardShadow = [
      BoxShadow(
        color: isDark ? Colors.black.withValues(alpha: 0.35) : Colors.black.withValues(alpha: 0.05),
        blurRadius: 6,
        offset: const Offset(0, 2),
      ),
    ];

    return Consumer<GroupsProvider>(
      builder: (context, groupsProvider, child) {
        final currentGroup = groupsProvider.groups.firstWhere(
          (g) => g.id == widget.group.id, 
          orElse: () => widget.group,
        );
        final displayedMembers = currentGroup.sortedMembers.where((member) {
          final isMe = member.endsWith('(You)');
          final displayName = isMe 
              ? '${StorageService.getString('user_name') ?? member.replaceAll('(You)', '').trim()} (You)' 
              : member;
          return displayName.toLowerCase().contains(_searchQuery.toLowerCase());
        }).toList();

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _safePop,
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: _currentExtent,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _safePop,
                  child: Container(
                    decoration: BoxDecoration(
                      color: theme.scaffoldBackgroundColor,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      children: [
                        // 1. Members list scrolling behind the search bar and header
                        Positioned.fill(
                          child: displayedMembers.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: const EdgeInsets.only(top: 80),
                                    child: Text(
                                      'No members found',
                                      style: TextStyle(
                                        color: theme.textTheme.bodySmall?.color ?? Colors.grey.shade500,
                                        fontSize: 14,
                                      ),
                                    ),
                                  ),
                                )
                              : ListView.builder(
                                  physics: const AlwaysScrollableScrollPhysics(parent: BouncingScrollPhysics()),
                                  padding: const EdgeInsets.only(left: 24, right: 24, top: 132, bottom: 24),
                                  itemCount: displayedMembers.length,
                                  itemBuilder: (context, index) {
                                    final member = displayedMembers[index];
                                    final memberColor = ColorUtils.getColorForString(member);
                                    final isMe = member.endsWith('(You)');
                                    final displayName = isMe 
                                        ? '${StorageService.getString('user_name') ?? member.replaceAll('(You)', '').trim()} (You)' 
                                        : member;
                                    
                                    final myName = StorageService.getString('user_name');
                                    final currentUserName = currentGroup.members.firstWhere(
                                      (m) => (myName != null && m.contains(myName) && m.contains('(You)')) || m.endsWith('(You)'),
                                      orElse: () => currentGroup.members.isNotEmpty ? currentGroup.members.first : 'Me',
                                    );

                                    return GestureDetector(
                                      behavior: HitTestBehavior.opaque,
                                      onTap: () {
                                        SplitBreakdownBottomSheet.show(
                                          context,
                                          group: currentGroup,
                                          personA: currentUserName,
                                          personB: isMe ? null : member,
                                          currentUserName: currentUserName,
                                        );
                                      },
                                      child: Container(
                                        key: ValueKey(member),
                                        margin: const EdgeInsets.only(bottom: 10),
                                        decoration: BoxDecoration(
                                          color: cardBg,
                                          borderRadius: BorderRadius.circular(14),
                                          border: Border.all(color: cardBorder, width: 1),
                                          boxShadow: cardShadow,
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
                                          title: Text(
                                            displayName, 
                                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                          ),
                                          subtitle: Text(
                                            member == currentGroup.members[0] ? 'Admin' : (currentGroup.roles[member] ?? 'No role'),
                                            style: TextStyle(color: Colors.grey.shade500, fontSize: 13),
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
                                                    widget.onInviteMember(context, currentGroup, groupsProvider, member);
                                                  },
                                                ),
                                              ],
                                            ],
                                          ),
                                        ),
                                      ),
                                    );
                                  },
                                ),
                        ),
                        // 2. Fixed Header - firmly pinned to the card!
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: Container(
                            decoration: BoxDecoration(
                              color: theme.scaffoldBackgroundColor,
                              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                // Draggable Pill & Title - NO internal scroll, 100% stuck to the card!
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onVerticalDragUpdate: (details) {
                                    final screenHeight = MediaQuery.of(context).size.height;
                                    final delta = -details.primaryDelta! / screenHeight;
                                    setState(() {
                                      _currentExtent = (_currentExtent + delta).clamp(0.15, 0.94);
                                    });
                                  },
                                  onVerticalDragEnd: (details) {
                                    final velocity = details.primaryVelocity ?? 0;
                                    if (velocity > 300 || _currentExtent < 0.55) {
                                      _animateTo(0.0, onComplete: _safePop);
                                    } else if (velocity < -300 || _currentExtent > 0.82) {
                                      _animateTo(0.94);
                                    } else {
                                      _animateTo(0.75);
                                    }
                                  },
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      MouseRegion(
                                        cursor: SystemMouseCursors.click,
                                        child: Container(
                                          width: double.infinity,
                                          padding: const EdgeInsets.only(top: 12, bottom: 8),
                                          child: Center(
                                            child: Container(
                                              width: 40,
                                              height: 4,
                                              decoration: BoxDecoration(
                                                color: Colors.grey.shade400,
                                                borderRadius: BorderRadius.circular(2),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      const Text(
                                        'Group Members',
                                        style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 16),
                                  child: TextField(
                                    onChanged: (value) {
                                      setState(() {
                                        _searchQuery = value;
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
                                const SizedBox(height: 12),
                              ],
                            ),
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
    );
  }
}
