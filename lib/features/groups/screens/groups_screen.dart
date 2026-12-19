import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/widgets/dashed_border.dart';
import 'package:splitsbug_app/core/widgets/hollow_airplane_icon.dart';
import 'package:splitsbug_app/core/widgets/shimmer_skeleton.dart';
import 'package:splitsbug_app/core/utils/color_utils.dart';
import 'package:splitsbug_app/core/utils/currency_formatter.dart';
import 'package:splitsbug_app/core/utils/ui_scale.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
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
  bool _isSkeletonRefreshing = false;
  bool _revealAfterRefresh = false;
  int _refreshGeneration = 0;
  Timer? _skeletonTimer;

  @override
  void initState() {
    super.initState();
    _cardsAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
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
    _skeletonTimer?.cancel();
    MainScreen.cardEntranceTrigger.removeListener(_onCardEntranceTriggered);
    _cardsAnimController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _onRefresh() async {
    FeedbackService.lightImpact();
    _skeletonTimer?.cancel();
    if (mounted) {
      setState(() {
        _isSkeletonRefreshing = true;
        _revealAfterRefresh = false;
        _refreshGeneration++;
      });
    }
    try {
      await Future.wait([
        context.read<GroupsProvider>().refreshAndSortGroups(),
        Future.delayed(const Duration(milliseconds: 220)),
      ]);
    } catch (_) {}
    _skeletonTimer = Timer(const Duration(milliseconds: 1600), () {
      if (mounted) {
        setState(() {
          _isSkeletonRefreshing = false;
          _revealAfterRefresh = true;
        });
      }
    });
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
      case 'Developer':
        return Icon(Icons.code_rounded, color: color, size: 24);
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
        currencySymbol = CurrencyFormatter.extractSymbol(group.currency);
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
              text: CurrencyFormatter.format(totalOwedByMe, symbol: currencySymbol),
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
              text: CurrencyFormatter.format(totalOwedToMe, symbol: currencySymbol),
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
            FeedbackService.lightImpact();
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
            padding: EdgeInsets.all(UiScale.isCompactWidth(context) ? 14 : (MediaQuery.of(context).size.width < 600 ? 16 : 20)),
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

          return RefreshIndicator(
            onRefresh: _onRefresh,
            color: AppTheme.brandColor,
            backgroundColor: Theme.of(context).cardColor,
            displacement: 28,
            edgeOffset: 4,
            strokeWidth: 2.5,
            child: Scrollbar(
              controller: _scrollController,
              child: ListView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      UiScale.hPadding(context, wide: 24, medium: 16, compact: 14),
                      UiScale.space(context, 24),
                      UiScale.hPadding(context, wide: 24, medium: 16, compact: 14),
                      100,
                    ),
                    children: [
                      if (_isSkeletonRefreshing) ...[
                        const Padding(
                          padding: EdgeInsets.only(bottom: 24),
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: ShimmerStripeOverlay(
                              borderRadius: BorderRadius.all(Radius.circular(8)),
                              child: ShimmerBone(width: 220, height: 22),
                            ),
                          ),
                        ),
                        ...List.generate(
                          groups.isEmpty ? 3 : groups.length,
                          (_) => const GroupSkeletonCard(),
                        ),
                      ] else ...[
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
                            final cardWidget = Padding(
                              padding: EdgeInsets.only(
                                bottom: index == groups.length - 1 ? 0 : 16,
                              ),
                              child: _buildGroupCard(context, group, onSurface, secondary),
                            );
                            if (_revealAfterRefresh) {
                              return StaggeredRevealCard(
                                key: ValueKey('grp_rev_${_refreshGeneration}_${group.id}'),
                                index: index,
                                skeletonPlaceholder: const GroupSkeletonCard(),
                                child: cardWidget,
                              );
                            }
                            return _buildAnimatedCard(
                              context,
                              cardWidget,
                              index,
                            );
                          }),
                      ],
                    ],
                  ),
                ),
              );
        },
      ),
    );
  }
}
