import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:animations/animations.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/widgets/dashed_border.dart';
import 'package:splitsbug_app/core/widgets/hollow_airplane_icon.dart';
import 'package:splitsbug_app/core/widgets/shimmer_skeleton.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/utils/color_utils.dart';
import 'package:splitsbug_app/core/utils/currency_formatter.dart';
import 'package:splitsbug_app/core/utils/ui_scale.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';
import 'package:splitsbug_app/features/activity/models/activity_entry.dart';
import 'package:splitsbug_app/features/activity/widgets/activity_filter_bottom_sheet.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/screens/group_details_screen.dart';

class ActivityScreen extends StatefulWidget {
  const ActivityScreen({super.key});

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  static const int _pageSize = 10;

  final ScrollController _scrollController = ScrollController();
  int _visibleCount = _pageSize;
  bool _isSkeletonRefreshing = false;
  bool _revealAfterRefresh = false;
  int _refreshGeneration = 0;
  Timer? _skeletonTimer;

  @override
  void dispose() {
    _skeletonTimer?.cancel();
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
        _visibleCount = _pageSize;
      });
    }
    try {
      await Future.wait([
        context.read<ActivityProvider>().refreshActivities(),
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

  String _cleanCurrencySymbol(String currency) {
    if (currency.contains('AUD') || currency.contains('A\$')) return 'A\$';
    if (currency.contains('CAD') || currency.contains('C\$')) return 'C\$';
    final matchInParen = RegExp(r'\((.*?)\)').firstMatch(currency);
    if (matchInParen != null) {
      return matchInParen.group(1)!;
    }
    final match = RegExp(r'[\u20B9$€£¥]').firstMatch(currency);
    if (match != null) {
      return match.group(0)!;
    }
    return currency;
  }

  Widget _buildTypeIcon(String type, Color color, {double size = 20}) {
    switch (type) {
      case 'Home':
        return Icon(Icons.home_outlined, color: color, size: size);
      case 'Couple':
        return Icon(Icons.favorite_border, color: color, size: size);
      case 'Developer':
        return Icon(Icons.code_rounded, color: color, size: size);
      case 'Other':
        return Icon(Icons.list, color: color, size: size);
      case 'Trip':
      default:
        return HollowAirplaneIcon(color: color, size: size, strokeWidth: 1.5);
    }
  }

  void _onActivityTap(BuildContext context, ActivityEntry activity, GroupModel? group) {
    if (activity.groupId.isEmpty) return;

    if (activity.type == 'group_deleted' || group == null) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'This group has been deleted',
            style: TextStyle(fontWeight: FontWeight.w500),
          ),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.only(bottom: 24, left: 20, right: 20),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return;
    }

    String? targetExpenseId = activity.expenseId;
    if (targetExpenseId == null || targetExpenseId.isEmpty) {
      if (activity.targetName != null) {
        final match = group.expenses.where((e) =>
          e.description.trim().toLowerCase() == activity.targetName!.trim().toLowerCase()
        ).firstOrNull;
        if (match != null) {
          targetExpenseId = match.id;
        }
      }
    }

    if (targetExpenseId != null && targetExpenseId.isNotEmpty) {
      context.push('/groups/${activity.groupId}?expenseId=$targetExpenseId');
    } else if (activity.type == 'payment_settled') {
      context.push('/groups/${activity.groupId}?settleUp=true');
    } else if (activity.type == 'comment_added') {
      context.push('/groups/${activity.groupId}?comments=true');
    } else {
      context.push('/groups/${activity.groupId}');
    }
  }

  Widget _buildActivityCard(
    BuildContext context,
    ActivityEntry activity,
    GroupModel? group,
    Color onSurface,
    Color secondary,
  ) {
    final theme = Theme.of(context);
    final groupColor = group?.avatarColor ??
        ColorUtils.getColorForString(activity.groupName ?? activity.groupId);
    final groupName = group?.name ?? activity.groupName ?? 'Group';
    final groupType = group?.type ?? 'Trip';

    // Natural avatar matching Groups tab
    Widget avatarWidget;
    if (activity.type == 'payment_settled') {
      avatarWidget = Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: const Color(0xFF10B981).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: Container(
            width: 30,
            height: 30,
            decoration: const BoxDecoration(
              color: Color(0xFF10B981),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.check,
              color: Colors.white,
              size: 18,
            ),
          ),
        ),
      );
    } else if (activity.type == 'group_created') {
      avatarWidget = Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: groupColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: Text(
            groupName.isNotEmpty ? groupName[0].toUpperCase() : 'G',
            style: TextStyle(
              color: groupColor,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      );
    } else if (activity.type == 'group_deleted') {
      avatarWidget = Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: const Color(0xFFEF4444).withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Center(
          child: Icon(
            Icons.delete_outline,
            color: Color(0xFFEF4444),
            size: 22,
          ),
        ),
      );
    } else if (activity.type == 'comment_added') {
      avatarWidget = Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: groupColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: Icon(
            Icons.chat_bubble_outline,
            color: groupColor,
            size: 22,
          ),
        ),
      );
    } else {
      // Expense added / default
      avatarWidget = Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: groupColor.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: Icon(
            Icons.receipt_long_outlined,
            color: groupColor,
            size: 22,
          ),
        ),
      );
    }

    if (activity.type == 'group_deleted' || group == null) {
      return Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: groupColor.withValues(alpha: 0.03),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: groupColor.withValues(alpha: 0.1),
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
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              FeedbackService.lightImpact();
              _onActivityTap(context, activity, group);
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  avatarWidget,
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                groupName,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: onSurface,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _buildTypeIcon(
                              groupType,
                              secondary.withValues(alpha: 0.5),
                              size: 18,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        _buildActivityText(activity, groupName, onSurface, groupColor),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 13,
                              color: secondary.withValues(alpha: 0.6),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              DateFormat('h:mm a').format(activity.timestamp),
                              style: TextStyle(
                                fontSize: 12,
                                color: secondary.withValues(alpha: 0.75),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    String? targetExpenseId = activity.expenseId;
    if (targetExpenseId == null || targetExpenseId.isEmpty) {
      if (activity.targetName != null) {
        final match = group.expenses.where((e) =>
          e.description.trim().toLowerCase() == activity.targetName!.trim().toLowerCase()
        ).firstOrNull;
        if (match != null) {
          targetExpenseId = match.id;
        }
      }
    }
    final bool openSettleUp = activity.type == 'payment_settled';
    final bool openComments = activity.type == 'comment_added';

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      child: OpenContainer(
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
        routeSettings: RouteSettings(name: '/groups/${activity.groupId}'),
        onClosed: (_) {
          SystemNavigator.routeInformationUpdated(uri: Uri.parse('/activity'));
        },
        closedBuilder: (context, openContainer) {
          return GestureDetector(
            onTap: () {
              FeedbackService.lightImpact();
              SystemNavigator.routeInformationUpdated(uri: Uri.parse('/groups/${activity.groupId}'));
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
              padding: const EdgeInsets.all(16),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  avatarWidget,
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top Row: Group name on left, Group type icon on top-right (no chevron arrow)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Expanded(
                              child: Text(
                                groupName,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                  color: onSurface,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            _buildTypeIcon(
                              groupType,
                              secondary.withValues(alpha: 0.5),
                              size: 18,
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        // Activity description
                        _buildActivityText(activity, groupName, onSurface, groupColor),
                        const SizedBox(height: 8),
                        // Timestamp
                        Row(
                          children: [
                            Icon(
                              Icons.access_time,
                              size: 13,
                              color: secondary.withValues(alpha: 0.6),
                            ),
                            const SizedBox(width: 5),
                            Text(
                              DateFormat('h:mm a').format(activity.timestamp),
                              style: TextStyle(
                                fontSize: 12,
                                color: secondary.withValues(alpha: 0.75),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        openBuilder: (context, closeContainer) {
          return GroupDetailsScreen(
            groupId: activity.groupId,
            initialExpenseId: targetExpenseId,
            openSettleUp: openSettleUp,
            openComments: openComments,
          );
        },
      ),
    );
  }

  Widget _buildActivityText(
    ActivityEntry activity,
    String groupName,
    Color onSurface,
    Color groupColor,
  ) {
    final currentUserName = StorageService.getString('user_name') ?? 'Me';
    final truncatedGroupName = groupName.length > 35 ? '${groupName.substring(0, 35)}...' : groupName;

    if (activity.type == 'group_created') {
      return RichText(
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        text: TextSpan(
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: onSurface,
            height: 1.4,
          ),
          children: [
            const TextSpan(text: 'You created the group '),
            TextSpan(
              text: truncatedGroupName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }

    if (activity.type == 'group_deleted') {
      return RichText(
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        text: TextSpan(
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: onSurface,
            height: 1.4,
          ),
          children: [
            const TextSpan(text: 'You deleted the group '),
            TextSpan(
              text: truncatedGroupName,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
      );
    }

    if (activity.type == 'payment_settled') {
      final rawActor = activity.actorName ?? 'Someone';
      final isActorMe = rawActor.contains('(You)') ||
          rawActor.toLowerCase() == currentUserName.toLowerCase() ||
          rawActor.toLowerCase() == '$currentUserName (you)'.toLowerCase();
      final actor = isActorMe ? 'You' : rawActor.replaceAll('(You)', '').trim();

      final rawPayee = activity.payeeName ?? '';
      final isPayeeMe = rawPayee.contains('(You)') ||
          rawPayee.toLowerCase() == currentUserName.toLowerCase() ||
          rawPayee.toLowerCase() == '$currentUserName (you)'.toLowerCase();
      final payee = isPayeeMe ? 'you' : rawPayee.replaceAll('(You)', '').trim();

      final cur = _cleanCurrencySymbol(activity.currency ?? '₹');
      final amount = activity.amount != null
          ? CurrencyFormatter.format(activity.amount!, symbol: cur)
          : '';

      final targetReason = (activity.targetName != null &&
              activity.targetName!.trim().isNotEmpty &&
              activity.targetName!.trim().toLowerCase() != 'payment')
          ? activity.targetName!.trim()
          : 'Payment';

      return RichText(
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        text: TextSpan(
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: onSurface,
            height: 1.4,
          ),
          children: [
            TextSpan(
              text: actor,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const TextSpan(text: ' paid '),
            if (payee.isNotEmpty) ...[
              TextSpan(
                text: '$payee ',
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ],
            TextSpan(
              text: amount,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF10B981),
              ),
            ),
            TextSpan(text: ' for $targetReason'),
          ],
        ),
      );
    }

    if (activity.type == 'expense_added') {
      final rawActor = activity.actorName ?? 'Someone';
      final isActorMe = rawActor.contains('(You)') ||
          rawActor.toLowerCase() == currentUserName.toLowerCase() ||
          rawActor.toLowerCase() == '$currentUserName (you)'.toLowerCase();
      final actor = isActorMe ? 'You' : rawActor.replaceAll('(You)', '').trim();

      final title = activity.targetName ?? 'an expense';
      final cur = _cleanCurrencySymbol(activity.currency ?? '₹');
      final amount = activity.amount != null
          ? CurrencyFormatter.format(activity.amount!, symbol: cur)
          : '';

      return RichText(
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        text: TextSpan(
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: onSurface,
            height: 1.4,
          ),
          children: [
            TextSpan(
              text: actor,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const TextSpan(text: ' added '),
            TextSpan(
              text: title,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            if (amount.isNotEmpty) ...[
              const TextSpan(text: ' ('),
              TextSpan(
                text: amount,
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: groupColor,
                ),
              ),
              const TextSpan(text: ')'),
            ],
          ],
        ),
      );
    }

    if (activity.type == 'comment_added') {
      final rawActor = activity.actorName ?? 'Someone';
      final isActorMe = rawActor.contains('(You)') ||
          rawActor.toLowerCase() == currentUserName.toLowerCase() ||
          rawActor.toLowerCase() == '$currentUserName (you)'.toLowerCase();
      final actor = isActorMe ? 'You' : rawActor.replaceAll('(You)', '').trim();
      final commentMsg = activity.extraData ?? activity.text;

      return RichText(
        maxLines: 3,
        overflow: TextOverflow.ellipsis,
        text: TextSpan(
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: onSurface,
            height: 1.4,
          ),
          children: [
            TextSpan(
              text: actor,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            const TextSpan(text: ' commented: '),
            TextSpan(
              text: '"$commentMsg"',
              style: const TextStyle(
                fontStyle: FontStyle.italic,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    // Default fallback
    return Text(
      activity.text,
      style: GoogleFonts.plusJakartaSans(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: onSurface,
        height: 1.4,
      ),
    );
  }

  String _formatDateHeader(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final itemDate = DateTime(date.year, date.month, date.day);
    final difference = today.difference(itemDate).inDays;

    if (difference == 0) {
      return 'Today, ${DateFormat('MMMM d').format(date)}';
    } else if (difference == 1) {
      return 'Yesterday, ${DateFormat('MMMM d').format(date)}';
    } else if (date.year == now.year) {
      return DateFormat('MMMM d').format(date);
    } else {
      return DateFormat('MMMM d, yyyy').format(date);
    }
  }

  Widget _buildDateHeader(String label, Color onSurface, {bool isFirst = false}) {
    return Padding(
      padding: EdgeInsets.only(top: isFirst ? 0 : 20, bottom: 12),
      child: Text(
        label,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: onSurface.withValues(alpha: 0.85),
          letterSpacing: -0.3,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    final secondary = Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey;

    return Consumer2<ActivityProvider, GroupsProvider>(
      builder: (context, activityProvider, groupsProvider, child) {
        final allMatching = activityProvider.filteredActivities;
        final groups = groupsProvider.groups;
        final isSearching = activityProvider.searchQuery.trim().isNotEmpty;
        final hasFilters = activityProvider.hasActiveFilters;

        final int totalCount = allMatching.length;
        final int visibleLimit = isSearching ? totalCount : math.min(_visibleCount, totalCount);
        final activities = allMatching.sublist(0, visibleLimit);
        final bool hasMore = !isSearching && visibleLimit < totalCount;

        // Group visible activities by date
        final Map<DateTime, List<ActivityEntry>> groupedActivities = {};
        for (final activity in activities) {
          final day = DateTime(
            activity.timestamp.year,
            activity.timestamp.month,
            activity.timestamp.day,
          );
          groupedActivities.putIfAbsent(day, () => []).add(activity);
        }

        final List<Widget> listChildren = [];

        if (isSearching) {
          listChildren.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Text(
                'Search Results',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: onSurface,
                  letterSpacing: -0.5,
                ),
              ),
            ),
          );
        }

        if (hasFilters) {
          final parts = <String>[];
          switch (activityProvider.typeFilter) {
            case ActivityTypeFilter.expenses:
              parts.add('Expenses');
              break;
            case ActivityTypeFilter.payments:
              parts.add('Payments');
              break;
            case ActivityTypeFilter.comments:
              parts.add('Comments');
              break;
            case ActivityTypeFilter.groups:
              parts.add('Groups');
              break;
            case ActivityTypeFilter.all:
              break;
          }
          switch (activityProvider.dateFilter) {
            case ActivityDateFilter.today:
              parts.add('Today');
              break;
            case ActivityDateFilter.last7Days:
              parts.add('Last 7 Days');
              break;
            case ActivityDateFilter.last30Days:
              parts.add('Last 30 Days');
              break;
            case ActivityDateFilter.allTime:
              break;
          }
          if (activityProvider.groupFilterId != null &&
              activityProvider.groupFilterId!.isNotEmpty) {
            final matchGroup = groups
                .where((g) => g.id == activityProvider.groupFilterId)
                .firstOrNull;
            if (matchGroup != null) {
              parts.add(matchGroup.name);
            }
          }

          listChildren.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: AppTheme.brandColor.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: AppTheme.brandColor.withValues(alpha: 0.3),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.filter_list_rounded,
                      size: 16,
                      color: AppTheme.brandColor,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: GestureDetector(
                        onTap: () {
                          FeedbackService.lightImpact();
                          ActivityFilterBottomSheet.show(context);
                        },
                        child: Text(
                          parts.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.brandColor,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () {
                        FeedbackService.selectionClick();
                        activityProvider.clearFilters();
                      },
                      borderRadius: BorderRadius.circular(100),
                      child: const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        child: Text(
                          'Clear',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.brandColor,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (_isSkeletonRefreshing) {
          listChildren.add(
            const Padding(
              padding: EdgeInsets.only(bottom: 14),
              child: Align(
                alignment: Alignment.centerLeft,
                child: ShimmerStripeOverlay(
                  borderRadius: BorderRadius.all(Radius.circular(8)),
                  child: ShimmerBone(width: 140, height: 18),
                ),
              ),
            ),
          );
          final skelCount = activities.isEmpty ? 4 : math.min(activities.length, 6);
          for (int i = 0; i < skelCount; i++) {
            listChildren.add(const ActivityTabSkeletonCard());
          }
        } else if (activities.isEmpty) {
          listChildren.add(
            DashedBorderContainer(
              color: Colors.grey.withValues(alpha: 0.4),
              strokeWidth: 1.5,
              borderRadius: 16.0,
              dashPattern: const [6.0, 4.0],
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 24),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isSearching
                          ? 'No activity found matching "${activityProvider.searchQuery}"'
                          : hasFilters
                              ? 'No activity found matching your filters.'
                              : 'No activity to display yet.\nActions taken in groups will appear here.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: secondary,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        height: 1.5,
                      ),
                    ),
                    if (hasFilters) ...[
                      const SizedBox(height: 14),
                      OutlinedButton(
                        onPressed: () {
                          FeedbackService.selectionClick();
                          activityProvider.clearFilters();
                        },
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTheme.brandColor,
                          side: BorderSide(
                            color: AppTheme.brandColor.withValues(alpha: 0.4),
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(100),
                          ),
                        ),
                        child: const Text('Reset Filters'),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        } else {
          int sectionIndex = 0;
          int revealIdx = 0;
          groupedActivities.forEach((date, dayActivities) {
            final headerText = _formatDateHeader(date);
            listChildren.add(
              _buildDateHeader(
                headerText,
                onSurface,
                isFirst: sectionIndex == 0 && !isSearching,
              ),
            );

            for (final activity in dayActivities) {
              GroupModel? group;
              try {
                group = groups.firstWhere((g) => g.id == activity.groupId);
              } catch (_) {
                group = null;
              }
              final card = _buildActivityCard(
                context,
                activity,
                group,
                onSurface,
                secondary,
              );
              if (_revealAfterRefresh) {
                listChildren.add(
                  StaggeredRevealCard(
                    key: ValueKey('act_rev_${_refreshGeneration}_${activity.id}'),
                    index: revealIdx,
                    skeletonPlaceholder: const ActivityTabSkeletonCard(),
                    child: card,
                  ),
                );
              } else {
                listChildren.add(card);
              }
              revealIdx++;
            }
            sectionIndex++;
          });

          if (hasMore) {
            listChildren.add(
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 12),
                child: Center(
                  child: Material(
                    color: Theme.of(context).cardColor,
                    shape: CircleBorder(
                      side: BorderSide(color: Theme.of(context).dividerColor),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () {
                        FeedbackService.selectionClick();
                        setState(() {
                          _visibleCount += _pageSize;
                        });
                      },
                      mouseCursor: SystemMouseCursors.click,
                      customBorder: const CircleBorder(),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: onSurface,
                          size: 26,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            );
          }
        }

        return Scaffold(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          body: RefreshIndicator(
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
                  UiScale.hPadding(context, wide: 24, medium: 18, compact: 14),
                  UiScale.space(context, 24),
                  UiScale.hPadding(context, wide: 24, medium: 18, compact: 14),
                  100,
                ),
                children: listChildren,
              ),
            ),
          ),
        );
      },
    );
  }
}
