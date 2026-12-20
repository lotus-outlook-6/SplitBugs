import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/core/router/route_observers.dart';
export 'package:splitsbug_app/core/router/route_observers.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/services/app_lock_service.dart';
import 'package:splitsbug_app/features/auth/screens/welcome_screen.dart';
import 'package:splitsbug_app/features/auth/screens/login_screen.dart';
import 'package:splitsbug_app/features/auth/screens/signup_screen.dart';
import 'package:splitsbug_app/features/auth/screens/app_lock_screen.dart';
import 'package:splitsbug_app/features/main/screens/main_screen.dart';
import 'package:animations/animations.dart';
import 'package:splitsbug_app/features/settings/screens/edit_profile_screen.dart';
import 'package:splitsbug_app/features/settings/screens/notifications_settings_screen.dart';
import 'package:splitsbug_app/features/settings/screens/security_settings_screen.dart';
import 'package:splitsbug_app/features/settings/screens/passcode_lock_screen.dart';
import 'package:splitsbug_app/features/settings/screens/export_data_screen.dart';
import 'package:splitsbug_app/features/settings/screens/appearance_settings_screen.dart';
import 'package:splitsbug_app/features/settings/screens/contact_support_screen.dart';
import 'package:splitsbug_app/features/activity/screens/activity_screen.dart';
import 'package:splitsbug_app/features/groups/screens/groups_screen.dart';
import 'package:splitsbug_app/features/groups/screens/group_details_screen.dart';
import 'package:splitsbug_app/features/groups/screens/group_settings_screen.dart';
import 'package:splitsbug_app/features/groups/screens/create_group_screen.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/features/settings/screens/settings_screen.dart';
import 'package:splitsbug_app/features/notifications/screens/notifications_screen.dart';

CustomTransitionPage buildPageWithDefaultTransition<T>({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 600),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return FadeTransition(opacity: animation, child: child);
    },
  );
}

CustomTransitionPage buildSharedAxisTransitionPage<T>({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 400),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      return SharedAxisTransition(
        animation: animation,
        secondaryAnimation: secondaryAnimation,
        transitionType: SharedAxisTransitionType.horizontal,
        child: child,
      );
    },
  );
}

CustomTransitionPage buildAuthTransitionPage<T>({
  required BuildContext context,
  required GoRouterState state,
  required Widget child,
}) {
  return CustomTransitionPage<T>(
    key: state.pageKey,
    child: child,
    transitionDuration: const Duration(milliseconds: 620),
    reverseTransitionDuration: const Duration(milliseconds: 540),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      // Soft, luxurious ease curve (gentle, silky glide with a feather-soft cushioned landing)
      const softCurve = Cubic(0.25, 0.1, 0.25, 1.0);
      final primaryCurve = CurvedAnimation(
        parent: animation,
        curve: softCurve,
        reverseCurve: softCurve,
      );
      final secondaryCurve = CurvedAnimation(
        parent: secondaryAnimation,
        curve: softCurve,
        reverseCurve: softCurve,
      );

      // Primary slide: Incoming screen slides in from right (1.0 -> 0.0), slides out to right on reverse
      final inSlide = Tween<Offset>(
        begin: const Offset(1.0, 0.0),
        end: Offset.zero,
      ).animate(primaryCurve);

      // Secondary slide: Current screen gently drifts left (-0.25) into the background with calm parallax
      final outSlide = Tween<Offset>(
        begin: Offset.zero,
        end: const Offset(-0.25, 0.0),
      ).animate(secondaryCurve);

      return SlideTransition(
        position: outSlide,
        child: AnimatedBuilder(
          animation: secondaryCurve,
          builder: (context, staticChild) {
            final dimVal = secondaryCurve.value;
            return Stack(
              children: [
                staticChild!,
                if (dimVal > 0.001)
                  Positioned.fill(
                    child: IgnorePointer(
                      child: ColoredBox(
                        color: Colors.black.withValues(alpha: 0.10 * dimVal),
                      ),
                    ),
                  ),
              ],
            );
          },
          child: SlideTransition(
            position: inSlide,
            child: DecoratedBox(
              decoration: BoxDecoration(
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 32,
                    spreadRadius: 0,
                    offset: const Offset(-5, 0),
                  ),
                ],
              ),
              child: child,
            ),
          ),
        ),
      );
    },
  );
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();

/// Immediately locks the app, dismisses any open dialogs/sheets/imperative
/// routes across the navigator stack, and pins navigation onto `/app-lock`.
void enforceAppLockRoute() {
  if (!(StorageService.getBool('is_logged_in') ?? false)) return;
  if (!AppLockService.isAppLockEnabled()) return;
  AppLockService.lock();
  final navState = _rootNavigatorKey.currentState;
  if (navState != null) {
    navState.popUntil((route) => route.isFirst);
  }
  if (appRouter.routeInformationProvider.value.uri.path != '/app-lock') {
    appRouter.go('/app-lock');
  }
}

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  observers: [authRouteObserver],
  initialLocation: (StorageService.getBool('is_logged_in') ?? false)
      ? ((AppLockService.isAppLockEnabled() && AppLockService.isLocked)
          ? '/app-lock'
          : '/groups')
      : '/welcome',
  redirect: (context, state) {
    final isLoggedIn = StorageService.getBool('is_logged_in') ?? false;
    final loc = state.matchedLocation;
    final isAuthRoute = loc == '/welcome' || loc == '/login' || loc == '/signup';

    // If logged in and trying to access an auth screen, take directly to /groups
    if (isLoggedIn && isAuthRoute) {
      return '/groups';
    }

    // If not logged in and trying to access internal screens (except /app-lock), take to /welcome
    if (!isLoggedIn && !isAuthRoute && loc != '/app-lock') {
      return '/welcome';
    }

    // App Lock Enforcement: If logged in, lock is enabled and app is locked, go straight to /app-lock
    if (isLoggedIn && AppLockService.isAppLockEnabled() && AppLockService.isLocked) {
      if (loc != '/app-lock') {
        return '/app-lock';
      }
    }

    // If logged in and unlocked (or lock disabled), avoid staying on /app-lock
    if (isLoggedIn && (!AppLockService.isAppLockEnabled() || !AppLockService.isLocked) && loc == '/app-lock') {
      return '/groups';
    }

    return null;
  },
  routes: [
    GoRoute(
      path: '/welcome',
      name: 'welcome',
      pageBuilder: (context, state) => buildAuthTransitionPage(
        context: context,
        state: state,
        child: const WelcomeScreen(),
      ),
    ),
    GoRoute(
      path: '/notifications',
      name: 'notifications',
      parentNavigatorKey: _rootNavigatorKey,
      pageBuilder: (context, state) => buildPageWithDefaultTransition(
        context: context,
        state: state,
        child: Scaffold(
          body: NotificationsScreen(
            onClose: () {
              if (context.canPop()) {
                context.pop();
              } else {
                context.go('/groups');
              }
            },
          ),
        ),
      ),
    ),
    StatefulShellRoute(
      navigatorContainerBuilder: (context, navigationShell, children) {
        return MainScreen(
          navigationShell: navigationShell,
          children: children,
        );
      },
      pageBuilder: (context, state, navigationShell) {
        return NoTransitionPage<void>(
          key: state.pageKey,
          name: state.name ?? state.path,
          arguments: <String, String>{...state.pathParameters, ...state.uri.queryParameters},
          restorationId: state.pageKey.value,
          child: Builder(
            builder: (BuildContext context) => navigationShell,
          ),
        );
      },
      branches: [
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/groups',
              name: 'groups',
              builder: (context, state) => const GroupsScreen(key: ValueKey('Groups')),
              routes: [
                GoRoute(
                  path: 'create',
                  parentNavigatorKey: _rootNavigatorKey,
                  pageBuilder: (context, state) => buildPageWithDefaultTransition(
                    context: context,
                    state: state,
                    child: CreateGroupScreen(
                      onClose: () => context.pop(),
                    ),
                  ),
                ),
                GoRoute(
                  path: ':id',
                  parentNavigatorKey: _rootNavigatorKey,
                  pageBuilder: (context, state) => buildSharedAxisTransitionPage(
                    context: context,
                    state: state,
                    child: GroupDetailsScreen(
                      groupId: state.pathParameters['id']!,
                      initialExpenseId: state.uri.queryParameters['expenseId'],
                      openSettleUp: state.uri.queryParameters['settleUp'] == 'true',
                      openComments: state.uri.queryParameters['comments'] == 'true',
                    ),
                  ),
                  routes: [
                    GoRoute(
                      path: 'settings',
                      parentNavigatorKey: _rootNavigatorKey,
                      pageBuilder: (context, state) => buildSharedAxisTransitionPage(
                        context: context,
                        state: state,
                        child: GroupSettingsScreen(
                          groupId: state.pathParameters['id']!,
                        ),
                      ),
                      routes: [
                        GoRoute(
                          path: 'edit',
                          parentNavigatorKey: _rootNavigatorKey,
                          pageBuilder: (context, state) {
                            final groupId = state.pathParameters['id']!;
                            return buildSharedAxisTransitionPage(
                              context: context,
                              state: state,
                              child: Builder(
                                builder: (context) {
                                  final groupsProvider = Provider.of<GroupsProvider>(context, listen: false);
                                  final group = groupsProvider.groups.cast<GroupModel?>().firstWhere(
                                        (g) => g?.id == groupId,
                                        orElse: () => null,
                                      );
                                  return CreateGroupScreen(
                                    existingGroup: group,
                                    onClose: () => context.pop(),
                                  );
                                },
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    GoRoute(
                      path: 'edit',
                      parentNavigatorKey: _rootNavigatorKey,
                      pageBuilder: (context, state) {
                        final groupId = state.pathParameters['id']!;
                        return buildSharedAxisTransitionPage(
                          context: context,
                          state: state,
                          child: Builder(
                            builder: (context) {
                              final groupsProvider = Provider.of<GroupsProvider>(context, listen: false);
                              final group = groupsProvider.groups.cast<GroupModel?>().firstWhere(
                                    (g) => g?.id == groupId,
                                    orElse: () => null,
                                  );
                              return CreateGroupScreen(
                                existingGroup: group,
                                onClose: () => context.pop(),
                              );
                            },
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/activity',
              name: 'activity',
              builder: (context, state) => const ActivityScreen(key: ValueKey('Activity')),
            ),
          ],
        ),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/settings',
              name: 'settings',
              builder: (context, state) => const SettingsScreen(key: ValueKey('Settings')),
              routes: [
                GoRoute(
                  path: 'edit-profile',
                  parentNavigatorKey: _rootNavigatorKey,
                  pageBuilder: (context, state) => buildAuthTransitionPage(
                    context: context,
                    state: state,
                    child: const EditProfileScreen(),
                  ),
                ),
                GoRoute(
                  path: 'notifications',
                  parentNavigatorKey: _rootNavigatorKey,
                  pageBuilder: (context, state) => buildAuthTransitionPage(
                    context: context,
                    state: state,
                    child: const NotificationSettingsScreen(),
                  ),
                ),
                GoRoute(
                  path: 'security',
                  parentNavigatorKey: _rootNavigatorKey,
                  pageBuilder: (context, state) => buildAuthTransitionPage(
                    context: context,
                    state: state,
                    child: const SecuritySettingsScreen(),
                  ),
                  routes: [
                    GoRoute(
                      path: 'passcode-lock',
                      parentNavigatorKey: _rootNavigatorKey,
                      pageBuilder: (context, state) => buildAuthTransitionPage(
                        context: context,
                        state: state,
                        child: const PasscodeLockScreen(),
                      ),
                    ),
                    GoRoute(
                      path: 'export-data',
                      parentNavigatorKey: _rootNavigatorKey,
                      pageBuilder: (context, state) => buildAuthTransitionPage(
                        context: context,
                        state: state,
                        child: const ExportDataScreen(),
                      ),
                    ),
                  ],
                ),
                GoRoute(
                  path: 'appearance',
                  parentNavigatorKey: _rootNavigatorKey,
                  pageBuilder: (context, state) => buildAuthTransitionPage(
                    context: context,
                    state: state,
                    child: const AppearanceSettingsScreen(),
                  ),
                ),
                GoRoute(
                  path: 'contact-support',
                  parentNavigatorKey: _rootNavigatorKey,
                  pageBuilder: (context, state) => buildAuthTransitionPage(
                    context: context,
                    state: state,
                    child: const ContactSupportScreen(),
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    ),
    GoRoute(
      path: '/login',
      name: 'login',
      pageBuilder: (context, state) {
        bool animateLogo = false;
        String? email;
        if (state.extra is bool) {
          animateLogo = state.extra as bool;
        } else if (state.extra is Map<String, dynamic>) {
          final map = state.extra as Map<String, dynamic>;
          email = map['email'] as String?;
        }
        return buildAuthTransitionPage(
          context: context,
          state: state,
          child: LoginScreen(animateLogo: animateLogo, prefilledEmail: email),
        );
      },
    ),
    GoRoute(
      path: '/signup',
      name: 'signup',
      pageBuilder: (context, state) {
        bool animateLogo = false;
        bool fromLogin = true;
        if (state.extra is bool) {
          animateLogo = state.extra as bool;
        } else if (state.extra is Map<String, dynamic>) {
          final map = state.extra as Map<String, dynamic>;
          animateLogo = map['animateLogo'] == true;
          fromLogin = map['fromLogin'] ?? true;
        }
        return buildAuthTransitionPage(
          context: context,
          state: state,
          child: SignupScreen(animateLogo: animateLogo, fromLogin: fromLogin),
        );
      },
    ),

    GoRoute(
      path: '/app-lock',
      name: 'app_lock',
      pageBuilder: (context, state) => NoTransitionPage(
        key: state.pageKey,
        child: const AppLockScreen(),
      ),
    ),
  ],
);
