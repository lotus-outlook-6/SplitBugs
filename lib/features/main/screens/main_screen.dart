import 'dart:async';
import 'package:flutter/material.dart';
import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'package:animations/animations.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/services/os_notification_service.dart';
import 'package:splitsbug_app/core/services/reminder_scheduler_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/features/groups/models/comment_entry.dart';
import 'package:splitsbug_app/features/groups/screens/create_group_screen.dart';
import 'package:splitsbug_app/core/widgets/custom_checklist_icon.dart';
import 'package:splitsbug_app/core/widgets/search_bar_widget.dart';
import 'package:splitsbug_app/features/notifications/screens/notifications_screen.dart';
import 'package:splitsbug_app/features/notifications/providers/notifications_provider.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';
import 'package:flutter/rendering.dart';
import 'package:splitsbug_app/core/widgets/app_launch_splash_screen.dart';
import 'package:splitsbug_app/core/services/app_lock_service.dart';
import 'package:google_fonts/google_fonts.dart';

class MainScreen extends StatefulWidget {
  static bool hasFinishedInitialSplash = false;
  static bool showSplashFromLogin = false;
  static bool showSplashFromUnlock = false;
  static final ValueNotifier<int> cardEntranceTrigger = ValueNotifier<int>(0);

  final StatefulNavigationShell navigationShell;
  final List<Widget> children;

  const MainScreen({
    super.key,
    required this.navigationShell,
    required this.children,
  });

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> with TickerProviderStateMixin {
  bool _showSplash = !MainScreen.hasFinishedInitialSplash || MainScreen.showSplashFromLogin || MainScreen.showSplashFromUnlock;
  bool _isSplashFromLogin = MainScreen.showSplashFromLogin;
  bool _isSplashFromUnlock = MainScreen.showSplashFromUnlock;
  bool _reverse = false;
  bool _isSearching = false;
  bool _isCreatingGroup = false;
  bool _renderCreateGroup = false;
  bool _canSaveGroup = false;
  final GlobalKey<CreateGroupScreenState> _createGroupKey = GlobalKey<CreateGroupScreenState>();
  bool _hideFab = false;
  // Set to true in future when ready to bring back the filter button on Activity tab
  static const bool _showActivityFilterFab = false;
  bool _isNotificationsOpen = false;
  bool _showNotificationsPanel = false;
  late final AnimationController _fabRotateController;
  double _rotationStartAngle = 0.0;
  double _rotationEndAngle = 0.0;

  void _openCreateGroup() {
    FeedbackService.lightImpact();
    setState(() {
      _rotationStartAngle = 0.0;
      _rotationEndAngle = math.pi / 4;
      _renderCreateGroup = true;
      _isCreatingGroup = true;
      _canSaveGroup = false;
    });
    _fabRotateController.forward(from: 0.0);
    _createGroupController.forward(from: 0.0);
    SystemNavigator.routeInformationUpdated(uri: Uri.parse('/groups/create'));
  }

  void _closeCreateGroup() {
    FocusScope.of(context).unfocus();
    setState(() {
      _rotationStartAngle = math.pi / 4;
      _rotationEndAngle = math.pi / 2;
      _isCreatingGroup = false;
      _canSaveGroup = false;
    });
    _fabRotateController.forward(from: 0.0).then((_) {
      if (mounted && !_isCreatingGroup) {
        setState(() {
          _rotationStartAngle = 0.0;
          _rotationEndAngle = 0.0;
          _fabRotateController.value = 0.0;
        });
      }
    });
    _createGroupController.reverse().then((_) {
      if (mounted && !_isCreatingGroup) {
        setState(() {
          _renderCreateGroup = false;
        });
      }
    });
    SystemNavigator.routeInformationUpdated(uri: Uri.parse('/groups'));
  }

  late final AnimationController _notifController;
  late final AnimationController _notifMorphController;
  late final AnimationController _createGroupController;
  late final Animation<double> _createGroupAnimation;
  StreamSubscription<Map<String, dynamic>>? _osNotifTapSub;
  StreamSubscription<Map<String, dynamic>>? _inlineReplySub;
  GroupsProvider? _groupsProviderRef;

  @override
  void initState() {
    super.initState();
    _isSplashFromLogin = MainScreen.showSplashFromLogin;
    _isSplashFromUnlock = MainScreen.showSplashFromUnlock;
    if (_isSplashFromLogin || _isSplashFromUnlock) {
      _showSplash = true;
    }
    _notifController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );
    _notifController.addStatusListener((status) {
      if (status == AnimationStatus.dismissed) {
        if (mounted && !_isNotificationsOpen) {
          setState(() {
            _showNotificationsPanel = false;
          });
        }
      }
    });

    _notifMorphController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
      value: 1.0,
    );

    _fabRotateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );

    _createGroupController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
      reverseDuration: const Duration(milliseconds: 320),
    );
    _createGroupAnimation = CurvedAnimation(
      parent: _createGroupController,
      curve: Curves.fastOutSlowIn,
      reverseCurve: Curves.easeInCubic,
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _groupsProviderRef = context.read<GroupsProvider>();
      _groupsProviderRef?.addListener(_onGroupsChangedForReminders);
      _syncRemindersNow();
      _importOfflineInlineReplies();
    });

    _inlineReplySub = OsNotificationService.onInlineReply.listen(_applyInlineReplyPayload);

    _osNotifTapSub = OsNotificationService.onNotificationTap.listen((payload) {
      if (!mounted) return;
      final typeName = payload['type']?.toString() ?? 'expense';
      final type = AppNotificationType.values.firstWhere(
        (t) => t.name == typeName,
        orElse: () => AppNotificationType.expense,
      );
      final notif = AppNotification(
        id: 'os_${DateTime.now().millisecondsSinceEpoch}',
        type: type,
        title: payload['title']?.toString() ?? 'SplitBugs',
        body: payload['body']?.toString() ?? '',
        timestamp: DateTime.now(),
        groupId: payload['groupId']?.toString(),
        groupName: payload['groupName']?.toString(),
        expenseId: payload['expenseId']?.toString(),
        isDeveloper: payload['isDeveloper'] == true,
      );
      NotificationsScreen.handleNotificationAction(context, notif);
    });
  }

  Future<void> _importOfflineInlineReplies() async {
    final pending = await OsNotificationService.drainPendingInlineReplies();
    for (final reply in pending) {
      await _applyInlineReplyPayload(reply);
    }
  }

  Future<void> _applyInlineReplyPayload(Map<String, dynamic> payload) async {
    if (!mounted) return;
    final groupId = payload['groupId']?.toString() ?? '';
    final text = payload['text']?.toString().trim() ?? '';
    if (groupId.isEmpty || text.isEmpty) return;

    final tsMillis = (payload['timestampMillis'] as num?)?.toInt();
    final timestamp = tsMillis != null && tsMillis > 0
        ? DateTime.fromMillisecondsSinceEpoch(tsMillis)
        : DateTime.now();

    final myName = StorageService.getString('user_name');
    final author = (myName != null && myName.trim().isNotEmpty) ? myName.trim() : 'You';

    final comment = CommentEntry(
      id: 'reply_${timestamp.microsecondsSinceEpoch}',
      authorName: author,
      text: text,
      timestamp: timestamp,
    );

    final groupsProvider = context.read<GroupsProvider>();
    final activityProvider = context.read<ActivityProvider>();
    await groupsProvider.addComment(groupId, comment, activityProvider);
  }

  void _onGroupsChangedForReminders() {
    _syncRemindersNow(emitInApp: false);
  }

  void _syncRemindersNow({bool emitInApp = true}) {
    if (!mounted) return;
    final groups = context.read<GroupsProvider>().groups;
    final notifProvider = context.read<NotificationsProvider>();
    ReminderSchedulerService.syncReminders(
      groups,
      notifProvider,
      emitImmediateInAppIfDueToday: emitInApp,
    );
  }

  OverlayEntry? _toastEntry;

  @override
  void dispose() {
    _osNotifTapSub?.cancel();
    _inlineReplySub?.cancel();
    _groupsProviderRef?.removeListener(_onGroupsChangedForReminders);
    if (_toastEntry?.mounted ?? false) {
      _toastEntry?.remove();
    }
    _toastEntry = null;
    _notifController.dispose();
    _notifMorphController.dispose();
    _fabRotateController.dispose();
    _createGroupController.dispose();
    super.dispose();
  }

  void _showFadeToast(String message) {
    if (_toastEntry?.mounted ?? false) {
      _toastEntry?.remove();
    }
    _toastEntry = null;

    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => _AndroidToast(
        message: message,
        onDismissed: () {
          if (_toastEntry == entry) {
            _toastEntry = null;
          }
          if (entry.mounted) {
            entry.remove();
          }
        },
      ),
    );

    _toastEntry = entry;
    overlay.insert(entry);
  }

  String _currentTabRoute() {
    switch (widget.navigationShell.currentIndex) {
      case 1:
        return '/activity';
      case 2:
        return '/settings';
      case 0:
      default:
        return '/groups';
    }
  }

  void _openNotifications() {
    debugPrint('🔔 NOTIFICATION BELL TAPPED');
    FocusScope.of(context).unfocus();
    if (_isCreatingGroup) {
      _closeCreateGroup();
    }
    setState(() {
      _isNotificationsOpen = true;
      _showNotificationsPanel = true;
    });
    _notifMorphController.animateTo(
      0.0,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeInOutCubic,
    );
    _notifController.animateTo(
      1.0,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
    SystemNavigator.routeInformationUpdated(uri: Uri.parse('/notifications'));
  }

  void _closeNotifications() {
    setState(() {
      _isNotificationsOpen = false;
    });
    _notifMorphController.animateTo(
      1.0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInOutCubic,
    );
    _notifController.animateTo(
      0.0,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeInCubic,
    ).then((_) {
      if (mounted && !_isNotificationsOpen && _notifController.value == 0.0) {
        setState(() {
          _showNotificationsPanel = false;
        });
      }
    });
    SystemNavigator.routeInformationUpdated(uri: Uri.parse(_currentTabRoute()));
  }

  void _onItemTapped(int index) {
    FeedbackService.strongImpact();
    // Auto-close notifications panel with animation if it's open
    if (_isNotificationsOpen) {
      _closeNotifications();
      if (widget.navigationShell.currentIndex == index) {
        return;
      }
      // Small delay to let animation start before switching tabs
      Future.delayed(const Duration(milliseconds: 100), () {
        if (!mounted) return;
        _switchTab(index);
      });
      return;
    }

    if (widget.navigationShell.currentIndex == index) {
      return;
    }

    _switchTab(index);
  }

  void _switchTab(int index) {
    final wasCreatingGroup = _isCreatingGroup;
    final wasSearching = _isSearching;
    if (wasSearching) {
      context.read<GroupsProvider>().clearSearchQuery();
      context.read<ActivityProvider>().clearSearchQuery();
    }
    setState(() {
      _reverse = index < widget.navigationShell.currentIndex;
      _isSearching = false;
      _isCreatingGroup = false;
      
      if (!wasCreatingGroup) {
        _hideFab = (index == 2) || (index == 1 && !_showActivityFilterFab);
      }
    });

    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );

    if (wasCreatingGroup) {
      _rotationStartAngle = math.pi / 4;
      _rotationEndAngle = math.pi / 2;
      _fabRotateController.forward(from: 0.0).then((_) {
        if (mounted && !_isCreatingGroup) {
          setState(() {
            _rotationStartAngle = 0.0;
            _rotationEndAngle = 0.0;
            _fabRotateController.value = 0.0;
          });
        }
      });
      _createGroupController.reverse().then((_) {
        if (mounted && !_isCreatingGroup) {
          setState(() {
            _renderCreateGroup = false;
          });
        }
      });
    }

    if (wasCreatingGroup && (index == 2 || (index == 1 && !_showActivityFilterFab))) {
      _createGroupController.reverse().then((_) {
        if (mounted && (widget.navigationShell.currentIndex == 2 || (widget.navigationShell.currentIndex == 1 && !_showActivityFilterFab))) {
          setState(() {
            _hideFab = true;
          });
        }
      });
    } else if (wasCreatingGroup && index == 0) {
      setState(() {
        _hideFab = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      body: PopScope(
        canPop: !_isNotificationsOpen && !_isCreatingGroup && !_isSearching,
        onPopInvokedWithResult: (didPop, result) {
          if (didPop) return;
          if (_isNotificationsOpen) {
            _closeNotifications();
          } else if (_isCreatingGroup) {
            FeedbackService.lightImpact();
            _closeCreateGroup();
          } else if (_isSearching) {
            FeedbackService.mediumImpact();
            context.read<GroupsProvider>().clearSearchQuery();
            context.read<ActivityProvider>().clearSearchQuery();
            setState(() => _isSearching = false);
          }
        },
        child: LayoutBuilder(
          builder: (context, constraints) {
            return Stack(
              clipBehavior: Clip.none,
              children: [
              // Main content (AppBar + Tab content)
              Positioned.fill(
                key: const ValueKey('main_content_layer'),
                child: NotificationListener<ScrollNotification>(
                  onNotification: (notification) {
                    if (_showActivityFilterFab &&
                        widget.navigationShell.currentIndex == 1 &&
                        !_isNotificationsOpen &&
                        !_isCreatingGroup) {
                      if (notification.metrics.axis == Axis.vertical) {
                        if (notification is UserScrollNotification) {
                          if (notification.direction == ScrollDirection.reverse) {
                            // User scrolls down -> filter button disappears
                            if (!_hideFab) {
                              setState(() => _hideFab = true);
                            }
                          } else if (notification.direction == ScrollDirection.forward) {
                            // User scrolls up -> filter button appears
                            if (_hideFab) {
                              setState(() => _hideFab = false);
                            }
                          }
                        }
                        // Reappear when coming to the top
                        if (notification.metrics.pixels <= 15) {
                          if (_hideFab) {
                            setState(() => _hideFab = false);
                          }
                        }
                      }
                    }
                    return false;
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SafeArea(
                        bottom: false,
                        child: _buildAppBar(constraints),
                      ),
                      Expanded(
                        child: PageTransitionSwitcher(
                          duration: const Duration(milliseconds: 400),
                          reverse: _reverse,
                          transitionBuilder: (
                            Widget child,
                            Animation<double> primaryAnimation,
                            Animation<double> secondaryAnimation,
                          ) {
                            return FadeThroughTransition(
                              animation: primaryAnimation,
                              secondaryAnimation: secondaryAnimation,
                              fillColor: Colors.transparent, // Prevents slight tint color during transitions
                              child: child,
                            );
                          },
                          child: widget.children[widget.navigationShell.currentIndex],
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // 2. Notifications Panel Overlay (True Slide animation from top)
              if (_showNotificationsPanel)
                Positioned.fill(
                  key: const ValueKey('notifications_overlay_layer'),
                  child: AnimatedBuilder(
                    animation: _notifController,
                    builder: (context, child) {
                      if (_notifController.value <= 0.0) return const SizedBox.shrink();
                      final slideOffset = -constraints.maxHeight * (1.0 - _notifController.value);
                      return Stack(
                        clipBehavior: Clip.none,
                        children: [
                          Positioned.fill(
                            child: Transform.translate(
                              offset: Offset(0, slideOffset),
                              child: child,
                            ),
                          ),
                          if (_notifController.value < 1.0) ...[
                            // Subtle bottom separator edge line
                            Positioned(
                              top: constraints.maxHeight + slideOffset - 1,
                              left: 0,
                              right: 0,
                              height: 1,
                              child: IgnorePointer(
                                child: Container(
                                  color: Theme.of(context).brightness == Brightness.dark
                                      ? Colors.white.withValues(alpha: 0.12)
                                      : Colors.black.withValues(alpha: 0.08),
                                ),
                              ),
                            ),
                            // Grey light shadow in both theme colors
                            Positioned(
                              top: constraints.maxHeight + slideOffset,
                              left: 0,
                              right: 0,
                              height: 36,
                              child: IgnorePointer(
                                child: Container(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [
                                        Theme.of(context).brightness == Brightness.dark
                                            ? Colors.grey.shade400.withValues(alpha: 0.32)
                                            : Colors.grey.shade700.withValues(alpha: 0.22),
                                        Colors.transparent,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
                      );
                    },
                    child: GestureDetector(
                      behavior: HitTestBehavior.translucent,
                      onVerticalDragUpdate: (details) {
                        if (constraints.maxHeight <= 0) return;
                        final delta = details.primaryDelta ?? 0;
                        final dragDelta = delta / constraints.maxHeight;
                        final newProgress = (_notifController.value + dragDelta).clamp(0.0, 1.0);
                        _notifController.value = newProgress;
                        if (newProgress < 0.75 && _isNotificationsOpen) {
                          setState(() => _isNotificationsOpen = false);
                          _notifMorphController.animateTo(
                            1.0,
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeInOutCubic,
                          );
                        } else if (newProgress >= 0.75 && !_isNotificationsOpen) {
                          setState(() => _isNotificationsOpen = true);
                          _notifMorphController.animateTo(
                            0.0,
                            duration: const Duration(milliseconds: 280),
                            curve: Curves.easeInOutCubic,
                          );
                        }
                      },
                      onVerticalDragEnd: (details) {
                        final velocity = details.primaryVelocity ?? 0;
                        if (_notifController.value < 0.75 || velocity < -200) {
                          _closeNotifications();
                        } else {
                          _openNotifications();
                        }
                      },
                      onVerticalDragCancel: () {
                        if (_notifController.value < 0.75) {
                          _closeNotifications();
                        } else {
                          _openNotifications();
                        }
                      },
                      child: NotificationsScreen(
                        onClose: _closeNotifications,
                      ),
                    ),
                  ),
                ),

              // 3. Revolutionary Circular Shockwave & Glow Reveal for Create Group
              if (_renderCreateGroup)
                Positioned.fill(
                  key: const ValueKey('create_group_overlay_layer'),
                  child: IgnorePointer(
                    ignoring: !_isCreatingGroup,
                    child: AnimatedBuilder(
                      animation: _createGroupAnimation,
                      builder: (context, child) {
                        final animVal = _createGroupAnimation.value;
                        final fabCenter = Offset(
                          constraints.maxWidth - 44, // 16 margin + 28 radius
                          constraints.maxHeight - 44, // 16 margin + 28 radius
                        );

                        return Stack(
                          clipBehavior: Clip.none,
                          children: [
                            // Glowing electric halo expanding on the perimeter
                            CustomPaint(
                              size: Size(constraints.maxWidth, constraints.maxHeight),
                              painter: _CircularGlowPainter(
                                fraction: animVal,
                                center: fabCenter,
                                glowColor: AppTheme.brandColor,
                              ),
                            ),
                            // Liquid Circular Wave Clipper revealing CreateGroupScreen
                            ClipPath(
                              clipper: _CircularRevealClipper(
                                fraction: animVal,
                                center: fabCenter,
                              ),
                              child: Transform.scale(
                                scale: 0.94 + 0.06 * animVal,
                                alignment: Alignment(
                                  (fabCenter.dx / constraints.maxWidth) * 2 - 1,
                                  (fabCenter.dy / constraints.maxHeight) * 2 - 1,
                                ),
                                child: Container(
                                  color: Theme.of(context).scaffoldBackgroundColor,
                                  child: CreateGroupScreen(
                                    key: _createGroupKey,
                                    onClose: _closeCreateGroup,
                                    onNameValidityChanged: (isValid) {
                                      if (_canSaveGroup != isValid) {
                                        setState(() {
                                          _canSaveGroup = isValid;
                                        });
                                      }
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ),

              // 4. Action Button (FAB) that stays in place at bottom: 16, right: 16
              Positioned(
                key: const ValueKey('main_fab_positioned_layer'),
                right: 16,
                bottom: 16,
                width: 56,
                height: 56,
                child: AnimatedScale(
                  scale: ((_hideFab || (widget.navigationShell.currentIndex == 1 && !_showActivityFilterFab) || widget.navigationShell.currentIndex == 2) &&
                          !_isNotificationsOpen &&
                          !_isCreatingGroup)
                      ? 0.0
                      : 1.0,
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  child: Container(
                    decoration: BoxDecoration(
                      color: AppTheme.brandColor,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.brandColor.withValues(alpha: 0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          if (_isNotificationsOpen) {
                            FeedbackService.mediumImpact();
                            context.read<NotificationsProvider>().markAllAsRead();
                            ScaffoldMessenger.of(context).clearSnackBars();
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: const Text('Notifications marked as read'),
                                behavior: SnackBarBehavior.floating,
                                margin: const EdgeInsets.only(bottom: 24, left: 20, right: 20),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                duration: const Duration(seconds: 2),
                              ),
                            );
                            return;
                          }
                          if (_isCreatingGroup) {
                            FocusScope.of(context).unfocus();
                            if (_canSaveGroup) {
                              _createGroupKey.currentState?.saveGroup();
                            } else {
                              FeedbackService.lightImpact();
                              _closeCreateGroup();
                            }
                            return;
                          }
                          if (widget.navigationShell.currentIndex == 0) {
                            _openCreateGroup();
                          } else if (widget.navigationShell.currentIndex == 1) {
                            if (!_showActivityFilterFab) return;
                            FeedbackService.lightImpact();
                            _showFadeToast('Feature in development');
                          }
                        },
                        child: Center(
                          child: _buildFabIcon(),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          );
        },
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          height: 64, // Exact height for tight framing
          decoration: BoxDecoration(
            color: Theme.of(context).scaffoldBackgroundColor,
            border: Border(
              top: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
            ),
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final tabWidth = constraints.maxWidth / 3;
              final pillWidth =
                  tabWidth * 0.85; // Pill slightly smaller than the tab space

              return Stack(
                children: [
                  // The Sliding Pill Background
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeInOut,
                    left:
                        (widget.navigationShell.currentIndex * tabWidth) + (tabWidth - pillWidth) / 2,
                    top: 6,
                    bottom: 6,
                    width: pillWidth,
                    child: Container(
                      decoration: BoxDecoration(
                        color: AppTheme.brandColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(100),
                        border: Border.all(
                          color: AppTheme.brandColor.withValues(alpha: 0.3),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                  // The Interactive Navigation Items
                  Row(
                    children: [
                      _buildNavItem(
                        0,
                        'Groups',
                        Icons.group_outlined,
                        Icons.group,
                        tabWidth,
                      ),
                      _buildNavItem(
                        1,
                        'Activity',
                        Icons.receipt_long_outlined,
                        Icons.receipt_long,
                        tabWidth,
                      ),
                      _buildNavItem(
                        2,
                        'Settings',
                        Icons.settings_outlined,
                        Icons.settings,
                        tabWidth,
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );

    if (MainScreen.showSplashFromLogin && !_showSplash) {
      _showSplash = true;
      _isSplashFromLogin = true;
    }
    if (MainScreen.showSplashFromUnlock && !_showSplash) {
      _showSplash = true;
      _isSplashFromUnlock = true;
    }

    return Stack(
      children: [
        scaffold,
        if (_showSplash)
          Positioned.fill(
            child: AppLaunchSplashScreen(
              restrictSkipToLogo: _isSplashFromLogin,
              startFromMorphedLogo: _isSplashFromUnlock,
              onStartZoom: () {
                MainScreen.cardEntranceTrigger.value++;
              },
              onZoomComplete: () {
                if (mounted) {
                  setState(() {
                    _showSplash = false;
                    MainScreen.hasFinishedInitialSplash = true;
                    MainScreen.showSplashFromLogin = false;
                    MainScreen.showSplashFromUnlock = false;
                    AppLockService.isUnlockingToSplash = false;
                    _isSplashFromLogin = false;
                    _isSplashFromUnlock = false;
                  });
                  if (AppLockService.isAppLockEnabled() && AppLockService.isLocked) {
                    context.go('/app-lock');
                  }
                }
              },
            ),
          ),
      ],
    );
  }

  Widget _buildFabIcon() {
    final isTick = _isCreatingGroup && _canSaveGroup;
    final targetAct = (widget.navigationShell.currentIndex == 1 &&
            !_isNotificationsOpen &&
            !_isCreatingGroup)
        ? 1.0
        : 0.0;

    return AnimatedBuilder(
      animation: Listenable.merge([_notifMorphController, _fabRotateController]),
      builder: (context, _) {
        final notifVal = _notifMorphController.value;
        final rotateProgress = CurvedAnimation(
          parent: _fabRotateController,
          curve: Curves.easeInOutCubic,
        ).value;

        // Current rotation angle for Create Group (+ <-> X).
        // When not creating group and during notifications, resting angle is always 0.0
        // so the mark as read tick ALWAYS treats + as the upright position without any tilt!
        final currentAngle = (_isCreatingGroup || _fabRotateController.isAnimating)
            ? _rotationStartAngle + (_rotationEndAngle - _rotationStartAngle) * rotateProgress
            : 0.0;

        return TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOutCubic,
          tween: Tween<double>(end: targetAct),
          builder: (context, actVal, _) {
            final baseIcon = Transform.rotate(
              angle: currentAngle,
              child: CustomChecklistIcon(
                size: 24.0,
                color: Colors.white,
                progress: notifVal,
                activityProgress: actVal,
              ),
            );

            return TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 350),
              curve: Curves.easeInOutCubic,
              tween: Tween<double>(end: isTick ? 1.0 : 0.0),
              builder: (context, tickProgress, _) {
                if (tickProgress > 0.001) {
                  return CustomPaint(
                    size: const Size(24.0, 24.0),
                    painter: _MorphXToTickPainter(
                      progress: tickProgress,
                      color: Colors.white,
                    ),
                  );
                }
                return baseIcon;
              },
            );
          },
        );
      },
    );
  }

  Widget _buildNavItem(
    int index,
    String label,
    IconData icon,
    IconData activeIcon,
    double width,
  ) {
    final isSelected = widget.navigationShell.currentIndex == index;
    final color = isSelected ? AppTheme.brandColor : Colors.grey;

    return SizedBox(
      width: width,
      child: Center(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: () => _onItemTapped(index),
            borderRadius: BorderRadius.circular(100),
            splashColor: AppTheme.brandColor.withValues(alpha: 0.1),
            highlightColor: Colors.grey.withValues(alpha: 0.15),
            child: SizedBox(
              width: width * 0.85,
              height: 52, // Exact hitbox height
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(isSelected ? activeIcon : icon, color: color, size: 24),
                  const SizedBox(height: 2),
                  Text(
                    label,
                    style: TextStyle(
                      color: color,
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.w600 : FontWeight.w500,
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

  Widget _buildAppBar(BoxConstraints constraints) {
    Widget title;
    List<Widget> actions;

    switch (widget.navigationShell.currentIndex) {
      case 0:
        final isDark = Theme.of(context).brightness == Brightness.dark;
        title = Row(
          key: const ValueKey('groups_title'),
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            SvgPicture.asset(
              isDark ? 'assets/images/logo-symbol-dark.svg' : 'assets/images/logo-symbol.svg',
              height: 24,
            ),
            const SizedBox(width: 10),
            Text(
              'SplitBugs',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.4,
                color: Theme.of(context).colorScheme.onSurface,
              ),
            ),
          ],
        );
        actions = [
          _buildActionIcon(Icons.search, onPressed: () { setState(() => _isSearching = true); }),
          const SizedBox(width: 6),
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: _openNotifications,
            onVerticalDragStart: (details) {
              if (_isCreatingGroup || _isSearching) return;
              setState(() {
                _showNotificationsPanel = true;
              });
            },
            onVerticalDragUpdate: (details) {
              if (_isCreatingGroup || _isSearching) return;
              if (constraints.maxHeight <= 0) return;
              // Bottom of panel directly tracks user finger with zero gap
              final fingerY = details.globalPosition.dy;
              final progress = (fingerY / constraints.maxHeight).clamp(0.0, 1.0);
              _notifController.value = progress;
              if (progress >= 0.20 && !_isNotificationsOpen) {
                setState(() => _isNotificationsOpen = true);
                _notifMorphController.animateTo(
                  0.0,
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeInOutCubic,
                );
              } else if (progress < 0.20 && _isNotificationsOpen) {
                setState(() => _isNotificationsOpen = false);
                _notifMorphController.animateTo(
                  1.0,
                  duration: const Duration(milliseconds: 280),
                  curve: Curves.easeInOutCubic,
                );
              }
            },
            onVerticalDragEnd: (details) {
              if (_isCreatingGroup || _isSearching) return;
              final velocity = details.primaryVelocity ?? 0;
              // If dragged down past 20% or flung downward, pull panel open; else close
              if (_notifController.value >= 0.20 || velocity > 200) {
                _openNotifications();
              } else {
                _closeNotifications();
              }
            },
            onVerticalDragCancel: () {
              if (_isCreatingGroup || _isSearching) return;
              if (_notifController.value >= 0.20) {
                _openNotifications();
              } else {
                _closeNotifications();
              }
            },
            child: Container(
              height: 56,
              padding: const EdgeInsets.only(left: 6, right: 24),
              alignment: Alignment.center,
              child: Consumer<NotificationsProvider>(
                builder: (context, notifProvider, _) {
                  final unread = notifProvider.unreadCount;
                  return Stack(
                    clipBehavior: Clip.none,
                    children: [
                      _buildActionIcon(
                        Icons.notifications_none,
                        onPressed: _openNotifications,
                      ),
                      if (unread > 0)
                        Positioned(
                          right: 4,
                          top: 4,
                          child: IgnorePointer(
                            child: Container(
                              width: 9,
                              height: 9,
                              decoration: BoxDecoration(
                                color: AppTheme.brandColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Theme.of(context).scaffoldBackgroundColor,
                                  width: 1.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
          ),
        ];
        break;
      case 1:
        title = const Text('Activity', key: ValueKey('activity_title'), style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700));
        actions = [
          _buildActionIcon(Icons.search, onPressed: () { setState(() => _isSearching = true); }),
        ];
        break;
      case 2:
      default:
        title = const Text('Account Settings', key: ValueKey('settings_title'), style: TextStyle(fontSize: 24, fontWeight: FontWeight.w700));
        actions = [];
        break;
    }

    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 56.0, // Standard AppBar height
            child: PageTransitionSwitcher(
              duration: const Duration(milliseconds: 350),
              reverse: _reverse,
              transitionBuilder: (child, primary, secondary) {
                return SharedAxisTransition(
                  animation: primary,
                  secondaryAnimation: secondary,
                  transitionType: SharedAxisTransitionType.horizontal,
                  fillColor: Colors.transparent,
                  child: child,
                );
              },
              layoutBuilder: (List<Widget> entries) {
                return Stack(
                  alignment: Alignment.centerLeft,
                  children: entries,
                );
              },
              child: _isSearching
                  ? Padding(
                      key: const ValueKey('searchBar'),
                      padding: const EdgeInsets.only(left: 16, right: 16),
                      child: AnimatedSearchBar(
                        initialQuery: widget.navigationShell.currentIndex == 0
                            ? context.read<GroupsProvider>().searchQuery
                            : context.read<ActivityProvider>().searchQuery,
                        onChanged: (query) {
                          if (widget.navigationShell.currentIndex == 0) {
                            context.read<GroupsProvider>().setSearchQuery(query);
                          } else if (widget.navigationShell.currentIndex == 1) {
                            context.read<ActivityProvider>().setSearchQuery(query);
                          }
                        },
                        onSubmitted: (query) {
                          if (widget.navigationShell.currentIndex == 0) {
                            context.read<GroupsProvider>().setSearchQuery(query);
                          } else if (widget.navigationShell.currentIndex == 1) {
                            context.read<ActivityProvider>().setSearchQuery(query);
                          }
                        },
                        onCancel: () {
                          if (widget.navigationShell.currentIndex == 0) {
                            context.read<GroupsProvider>().clearSearchQuery();
                          } else if (widget.navigationShell.currentIndex == 1) {
                            context.read<ActivityProvider>().clearSearchQuery();
                          }
                          setState(() => _isSearching = false);
                        },
                      ),
                    )
                  : Padding(
                      key: ValueKey('normalAppBar_${widget.navigationShell.currentIndex}_main'),
                      padding: EdgeInsets.only(
                        left: 24,
                        right: widget.navigationShell.currentIndex == 0 ? 0 : 24,
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: title,
                            ),
                          ),
                          ...actions,
                        ],
                      ),
                    ),
            ),
          ),
          Container(
            color: Theme.of(context).dividerColor,
            height: 1.0,
          ),
        ],
      ),
    );
  }

  Widget _buildActionIcon(IconData icon, {VoidCallback? onPressed}) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Theme.of(context).dividerColor, width: 1),
      ),
      child: IconButton(
        icon: Icon(icon, color: Theme.of(context).colorScheme.onSurface, size: 24),
        onPressed: () {
          FeedbackService.lightImpact();
          onPressed?.call();
        },
        splashRadius: 22,
      ),
    );
  }
}

class _AndroidToast extends StatefulWidget {
  final String message;
  final VoidCallback onDismissed;

  const _AndroidToast({
    required this.message,
    required this.onDismissed,
  });

  @override
  State<_AndroidToast> createState() => _AndroidToastState();
}

class _AndroidToastState extends State<_AndroidToast>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );

    _controller.forward();

    // Hold for 2 seconds, then smoothly fade out
    Future.delayed(const Duration(milliseconds: 2000), () {
      if (mounted) {
        _controller.reverse().then((_) {
          if (mounted) {
            widget.onDismissed();
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Positioned(
      bottom: bottomInset + 84,
      left: 24,
      right: 24,
      child: IgnorePointer(
        ignoring: true,
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: Center(
            child: Material(
              color: Colors.transparent,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E2E6),
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Text(
                  widget.message,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFF1C1B1F),
                    fontSize: 13.5,
                    fontWeight: FontWeight.w500,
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

class _CircularRevealClipper extends CustomClipper<Path> {
  final double fraction;
  final Offset center;

  _CircularRevealClipper({required this.fraction, required this.center});

  @override
  Path getClip(Size size) {
    if (fraction <= 0.0) return Path();
    if (fraction >= 1.0) {
      return Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    }

    final dx = center.dx;
    final dy = center.dy;
    final maxRadius = math.sqrt(
      math.max(dx * dx, (size.width - dx) * (size.width - dx)) +
      math.max(dy * dy, (size.height - dy) * (size.height - dy)),
    );

    final currentRadius = 28.0 + (maxRadius - 28.0) * fraction;

    return Path()
      ..addOval(Rect.fromCircle(center: center, radius: currentRadius));
  }

  @override
  bool shouldReclip(_CircularRevealClipper oldClipper) {
    return oldClipper.fraction != fraction || oldClipper.center != center;
  }
}

class _CircularGlowPainter extends CustomPainter {
  final double fraction;
  final Offset center;
  final Color glowColor;

  _CircularGlowPainter({
    required this.fraction,
    required this.center,
    required this.glowColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (fraction <= 0.02 || fraction >= 0.98) return;

    final dx = center.dx;
    final dy = center.dy;
    final maxRadius = math.sqrt(
      math.max(dx * dx, (size.width - dx) * (size.width - dx)) +
      math.max(dy * dy, (size.height - dy) * (size.height - dy)),
    );

    final currentRadius = 28.0 + (maxRadius - 28.0) * fraction;
    final opacity = ((1.0 - fraction) * 0.55).clamp(0.0, 1.0);

    final paint = Paint()
      ..color = glowColor.withValues(alpha: opacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.0 * (1.0 - fraction * 0.4)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);

    canvas.drawCircle(center, currentRadius, paint);
  }

  @override
  bool shouldRepaint(_CircularGlowPainter oldDelegate) {
    return oldDelegate.fraction != fraction;
  }
}

class _MorphXToTickPainter extends CustomPainter {
  final double progress; // 0.0 = 'X', 1.0 = '✓' (Tick)
  final Color color;

  _MorphXToTickPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / 24.0;
    double lerp(double a, double b) => a + (b - a) * progress;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0 * scale
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    // Stroke 1: Top-Left to Bottom-Right in 'X' -> morphs to Left short leg of '✓'
    // At t=0 ('X'): (7.05, 7.05) -> (16.95, 16.95)
    // At t=1 ('✓'): (5.50, 12.00) -> (10.00, 16.50)
    final start1 = Offset(lerp(7.05, 5.50), lerp(7.05, 12.00)) * scale;
    final end1 = Offset(lerp(16.95, 10.00), lerp(16.95, 16.50)) * scale;

    // Stroke 2: Bottom-Left to Top-Right in 'X' -> morphs to Right long leg of '✓'
    // At t=0 ('X'): (7.05, 16.95) -> (16.95, 7.05)
    // At t=1 ('✓'): (10.00, 16.50) -> (19.00, 7.50)
    final start2 = Offset(lerp(7.05, 10.00), lerp(16.95, 16.50)) * scale;
    final end2 = Offset(lerp(16.95, 19.00), lerp(7.05, 7.50)) * scale;

    if (progress >= 0.98) {
      final path = Path()
        ..moveTo(start1.dx, start1.dy)
        ..lineTo(end1.dx, end1.dy)
        ..lineTo(end2.dx, end2.dy);
      canvas.drawPath(path, paint);
    } else {
      canvas.drawLine(start1, end1, paint);
      canvas.drawLine(start2, end2, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _MorphXToTickPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}


