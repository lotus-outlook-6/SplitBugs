import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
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

  static const double normalExtent = 0.75;
  static const double peekExtent = 0.93;
  static const double fullExtent = 1.0;

  /// Applies rubbery detent resistance around [anchor] so small drags resist
  /// stretching out of a resting position until crossing a breakaway threshold.
  static double computeRubberExtent(double anchor, double raw) {
    final d = raw - anchor;

    if ((anchor - normalExtent).abs() < 0.01) {
      if (d >= 0) {
        if (d <= 0.11) {
          return (normalExtent + d * 0.35).clamp(0.0, 1.0);
        }
        if (d <= 0.25) {
          return (normalExtent + 0.11 * 0.35 + (d - 0.11) * 1.0).clamp(0.0, 1.0);
        }
        return (peekExtent + (d - 0.25) * 0.36).clamp(0.0, 1.0);
      } else {
        if (d >= -0.06) {
          return (normalExtent + d * 0.50).clamp(0.10, 1.0);
        }
        return (normalExtent - 0.06 * 0.50 + (d + 0.06) * 1.05).clamp(0.10, 1.0);
      }
    }

    if ((anchor - peekExtent).abs() < 0.01) {
      if (d >= 0) {
        return (peekExtent + d * 0.36).clamp(0.0, 1.0);
      }
      if (d >= -0.05) {
        return (peekExtent + d * 0.55).clamp(0.10, 1.0);
      }
      return (peekExtent - 0.05 * 0.55 + (d + 0.05) * 1.0).clamp(0.10, 1.0);
    }

    // Anchored at full screen (1.0).
    if (d >= 0) return 1.0;
    if (d >= -0.06) {
      return (fullExtent + d * 0.45).clamp(0.10, 1.0);
    }
    return (fullExtent - 0.06 * 0.45 + (d + 0.06) * 1.05).clamp(0.10, 1.0);
  }

  /// Resolves the resting target detent (or `0.0` to dismiss) from [anchor],
  /// current displayed [extent], and drag release [velocity].
  static double resolveSnapTarget({
    required double anchor,
    required double extent,
    required double velocity,
  }) {
    if ((anchor - normalExtent).abs() < 0.01) {
      if (velocity > 450 || extent < 0.58) return 0.0;
      if (velocity < -1400 && extent > 0.90) return fullExtent;
      if (velocity < -900 || extent >= 0.80) return peekExtent;
      return normalExtent;
    }

    if ((anchor - peekExtent).abs() < 0.01) {
      if ((velocity > 700 && extent < 0.72) || extent < 0.52) return 0.0;
      if (velocity > 350 || extent < 0.85) return normalExtent;
      if (velocity < -950 || extent >= 0.962) return fullExtent;
      return peekExtent;
    }

    // Anchored at full screen (1.0).
    if ((velocity > 1200 && extent < 0.85) || extent < 0.52) return 0.0;
    if (extent < 0.79) return normalExtent;
    if (velocity > 420 || extent < 0.975) return peekExtent;
    return fullExtent;
  }

  @override
  State<GroupMembersBottomSheet> createState() => _GroupMembersBottomSheetState();
}

class _GroupMembersBottomSheetState extends State<GroupMembersBottomSheet> with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _animation;
  double _currentExtent = GroupMembersBottomSheet.normalExtent;
  double _settledExtent = GroupMembersBottomSheet.normalExtent;
  double _dragAnchorExtent = GroupMembersBottomSheet.normalExtent;
  double _rawExtent = GroupMembersBottomSheet.normalExtent;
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
      duration: const Duration(milliseconds: 340),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _animateTo(double targetExtent, {VoidCallback? onComplete}) {
    final start = _currentExtent;
    if (targetExtent > 0) {
      _settledExtent = targetExtent;
    }
    final Curve curve = targetExtent == 0.0
        ? Curves.easeInCubic
        : (targetExtent >= GroupMembersBottomSheet.fullExtent ? Curves.easeOutCubic : Curves.easeOutBack);
    _animation = Tween<double>(begin: start, end: targetExtent).animate(
      CurvedAnimation(parent: _animController, curve: curve),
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

        final fullScreenProgress = ((_currentExtent - GroupMembersBottomSheet.peekExtent) /
                (GroupMembersBottomSheet.fullExtent - GroupMembersBottomSheet.peekExtent))
            .clamp(0.0, 1.0);
        final topCornerRadius = 24.0 * (1.0 - fullScreenProgress);
        final statusBarHeight = MediaQuery.of(context).viewPadding.top;
        final effectiveTopInset = statusBarHeight > 0 ? statusBarHeight + 8.0 : 32.0;
        final topSafePadding = effectiveTopInset * fullScreenProgress;
        final clampedHeightFactor = _currentExtent.clamp(0.0, 1.0);
        final screenHeight = MediaQuery.sizeOf(context).height;
        final sheetTopY = screenHeight * (1.0 - clampedHeightFactor);
        final coversStatusBar =
            sheetTopY <= (statusBarHeight > 0 ? statusBarHeight : 24.0);
        final topOverlaySurface = coversStatusBar
            ? theme.scaffoldBackgroundColor
            : Color.alphaBlend(Colors.black54, theme.scaffoldBackgroundColor);

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: AppTheme.overlayStyleForSurface(
            topOverlaySurface,
            bottomSurfaceColor: theme.scaffoldBackgroundColor,
          ),
          child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: _safePop,
          child: Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(context).viewInsets.bottom,
            ),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: FractionallySizedBox(
                heightFactor: clampedHeightFactor,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {},
                  child: Container(
                    decoration: BoxDecoration(
                      color: theme.scaffoldBackgroundColor,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(topCornerRadius)),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Stack(
                      children: [
                        // 1. Members list scrolling behind the search bar and header
                        Positioned.fill(
                          child: displayedMembers.isEmpty
                              ? Center(
                                  child: Padding(
                                    padding: EdgeInsets.only(top: 80 + topSafePadding),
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
                                  padding: EdgeInsets.only(
                                    left: 24,
                                    right: 24,
                                    top: 132 + topSafePadding,
                                    bottom: 24,
                                  ),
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
                                        FeedbackService.lightImpact();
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
                                                    FeedbackService.lightImpact();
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
                              borderRadius: BorderRadius.vertical(top: Radius.circular(topCornerRadius)),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                SizedBox(height: topSafePadding),
                                // Draggable Pill & Title - NO internal scroll, 100% stuck to the card!
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onVerticalDragStart: (_) {
                                    _animController.stop();
                                    _dragAnchorExtent = _settledExtent;
                                    _rawExtent = _currentExtent;
                                  },
                                  onVerticalDragUpdate: (details) {
                                    final screenHeight = MediaQuery.of(context).size.height;
                                    if (screenHeight <= 0) return;
                                    final delta = -(details.primaryDelta ?? 0.0) / screenHeight;
                                    setState(() {
                                      _rawExtent = (_rawExtent + delta).clamp(0.10, 1.30);
                                      _currentExtent = GroupMembersBottomSheet.computeRubberExtent(
                                        _dragAnchorExtent,
                                        _rawExtent,
                                      );
                                    });
                                  },
                                  onVerticalDragEnd: (details) {
                                    final velocity = details.primaryVelocity ?? 0;
                                    final target = GroupMembersBottomSheet.resolveSnapTarget(
                                      anchor: _dragAnchorExtent,
                                      extent: _currentExtent,
                                      velocity: velocity,
                                    );
                                    if (target == 0.0) {
                                      _animateTo(0.0, onComplete: _safePop);
                                    } else {
                                      _animateTo(target);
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
        ),
        );
      },
    );
  }
}
