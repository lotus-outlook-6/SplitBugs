import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';

class ActivityFilterBottomSheet extends StatefulWidget {
  const ActivityFilterBottomSheet({super.key});

  static const double compactExtent = 0.68;
  static const double peekExtent = 0.88;
  static const double fullExtent = 1.0;

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (_) => const ActivityFilterBottomSheet(),
    );
  }

  static double computeRubberExtent(double anchor, double raw) {
    final d = raw - anchor;

    if ((anchor - compactExtent).abs() < 0.01) {
      if (d >= 0) {
        if (d <= 0.09) {
          return (compactExtent + d * 0.42).clamp(0.0, 1.0);
        }
        if (d <= 0.22) {
          return (compactExtent + 0.09 * 0.42 + (d - 0.09) * 1.05).clamp(0.0, 1.0);
        }
        return (peekExtent + (d - 0.22) * 0.60).clamp(0.0, 1.0);
      } else {
        if (d >= -0.06) {
          return (compactExtent + d * 0.55).clamp(0.10, 1.0);
        }
        return (compactExtent - 0.06 * 0.55 + (d + 0.06) * 1.05).clamp(0.10, 1.0);
      }
    }

    if ((anchor - peekExtent).abs() < 0.01) {
      if (d >= 0) {
        return (peekExtent + d * 0.45).clamp(0.0, 1.0);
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

  static double resolveSnapTarget({
    required double anchor,
    required double extent,
    required double velocity,
  }) {
    if ((anchor - compactExtent).abs() < 0.01) {
      if (velocity > 420 || extent < 0.48) return 0.0;
      if (velocity < -1300 && extent > 0.84) return fullExtent;
      if (velocity < -550 || extent >= 0.78) return peekExtent;
      return compactExtent;
    }

    if ((anchor - peekExtent).abs() < 0.01) {
      if ((velocity > 900 && extent < 0.65) || extent < 0.45) return 0.0;
      if (velocity > 360 || extent < 0.77) return compactExtent;
      if (velocity < -850 || extent >= 0.945) return fullExtent;
      return peekExtent;
    }

    if ((velocity > 1100 && extent < 0.72) || extent < 0.45) return 0.0;
    if (extent < 0.73) return compactExtent;
    if (velocity > 380 || extent < 0.96) return peekExtent;
    return fullExtent;
  }

  @override
  State<ActivityFilterBottomSheet> createState() =>
      _ActivityFilterBottomSheetState();
}

class _ActivityFilterBottomSheetState extends State<ActivityFilterBottomSheet>
    with SingleTickerProviderStateMixin {
  late ActivityTypeFilter _type;
  late ActivityDateFilter _date;
  String? _groupId;

  late final AnimationController _snapAnimController;
  late Animation<double> _snapAnimation;
  double _currentExtent = ActivityFilterBottomSheet.compactExtent;
  double _settledExtent = ActivityFilterBottomSheet.compactExtent;
  double _dragAnchorExtent = ActivityFilterBottomSheet.compactExtent;
  double _rawExtent = ActivityFilterBottomSheet.compactExtent;
  bool _isPopping = false;

  @override
  void initState() {
    super.initState();
    final provider = context.read<ActivityProvider>();
    _type = provider.typeFilter;
    _date = provider.dateFilter;
    _groupId = provider.groupFilterId;
    _snapAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
  }

  @override
  void dispose() {
    _snapAnimController.dispose();
    super.dispose();
  }

  void _safePop() {
    if (!_isPopping && mounted && Navigator.of(context).canPop()) {
      _isPopping = true;
      Navigator.of(context).pop();
    }
  }

  void _animateTo(double targetExtent, {VoidCallback? onComplete}) {
    final start = _currentExtent;
    if (targetExtent > 0) {
      _settledExtent = targetExtent;
    }
    final Curve curve = targetExtent == 0.0
        ? Curves.easeInCubic
        : (targetExtent >= ActivityFilterBottomSheet.fullExtent
            ? Curves.easeOutCubic
            : Curves.easeOutBack);
    _snapAnimation = Tween<double>(begin: start, end: targetExtent).animate(
      CurvedAnimation(parent: _snapAnimController, curve: curve),
    )..addListener(() {
        if (mounted) {
          setState(() => _currentExtent = _snapAnimation.value);
        }
      });
    _snapAnimController.forward(from: 0).then((_) {
      if (mounted) onComplete?.call();
    });
  }

  bool get _hasAnySelected =>
      _type != ActivityTypeFilter.all ||
      _date != ActivityDateFilter.allTime ||
      (_groupId != null && _groupId!.isNotEmpty);

  void _apply() {
    FeedbackService.mediumImpact();
    context.read<ActivityProvider>().setFilters(
          typeFilter: _type,
          dateFilter: _date,
          groupFilterId: _groupId,
          updateGroup: true,
        );
    _safePop();
  }

  void _resetAll() {
    FeedbackService.selectionClick();
    setState(() {
      _type = ActivityTypeFilter.all;
      _date = ActivityDateFilter.allTime;
      _groupId = null;
    });
  }

  Widget _buildFilterChip({
    required String label,
    required bool selected,
    required VoidCallback onTap,
    IconData? icon,
    Color? dotColor,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final onSurface = theme.colorScheme.onSurface;

    return Material(
      color: selected
          ? AppTheme.brandColor.withValues(alpha: isDark ? 0.22 : 0.12)
          : theme.scaffoldBackgroundColor,
      borderRadius: BorderRadius.circular(100),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () {
          FeedbackService.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(100),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(100),
            // Constant width (1.4) so selecting/unselecting never shifts neighboring chips
            border: Border.all(
              color: selected ? AppTheme.brandColor : theme.dividerColor,
              width: 1.4,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: selected
                      ? AppTheme.brandColor
                      : onSurface.withValues(alpha: 0.65),
                ),
                const SizedBox(width: 6),
              ] else if (dotColor != null) ...[
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 7),
              ],
              // Hidden w600 copy locks exact chip width across selected/unselected states
              Flexible(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Opacity(
                      opacity: 0.0,
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight:
                            selected ? FontWeight.w600 : FontWeight.w500,
                        color: selected ? AppTheme.brandColor : onSurface,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final groups = context.watch<GroupsProvider>().groups;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    final fullScreenProgress =
        ((_currentExtent - ActivityFilterBottomSheet.peekExtent) /
                (ActivityFilterBottomSheet.fullExtent -
                    ActivityFilterBottomSheet.peekExtent))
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
        ? theme.cardColor
        : Color.alphaBlend(Colors.black54, theme.scaffoldBackgroundColor);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.overlayStyleForSurface(
        topOverlaySurface,
        bottomSurfaceColor: theme.cardColor,
      ),
      child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: _safePop,
      child: Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Align(
          alignment: Alignment.bottomCenter,
          child: FractionallySizedBox(
            heightFactor: clampedHeightFactor,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {},
              child: Container(
                decoration: BoxDecoration(
                  color: theme.cardColor,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(topCornerRadius),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: [
                    // Draggable handle & fixed-height header
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onVerticalDragStart: (_) {
                        _snapAnimController.stop();
                        _dragAnchorExtent = _settledExtent;
                        _rawExtent = _currentExtent;
                      },
                      onVerticalDragUpdate: (details) {
                        final screenHeight = MediaQuery.of(context).size.height;
                        if (screenHeight <= 0) return;
                        final delta =
                            -(details.primaryDelta ?? 0.0) / screenHeight;
                        setState(() {
                          _rawExtent = (_rawExtent + delta).clamp(0.10, 1.30);
                          _currentExtent =
                              ActivityFilterBottomSheet.computeRubberExtent(
                            _dragAnchorExtent,
                            _rawExtent,
                          );
                        });
                      },
                      onVerticalDragEnd: (details) {
                        final velocity = details.primaryVelocity ?? 0;
                        final target =
                            ActivityFilterBottomSheet.resolveSnapTarget(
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
                          SizedBox(height: topSafePadding),
                          MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: Container(
                              width: double.infinity,
                              padding:
                                  const EdgeInsets.only(top: 12, bottom: 8),
                              child: Center(
                                child: Container(
                                  width: 40,
                                  height: 4,
                                  decoration: BoxDecoration(
                                    color: Colors.grey.shade400
                                        .withValues(alpha: 0.65),
                                    borderRadius: BorderRadius.circular(2),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 4, 16, 12),
                            child: SizedBox(
                              height: 32,
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Filter Activity',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w700,
                                        color: theme.colorScheme.onSurface,
                                      ),
                                    ),
                                  ),
                                  Visibility(
                                    visible: _hasAnySelected,
                                    maintainSize: true,
                                    maintainAnimation: true,
                                    maintainState: true,
                                    child: TextButton(
                                      onPressed:
                                          _hasAnySelected ? _resetAll : null,
                                      style: TextButton.styleFrom(
                                        minimumSize: Size.zero,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 4,
                                        ),
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: const Text(
                                        'Reset',
                                        style: TextStyle(
                                          color: AppTheme.brandColor,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 14,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, thickness: 1, color: theme.dividerColor),
                    Expanded(
                      child: SingleChildScrollView(
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 18, 20, 18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TYPE',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.0,
                                color: theme.textTheme.bodySmall?.color,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _buildFilterChip(
                                  label: 'All',
                                  icon: Icons.layers_outlined,
                                  selected: _type == ActivityTypeFilter.all,
                                  onTap: () => setState(
                                      () => _type = ActivityTypeFilter.all),
                                ),
                                _buildFilterChip(
                                  label: 'Expenses',
                                  icon: Icons.receipt_long_outlined,
                                  selected:
                                      _type == ActivityTypeFilter.expenses,
                                  onTap: () => setState(() =>
                                      _type = ActivityTypeFilter.expenses),
                                ),
                                _buildFilterChip(
                                  label: 'Payments',
                                  icon: Icons.check_circle_outline,
                                  selected:
                                      _type == ActivityTypeFilter.payments,
                                  onTap: () => setState(() =>
                                      _type = ActivityTypeFilter.payments),
                                ),
                                _buildFilterChip(
                                  label: 'Comments',
                                  icon: Icons.chat_bubble_outline,
                                  selected:
                                      _type == ActivityTypeFilter.comments,
                                  onTap: () => setState(() =>
                                      _type = ActivityTypeFilter.comments),
                                ),
                                _buildFilterChip(
                                  label: 'Groups',
                                  icon: Icons.group_outlined,
                                  selected: _type == ActivityTypeFilter.groups,
                                  onTap: () => setState(
                                      () => _type = ActivityTypeFilter.groups),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20),
                            Text(
                              'TIME RANGE',
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.0,
                                color: theme.textTheme.bodySmall?.color,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _buildFilterChip(
                                  label: 'All Time',
                                  selected:
                                      _date == ActivityDateFilter.allTime,
                                  onTap: () => setState(
                                      () => _date = ActivityDateFilter.allTime),
                                ),
                                _buildFilterChip(
                                  label: 'Today',
                                  selected: _date == ActivityDateFilter.today,
                                  onTap: () => setState(
                                      () => _date = ActivityDateFilter.today),
                                ),
                                _buildFilterChip(
                                  label: 'Last 7 Days',
                                  selected:
                                      _date == ActivityDateFilter.last7Days,
                                  onTap: () => setState(() =>
                                      _date = ActivityDateFilter.last7Days),
                                ),
                                _buildFilterChip(
                                  label: 'Last 30 Days',
                                  selected:
                                      _date == ActivityDateFilter.last30Days,
                                  onTap: () => setState(() =>
                                      _date = ActivityDateFilter.last30Days),
                                ),
                              ],
                            ),
                            if (groups.isNotEmpty) ...[
                              const SizedBox(height: 20),
                              Text(
                                'GROUP',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 1.0,
                                  color: theme.textTheme.bodySmall?.color,
                                ),
                              ),
                              const SizedBox(height: 10),
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  _buildFilterChip(
                                    label: 'All Groups',
                                    selected:
                                        _groupId == null || _groupId!.isEmpty,
                                    onTap: () =>
                                        setState(() => _groupId = null),
                                  ),
                                  ...groups.map(
                                    (g) => _buildFilterChip(
                                      label: g.name,
                                      dotColor: g.avatarColor,
                                      selected: _groupId == g.id,
                                      onTap: () =>
                                          setState(() => _groupId = g.id),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    Divider(height: 1, thickness: 1, color: theme.dividerColor),
                    Padding(
                      padding: EdgeInsets.fromLTRB(20, 12, 20, 14 + bottomPad),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                FeedbackService.lightImpact();
                                _safePop();
                              },
                              style: OutlinedButton.styleFrom(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                side: BorderSide(color: theme.dividerColor),
                                shape: const StadiumBorder(),
                                foregroundColor: theme.colorScheme.onSurface,
                              ),
                              child: const Text(
                                'Cancel',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton(
                              onPressed: _apply,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: AppTheme.brandColor,
                                foregroundColor: Colors.white,
                                elevation: 0,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 14),
                                shape: const StadiumBorder(),
                              ),
                              child: const Text(
                                'Apply Filters',
                                style: TextStyle(fontWeight: FontWeight.w600),
                              ),
                            ),
                          ),
                        ],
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
  }
}
