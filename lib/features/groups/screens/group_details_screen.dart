import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/screens/group_settings_screen.dart';
import 'package:splitsbug_app/features/groups/widgets/add_expense_dialog.dart';
import 'package:splitsbug_app/core/widgets/hollow_airplane_icon.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/utils/ui_scale.dart';
import 'package:splitsbug_app/features/groups/widgets/activity_card.dart';
import 'package:splitsbug_app/features/groups/widgets/balances_card.dart';
import 'package:splitsbug_app/features/groups/widgets/comments_card.dart';
import 'package:splitsbug_app/features/groups/widgets/settle_up_dialog.dart';
import 'package:splitsbug_app/features/groups/widgets/group_members_bottom_sheet.dart';
import 'package:splitsbug_app/features/groups/widgets/invite_member_dialog.dart';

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

  static void showAnimatedDialog(BuildContext context, Widget dialog, {required String label}) {
    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: label,
      barrierColor: Colors.black54,
      transitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (context, animation, secondaryAnimation) => dialog,
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
          reverseCurve: Curves.easeInCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.0, 0.06),
              end: Offset.zero,
            ).animate(curved),
            child: ScaleTransition(
              scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
              child: child,
            ),
          ),
        );
      },
    );
  }

  void _showMembersList(BuildContext context, GroupModel group) {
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
    InviteMemberDialog.show(parentContext, group, groupsProvider, memberName, logActivity: false);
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
      case 'Developer':
        iconData = Icons.code_rounded;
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
                  FeedbackService.lightImpact();
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Contact group admin to make changes')));
                } : () {
                FeedbackService.lightImpact();
                final allDebts = BalancesCard.calculatePairwiseDebts(group, currentUserName);
                
                if (allDebts.isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('There are no balances to settle.')),
                  );
                  return;
                }

                GroupDetailsScreen.showAnimatedDialog(
                  context,
                  SettleUpDialog(group: group, allDebts: allDebts),
                  label: 'SettleUp',
                );
              },
              borderRadius: BorderRadius.circular(24),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: UiScale.isCompactWidth(context) ? 16 : 24,
                  vertical: 12,
                ),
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
                  FeedbackService.lightImpact();
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Contact group admin to make changes')));
                } : () {
                FeedbackService.lightImpact();
                GroupDetailsScreen.showAnimatedDialog(
                  context,
                  AddExpenseDialog(group: group),
                  label: 'AddExpense',
                );
              },
              borderRadius: BorderRadius.circular(24),
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: UiScale.isCompactWidth(context) ? 16 : 24,
                  vertical: 12,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.add_box_outlined,
                      color: Theme.of(context).brightness == Brightness.dark ? Colors.black : Colors.white,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Add Expense',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Theme.of(context).brightness == Brightness.dark ? Colors.black : Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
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

        final theme = Theme.of(context);
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: AppTheme.overlayStyleForSurface(
            groupColor,
            bottomSurfaceColor: theme.scaffoldBackgroundColor,
          ),
          child: Scaffold(
            backgroundColor: theme.scaffoldBackgroundColor,
            body: _GroupDetailsScrollBody(
              group: group,
              groupColor: groupColor,
              actionButtons: _buildActionButtons(context, group, applyExpiryRules),
              onMembersTap: () {
                FeedbackService.lightImpact();
                _showMembersList(context, group);
              },
              initialExpenseId: initialExpenseId,
              openSettleUp: openSettleUp,
              openComments: openComments,
            ),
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
            GroupDetailsScreen.showAnimatedDialog(
              context,
              SettleUpDialog(group: widget.group, allDebts: allDebts),
              label: 'SettleUp',
            );
          }
        } else if (widget.openComments) {
          _commentsKey.currentState?.expandComments();
          Future.delayed(const Duration(milliseconds: 320), () {
            if (!mounted) return;
            _commentsKey.currentState?.expandComments();
            if (_scrollController.hasClients) {
              _scrollController.animateTo(
                _scrollController.position.maxScrollExtent,
                duration: const Duration(milliseconds: 420),
                curve: Curves.easeOut,
              );
            }
          });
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
              padding: EdgeInsets.symmetric(
                horizontal: UiScale.hPadding(context, wide: 16, medium: 16, compact: 12),
              ),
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
                      initiallyExpanded: widget.openComments,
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
  OverScrollHeaderStretchConfiguration? get stretchConfiguration =>
      OverScrollHeaderStretchConfiguration();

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
          // Subtle tilted group photo on the left with right-edge feathering
          if (fadeOut > 0.01 &&
              group.avatarBase64 != null &&
              group.avatarBase64!.isNotEmpty)
            Builder(
              builder: (context) {
                Uint8List? bytes;
                try {
                  bytes = base64Decode(group.avatarBase64!);
                } catch (_) {}
                if (bytes == null) return const SizedBox.shrink();

                return Positioned(
                  left: -36,
                  top: -36,
                  bottom: -36,
                  width: 270,
                  child: Opacity(
                    opacity: 0.16 * fadeOut,
                    child: Transform.rotate(
                      angle: -0.14,
                      child: ShaderMask(
                        shaderCallback: (bounds) => const LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [Colors.white, Colors.white, Colors.transparent],
                          stops: [0.0, 0.42, 1.0],
                        ).createShader(bounds),
                        blendMode: BlendMode.dstIn,
                        child: Image.memory(
                          bytes,
                          fit: BoxFit.cover,
                          gaplessPlayback: true,
                          errorBuilder: (_, _, _) => const SizedBox.shrink(),
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),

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

          // Pinned Top Bar (circular back button, collapsed group title & circular settings gear button)
          Positioned(
            top: topPadding + 10,
            left: 16,
            right: 16,
            height: 40,
            child: Builder(
              builder: (context) {
                final double titleOpacity = ((progress - 0.55) / 0.4).clamp(0.0, 1.0);
                return Row(
                  children: [
                    InkWell(
                      onTap: () {
                        FeedbackService.lightImpact();
                        Navigator.of(context).pop();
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
                          child: Icon(Icons.arrow_back, color: Colors.white, size: 22),
                        ),
                      ),
                    ),
                    Expanded(
                      child: titleOpacity > 0.01
                          ? Padding(
                              padding: const EdgeInsets.only(left: 14, right: 12),
                              child: Opacity(
                                opacity: titleOpacity,
                                child: Transform.translate(
                                  offset: Offset(0, 6 * (1.0 - titleOpacity)),
                                  child: Text(
                                    group.name,
                                    textAlign: TextAlign.left,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: -0.3,
                                    ),
                                  ),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    InkWell(
                      onTap: () {
                        FeedbackService.lightImpact();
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
                );
              },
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
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _MembersCountPill(
                          count: group.members.length,
                          onTap: onMembersTap,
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

                              return Container(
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

class _MembersCountPill extends StatefulWidget {
  final int count;
  final VoidCallback onTap;

  const _MembersCountPill({
    required this.count,
    required this.onTap,
  });

  @override
  State<_MembersCountPill> createState() => _MembersCountPillState();
}

class _MembersCountPillState extends State<_MembersCountPill> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          color: _isHovered
              ? Colors.white.withValues(alpha: 0.20)
              : Colors.black.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: _isHovered
                ? Colors.white.withValues(alpha: 0.55)
                : Colors.white.withValues(alpha: 0.12),
            width: 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onTap,
            mouseCursor: SystemMouseCursors.click,
            borderRadius: BorderRadius.circular(16),
            hoverColor: Colors.transparent,
            highlightColor: Colors.white.withValues(alpha: 0.14),
            splashColor: Colors.white.withValues(alpha: 0.24),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.people_outline, color: Colors.white, size: 16),
                  const SizedBox(width: 6),
                  Text(
                    '${widget.count} ${widget.count == 1 ? 'person' : 'people'}',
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
        ),
      ),
    );
  }
}

