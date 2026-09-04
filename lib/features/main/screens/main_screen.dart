import 'package:flutter/material.dart';
import 'package:animations/animations.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/features/activity/screens/activity_screen.dart';
import 'package:splitsbug_app/features/groups/screens/groups_screen.dart';
import 'package:splitsbug_app/features/settings/screens/settings_screen.dart';
import 'package:splitsbug_app/features/groups/screens/create_group_screen.dart';
import 'package:splitsbug_app/core/widgets/custom_checklist_icon.dart';
import 'package:splitsbug_app/core/widgets/search_bar_widget.dart';

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});

  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _currentIndex = 0;
  bool _reverse = false;
  bool _isSearching = false;
  bool _isCreatingGroup = false;
  bool _hideFab = false;
  List<String> _settingsSubPages = [];

  late final List<Widget> _screens;

  @override
  void initState() {
    super.initState();
    _screens = [
      const GroupsScreen(key: ValueKey('Groups')),
      const ActivityScreen(key: ValueKey('Activity')),
      SettingsScreen(
        key: const ValueKey('Settings'),
        onOpenSubPage: (pageName) {
          setState(() {
            _reverse = false;
            _settingsSubPages.add(pageName);
          });
        },
      ),
    ];
  }

  void _onItemTapped(int index) {
    if (_currentIndex == index) {
      // If tapping the settings tab while in a sub-page, pop it
      if (index == 2 && _settingsSubPages.isNotEmpty) {
        setState(() {
          _reverse = true;
          _settingsSubPages.clear();
        });
      }
      return;
    }
    final wasCreatingGroup = _isCreatingGroup;
    setState(() {
      _reverse = index < _currentIndex;
      _currentIndex = index;
      _isSearching = false;
      _isCreatingGroup = false; // Always close create group on tab switch
      
      if (!wasCreatingGroup) {
        _hideFab = (index == 2);
      }
    });

    if (wasCreatingGroup && index == 2) {
      Future.delayed(const Duration(milliseconds: 550), () {
        if (mounted && _currentIndex == 2) {
          setState(() {
            _hideFab = true;
          });
        }
      });
    } else if (wasCreatingGroup && index != 2) {
      setState(() {
        _hideFab = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: _buildAppBar(),
      body: LayoutBuilder(
        builder: (context, constraints) {
          return Stack(
            children: [
              // 1. Underlying Page with Transition
              Positioned.fill(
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
                child: _currentIndex == 2 && _settingsSubPages.isNotEmpty
                    ? SettingsSubScreen(
                        key: ValueKey('SettingsSub_${_settingsSubPages.last}'),
                        title: _settingsSubPages.last,
                        onOpenSubPage: (pageName) {
                          setState(() {
                            _reverse = false;
                            _settingsSubPages.add(pageName);
                          });
                        },
                        onCloseSubPage: () {
                          setState(() {
                            _reverse = true;
                            _settingsSubPages.removeLast();
                          });
                        },
                      )
                    : _screens[_currentIndex], // The key is handled within _screens list
                ),
              ),

              // 2. White background block during morph
              if (_isCreatingGroup)
                Positioned.fill(
                  child: Container(color: Colors.white), // Ensures background is solid during morph
                ),

              // 3. Morphing FAB -> Screen
              AnimatedPositioned(
                duration: const Duration(milliseconds: 550),
                curve: Curves.easeInOutCubic,
                right: _isCreatingGroup ? 0 : 16,
                bottom: _isCreatingGroup ? 0 : 16,
                width: _isCreatingGroup ? constraints.maxWidth : 56,
                height: _isCreatingGroup ? constraints.maxHeight : 56,
                child: AnimatedScale(
                  scale: _hideFab ? 0.0 : 1.0,
                  duration: const Duration(milliseconds: 250),
                  curve: Curves.easeInOut,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 550),
                    curve: Curves.easeInOutCubic,
                    decoration: BoxDecoration(
                              color: _isCreatingGroup ? Colors.white : Theme.of(context).primaryColor,
                              borderRadius: BorderRadius.circular(_isCreatingGroup ? 0 : 16),
                              boxShadow: _isCreatingGroup
                                  ? []
                                  : [
                                      BoxShadow(
                                        color: Theme.of(context).primaryColor.withValues(alpha: 0.4),
                                        blurRadius: 12,
                                        offset: const Offset(0, 4),
                                      )
                                    ],
                            ),
                            clipBehavior: Clip.antiAlias,
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 250),
                              child: _isCreatingGroup
                                  ? CreateGroupScreen(
                                      onClose: () {
                                        setState(() {
                                          _isCreatingGroup = false;
                                        });
                                      },
                                    )
                                  : Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        onTap: () {
                                          if (_currentIndex == 0) {
                                            setState(() {
                                              _isCreatingGroup = true;
                                            });
                                          }
                                        },
                                        child: Center(
                                          child: AnimatedOpacity(
                                            opacity: _currentIndex == 2 ? 0.0 : 1.0,
                                            duration: const Duration(milliseconds: 200),
                                            child: TweenAnimationBuilder<double>(
                                              duration: const Duration(milliseconds: 350),
                                              curve: Curves.easeInOutBack,
                                              tween: Tween<double>(
                                                begin: _currentIndex == 0 ? 1.0 : 0.0,
                                                end: _currentIndex == 0 ? 1.0 : 0.0,
                                              ),
                                              builder: (context, value, child) {
                                                return CustomChecklistIcon(
                                                  size: 24.0,
                                                  color: Colors.white,
                                                  progress: value,
                                                );
                                              },
                                            ),
                                          ),
                                        ),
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
                        (_currentIndex * tabWidth) + (tabWidth - pillWidth) / 2,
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
  }

  Widget _buildNavItem(
    int index,
    String label,
    IconData icon,
    IconData activeIcon,
    double width,
  ) {
    final isSelected = _currentIndex == index;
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

  PreferredSizeWidget _buildAppBar() {
    Widget title;
    List<Widget> actions;

    switch (_currentIndex) {
      case 0:
        title = SvgPicture.asset('assets/images/logo-symbol.svg', height: 22, key: const ValueKey('groups_title'));
        actions = [
          _buildActionIcon(Icons.search, onPressed: () { setState(() => _isSearching = true); }),
          const SizedBox(width: 12),
          _buildActionIcon(Icons.notifications_none),
        ];
        break;
      case 1:
        title = const Text('Activity', key: ValueKey('activity_title'), style: TextStyle(color: Color(0xFF1F1F1F), fontSize: 24, fontWeight: FontWeight.w700));
        actions = [
          _buildActionIcon(Icons.search, onPressed: () { setState(() => _isSearching = true); }),
        ];
        break;
      case 2:
      default:
        if (_settingsSubPages.isNotEmpty) {
          title = Row(
            key: ValueKey('subpage_title_${_settingsSubPages.last}'),
            children: [
              Container(
                margin: const EdgeInsets.only(right: 4),
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.05),
                  shape: BoxShape.circle,
                ),
                child: IconButton(
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.arrow_back, color: Color(0xFF1F1F1F), size: 24),
                  onPressed: () {
                    setState(() {
                      _reverse = true;
                      _settingsSubPages.removeLast();
                    });
                  },
                ),
              ),
              const SizedBox(width: 12),
              Text(
                _settingsSubPages.last,
                style: const TextStyle(
                  color: Color(0xFF1F1F1F),
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          );
          actions = [];
        } else {
          title = const Text('Account Settings', key: ValueKey('settings_title'), style: TextStyle(color: Color(0xFF1F1F1F), fontSize: 24, fontWeight: FontWeight.w700));
          actions = [];
        }
        break;
    }

    return AppBar(
      automaticallyImplyLeading: false, // Prevents default back button spacing issues
      centerTitle: false,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      elevation: 0,
      titleSpacing: 0, // We handle all padding internally for flawless animation
      title: PageTransitionSwitcher(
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
                  onCancel: () {
                    setState(() => _isSearching = false);
                  },
                ),
              )
            : Padding(
                key: ValueKey('normalAppBar_${_currentIndex}_${_settingsSubPages.isNotEmpty ? _settingsSubPages.last : "main"}'),
                padding: const EdgeInsets.only(left: 24, right: 24),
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
      actions: const [], // We moved actions into the title Row for unified, full-width animation
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1.0),
        child: Container(
          color: Colors.grey.withValues(alpha: 0.2),
          height: 1.0,
        ),
      ),
    );
  }

  Widget _buildActionIcon(IconData icon, {VoidCallback? onPressed}) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: Colors.grey.withValues(alpha: 0.3), width: 1),
      ),
      child: IconButton(
        icon: Icon(icon, color: const Color(0xFF1F1F1F), size: 24),
        onPressed: onPressed ?? () {},
        splashRadius: 22,
      ),
    );
  }
}
