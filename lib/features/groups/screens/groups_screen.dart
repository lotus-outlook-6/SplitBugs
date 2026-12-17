import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/widgets/dashed_border.dart';
import 'package:splitsbug_app/core/widgets/hollow_airplane_icon.dart';
import 'package:splitsbug_app/core/utils/color_utils.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/widgets/user_avatar.dart';
import 'package:splitsbug_app/features/groups/widgets/balances_card.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:animations/animations.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:splitsbug_app/features/groups/screens/group_details_screen.dart';
import 'package:splitsbug_app/features/main/screens/main_screen.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';

class GroupsScreen extends StatefulWidget {
  const GroupsScreen({super.key});

  @override
  State<GroupsScreen> createState() => _GroupsScreenState();
}

class _GroupsScreenState extends State<GroupsScreen> with TickerProviderStateMixin {
  final ScrollController _scrollController = ScrollController();
  late final AnimationController _cardsAnimController;
  late final AnimationController _refreshExitAnimController;

  bool _isRefreshing = false;
  bool _canRefresh = false;
  bool _isPointerDown = false;
  double _pullDistance = 0.0;
  double _pullProgress = 0.0;
  static const double _refreshTriggerDistance = 46.0;
  static const double _maxPullDistance = 80.0;

  @override
  void initState() {
    super.initState();
    _cardsAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    );

    _refreshExitAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 220),
    );

    MainScreen.cardEntranceTrigger.addListener(_onCardEntranceTriggered);

    // If initial splash already finished before GroupsScreen initialized, show cards immediately
    if (MainScreen.hasFinishedInitialSplash) {
      _cardsAnimController.value = 1.0;
    }
  }

  void _onCardEntranceTriggered() {
    if (mounted) {
      _cardsAnimController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    MainScreen.cardEntranceTrigger.removeListener(_onCardEntranceTriggered);
    _cardsAnimController.dispose();
    _refreshExitAnimController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  bool _handleScrollNotification(ScrollNotification notification) {
    if (notification.metrics.axis != Axis.vertical) return false;

    final pixels = notification.metrics.pixels;
    if (pixels < 0) {
      final pullDist = (-pixels).clamp(0.0, _maxPullDistance);
      if (!_isRefreshing) {
        final progress = (pullDist / _refreshTriggerDistance).clamp(0.0, 1.0);
        final crossed = pullDist >= _refreshTriggerDistance;
        if (!_canRefresh && crossed) {
          HapticFeedback.lightImpact();
        }
        setState(() {
          _pullDistance = pullDist;
          _pullProgress = progress;
          _canRefresh = crossed;
        });
      }
    } else {
      if (!_isRefreshing && (_canRefresh || _pullProgress > 0 || _pullDistance > 0)) {
        setState(() {
          _pullDistance = 0.0;
          _pullProgress = 0.0;
          _canRefresh = false;
        });
      }
    }

    if (notification is ScrollEndNotification ||
        (notification is UserScrollNotification && notification.direction == ScrollDirection.idle)) {
      if (!_isPointerDown) {
        _checkAndTriggerRefreshOnRelease();
      }
    }

    return false;
  }

  void _checkAndTriggerRefreshOnRelease() {
    if (_canRefresh && !_isRefreshing) {
      _triggerRefresh();
    } else if (!_isRefreshing) {
      if (_pullProgress > 0 || _pullDistance > 0 || _canRefresh) {
        setState(() {
          _canRefresh = false;
          _pullProgress = 0.0;
          _pullDistance = 0.0;
        });
      }
    }
  }

  Future<void> _triggerRefresh() async {
    if (_isRefreshing) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _isRefreshing = true;
      _canRefresh = false;
      _pullProgress = 1.0;
      _pullDistance = _refreshTriggerDistance;
    });

    // Existing cards disappear immediately upon release during refresh
    _cardsAnimController.value = 0.0;

    if (_scrollController.hasClients && _scrollController.offset < 0) {
      _scrollController.animateTo(
        0.0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutCubic,
      );
    }

    try {
      await Future.wait([
        context.read<GroupsProvider>().refreshAndSortGroups(),
        Future.delayed(const Duration(milliseconds: 650)),
      ]);
    } catch (_) {}

    if (mounted) {
      await _refreshExitAnimController.forward(from: 0.0);
      if (mounted) {
        setState(() {
          _isRefreshing = false;
          _pullProgress = 0.0;
          _pullDistance = 0.0;
        });
        _refreshExitAnimController.reset();
        // Cards re-enter one by one in the new sorted order
        _cardsAnimController.forward(from: 0.0);
      }
    }
  }



  Widget _buildTypeIcon(BuildContext context, String type) {
    final color = Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.5);
    switch (type) {
      case 'Trip':
        return HollowAirplaneIcon(color: color, size: 24, strokeWidth: 1.8);
      case 'Home':
        return Icon(Icons.home_outlined, color: color, size: 24);
      case 'Couple':
        return Icon(Icons.favorite_border, color: color, size: 24);
      default:
        return Icon(Icons.list, color: color, size: 24);
    }
  }

  Widget _buildOverlappingAvatars(BuildContext context, List<String> members) {
    const int maxDisplay = 4;
    final displayMembers = members.take(maxDisplay).toList();
    final remaining = members.length - maxDisplay;
    final surface = Theme.of(context).colorScheme.surface;
    final divider = Theme.of(context).dividerColor;
    final secondary = Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < displayMembers.length; i++)
          Align(
            widthFactor: 0.7,
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: surface, width: 2),
                color: surface,
              ),
              child: displayMembers[i].endsWith('(You)')
                  ? UserAvatar(
                      radius: 14,
                      name: StorageService.getString('user_name') ?? displayMembers[i].replaceAll('(You)', '').trim(),
                      base64Image: StorageService.getString('user_pfp_base64'),
                      themeColorHex: StorageService.getString('user_pfp_color'),
                    )
                  : CircleAvatar(
                      radius: 14,
                      backgroundColor: ColorUtils.getColorForString(displayMembers[i]).withValues(alpha: 0.15),
                      child: Text(
                        displayMembers[i].trim().isNotEmpty ? displayMembers[i].trim()[0].toUpperCase() : '?',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: ColorUtils.getColorForString(displayMembers[i]),
                        ),
                      ),
                    ),
            ),
          ),
        if (remaining > 0)
          Align(
            widthFactor: 0.7,
            child: Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: surface,
                border: Border.all(color: divider, width: 1.5),
              ),
              child: Center(
                child: Text(
                  '+$remaining',
                  style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: secondary),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildOverallHeader(BuildContext context, List<GroupModel> groups) {
    double totalOwedByMe = 0.0;
    double totalOwedToMe = 0.0;
    String currencySymbol = '₹';
    
    final currentUserName = StorageService.getString('user_name') ?? 'You';
    
    for (final group in groups) {
      String? userIdentifier;
      for (final member in group.members) {
        if (member.endsWith('(You)')) {
          userIdentifier = member;
          break;
        }
      }
      userIdentifier ??= '$currentUserName (You)';
      
      final debts = BalancesCard.calculatePairwiseDebts(group, userIdentifier);
      for (final debt in debts) {
        if (debt.from == userIdentifier) {
          totalOwedByMe += debt.amount;
        } else if (debt.to == userIdentifier) {
          totalOwedToMe += debt.amount;
        }
      }
      
      if (group.currency.isNotEmpty) {
        final cleaned = group.currency.replaceAll(RegExp(r'[\(\)]'), '').trim();
        if (cleaned.isNotEmpty) currencySymbol = cleaned;
      }
    }

    final onSurface = Theme.of(context).colorScheme.onSurface;

    if (totalOwedByMe > 0.01) {
      return RichText(
        text: TextSpan(
          text: 'Overall, you owe ',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.w500,
            color: onSurface,
            height: 1.4,
          ),
          children: [
            TextSpan(
              text: '$currencySymbol${totalOwedByMe.toStringAsFixed(2)}',
              style: const TextStyle(color: Color(0xFFEF4444)),
            ),
          ],
        ),
      );
    } else if (totalOwedToMe > 0.01) {
      return RichText(
        text: TextSpan(
          text: 'Overall, you are owed ',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.w500,
            color: onSurface,
            height: 1.4, // 28px line height
          ),
          children: [
            TextSpan(
              text: '$currencySymbol${totalOwedToMe.toStringAsFixed(2)}',
              style: const TextStyle(color: Color(0xFF10B981)),
            ),
          ],
        ),
      );
    }

    return Text(
      'Overall, you are all settled up!',
      style: GoogleFonts.plusJakartaSans(
        fontSize: 20,
        fontWeight: FontWeight.w500,
        color: onSurface,
        height: 1.4,
      ),
    );
  }

  static final Map<String, Uint8List> _groupPhotoCache = {};

  Widget _buildGroupCardAvatar(GroupModel group, Color groupColor) {
    final encoded = group.avatarBase64;
    if (encoded != null && encoded.isNotEmpty) {
      try {
        final bytes = _groupPhotoCache.putIfAbsent(encoded, () => base64Decode(encoded));
        return ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Image.memory(
            bytes,
            width: 52,
            height: 52,
            fit: BoxFit.cover,
          ),
        );
      } catch (_) {}
    }

    return Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: groupColor.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Center(
        child: Text(
          group.name.isNotEmpty ? group.name[0].toUpperCase() : '?',
          style: TextStyle(
            color: groupColor,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _buildGroupCard(BuildContext context, GroupModel group, Color onSurface, Color secondary) {
    final theme = Theme.of(context);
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

    return OpenContainer(
      useRootNavigator: true,
      tappable: false,
      closedElevation: 0,
      openElevation: 0,
      closedColor: theme.cardColor,
      openColor: theme.scaffoldBackgroundColor,
      middleColor: theme.scaffoldBackgroundColor,
      closedShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      openShape: const RoundedRectangleBorder(),
      clipBehavior: Clip.antiAlias,
      transitionDuration: const Duration(milliseconds: 500),
      transitionType: ContainerTransitionType.fade,
      routeSettings: RouteSettings(name: '/groups/${group.id}'),
      onClosed: (_) {
        SystemNavigator.routeInformationUpdated(uri: Uri.parse('/groups'));
      },
      closedBuilder: (context, openContainer) {
        return GestureDetector(
          onTap: () {
            SystemNavigator.routeInformationUpdated(uri: Uri.parse('/groups/${group.id}'));
            openContainer();
          },
          behavior: HitTestBehavior.opaque,
          child: Container(
            decoration: BoxDecoration(
              color: Color.alphaBlend(groupColor.withValues(alpha: 0.04), theme.cardColor),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: Color.alphaBlend(groupColor.withValues(alpha: 0.22), theme.dividerColor),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.02),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            padding: EdgeInsets.all(MediaQuery.of(context).size.width < 600 ? 16 : 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    _buildGroupCardAvatar(group, groupColor),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        group.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    _buildTypeIcon(context, group.type),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Text(
                      '${group.members.length} member${group.members.length == 1 ? '' : 's'}',
                      style: TextStyle(fontSize: 15, color: secondary),
                    ),
                    if (group.endDate != null && hasPending) ...[
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: groupColor.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          isExpired ? 'Expired' : '$daysLeft days left',
                          style: TextStyle(
                            color: groupColor.withValues(alpha: 0.8),
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 8),
                _buildOverlappingAvatars(context, group.members),
              ],
            ),
          ),
        );
      },
      openBuilder: (context, closeContainer) {
        return GroupDetailsScreen(groupId: group.id);
      },
    );
  }

  Widget _buildAnimatedHeader(BuildContext context, Widget child) {
    final animation = CurvedAnimation(
      parent: _cardsAnimController,
      curve: const Interval(0.0, 0.38, curve: Curves.easeOutCubic),
    );
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.20),
        end: Offset.zero,
      ).animate(animation),
      child: FadeTransition(
        opacity: animation,
        child: child,
      ),
    );
  }

  Widget _buildAnimatedEmptyState(BuildContext context, Widget child) {
    final animation = CurvedAnimation(
      parent: _cardsAnimController,
      curve: const Interval(0.20, 0.65, curve: Curves.easeOutCubic),
    );
    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.22),
        end: Offset.zero,
      ).animate(animation),
      child: FadeTransition(
        opacity: animation,
        child: child,
      ),
    );
  }

  Widget _buildAnimatedCard(BuildContext context, Widget child, int index) {
    // Stagger each card: each card appears one by one slowly and distinctly
    final start = (0.20 + (index * 0.15)).clamp(0.0, 0.75);
    final end = (start + 0.38).clamp(0.0, 1.0);

    final animation = CurvedAnimation(
      parent: _cardsAnimController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );

    return SlideTransition(
      position: Tween<Offset>(
        begin: const Offset(0, 0.35),
        end: Offset.zero,
      ).animate(animation),
      child: FadeTransition(
        opacity: animation,
        child: child,
      ),
    );
  }

  Widget _buildRefreshIndicator() {
    return AnimatedBuilder(
      animation: _refreshExitAnimController,
      builder: (context, child) {
        if (!_isRefreshing && _pullProgress <= 0.0) {
          return const SizedBox.shrink();
        }

        final top = _isRefreshing
            ? 14.0
            : (-36.0 + (_pullDistance * (50.0 / _refreshTriggerDistance))).clamp(-36.0, 14.0);

        final exitVal = _refreshExitAnimController.value;
        final scale = _isRefreshing
            ? (1.0 - exitVal)
            : (_pullProgress * 0.4 + 0.6).clamp(0.0, 1.0);

        final opacity = _isRefreshing
            ? (1.0 - exitVal).clamp(0.0, 1.0)
            : (_pullProgress * 1.5).clamp(0.0, 1.0);

        return Positioned(
          top: top,
          left: 0,
          right: 0,
          child: Center(
            child: Opacity(
              opacity: opacity,
              child: Transform.scale(
                scale: scale,
                child: Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: Theme.of(context).cardColor,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Theme.of(context).dividerColor.withValues(alpha: 0.15),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.10),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(9.0),
                    child: _isRefreshing
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.2,
                              valueColor: AlwaysStoppedAnimation<Color>(AppTheme.brandColor),
                            ),
                          )
                        : CircularProgressIndicator(
                            value: _pullProgress,
                            strokeWidth: 2.2,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              _canRefresh ? AppTheme.brandColor : Colors.grey,
                            ),
                            backgroundColor: Colors.transparent,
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: Consumer<GroupsProvider>(
        builder: (context, groupsProvider, child) {
          final groups = groupsProvider.filteredGroups;
          final allGroups = groupsProvider.groups;
          final isSearching = groupsProvider.searchQuery.trim().isNotEmpty;
          final onSurface = Theme.of(context).colorScheme.onSurface;
          final secondary = Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey;

          return Stack(
            children: [
              Listener(
                onPointerDown: (_) {
                  _isPointerDown = true;
                },
                onPointerUp: (_) {
                  _isPointerDown = false;
                  _checkAndTriggerRefreshOnRelease();
                },
                onPointerCancel: (_) {
                  _isPointerDown = false;
                  _checkAndTriggerRefreshOnRelease();
                },
                child: NotificationListener<ScrollNotification>(
                  onNotification: _handleScrollNotification,
                  child: Scrollbar(
                    controller: _scrollController,
                    child: ListView(
                      controller: _scrollController,
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: _ClampedBouncingScrollPhysics(maxOverscroll: _maxPullDistance),
                      ),
                    padding: EdgeInsets.fromLTRB(
                      MediaQuery.of(context).size.width < 600 ? 16 : 24,
                      MediaQuery.of(context).size.width < 600 ? 16 : 24,
                      MediaQuery.of(context).size.width < 600 ? 16 : 24,
                      100,
                    ),
                    children: [
                      _buildAnimatedHeader(context, _buildOverallHeader(context, allGroups)),
                      const SizedBox(height: 24),
                      if (groups.isEmpty)
                        _buildAnimatedEmptyState(
                          context,
                          DashedBorderContainer(
                            color: Colors.grey.withValues(alpha: 0.4),
                            strokeWidth: 1.5,
                            borderRadius: 16.0,
                            dashPattern: const [6.0, 4.0],
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
                            child: Center(
                              child: Text(
                                isSearching
                                    ? 'No groups found matching "${groupsProvider.searchQuery}"'
                                    : 'No groups yet. Create one to get started!',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: secondary,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        )
                      else
                        ...groups.asMap().entries.map((entry) {
                          final index = entry.key;
                          final group = entry.value;
                          return _buildAnimatedCard(
                            context,
                            Padding(
                              padding: EdgeInsets.only(bottom: index == groups.length - 1 ? 0 : 16),
                              child: _buildGroupCard(context, group, onSurface, secondary),
                            ),
                            index,
                          );
                        }),
                    ],
                  ),
                ),
              ),
              ),
              _buildRefreshIndicator(),
            ],
          );
        },
      ),
    );
  }
}

class _ClampedBouncingScrollPhysics extends BouncingScrollPhysics {
  final double maxOverscroll;

  const _ClampedBouncingScrollPhysics({
    super.parent,
    this.maxOverscroll = 80.0,
  });

  @override
  _ClampedBouncingScrollPhysics applyTo(ScrollPhysics? ancestor) {
    return _ClampedBouncingScrollPhysics(
      parent: buildParent(ancestor),
      maxOverscroll: maxOverscroll,
    );
  }

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    assert(offset != 0.0);

    // Only clamp downward pull (pull-to-refresh) at the top of the scroll view
    if (position.pixels <= 0 && offset > 0) {
      final double currentOverScroll = -position.pixels;
      if (currentOverScroll >= maxOverscroll) {
        return 0.0;
      }
      final double remaining = maxOverscroll - currentOverScroll;
      final double friction = (remaining / maxOverscroll).clamp(0.35, 1.0);
      final double adjusted = offset * friction * 0.85;
      return math.min(adjusted, remaining);
    }

    return super.applyPhysicsToUserOffset(position, offset);
  }
}
