import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/core/router/route_observers.dart';
export 'package:splitsbug_app/core/router/route_observers.dart';
import 'package:splitsbug_app/features/auth/screens/welcome_screen.dart';
import 'package:splitsbug_app/features/auth/screens/login_screen.dart';
import 'package:splitsbug_app/features/auth/screens/signup_screen.dart';
import 'package:splitsbug_app/features/auth/screens/app_lock_screen.dart';
import 'package:splitsbug_app/features/main/screens/main_screen.dart';
import 'package:animations/animations.dart';
import 'package:splitsbug_app/features/settings/screens/edit_profile_screen.dart';
import 'package:splitsbug_app/features/settings/screens/notifications_settings_screen.dart';
import 'package:splitsbug_app/features/settings/screens/security_settings_screen.dart';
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
    transitionDuration: const Duration(milliseconds: 320),
    reverseTransitionDuration: const Duration(milliseconds: 280),
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final forwardCurved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );
      final secondaryCurved = CurvedAnimation(
        parent: secondaryAnimation,
        curve: Curves.easeOutCubic,
        reverseCurve: Curves.easeInCubic,
      );

      return SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(1.0, 0.0),
          end: Offset.zero,
        ).animate(forwardCurved),
        child: SlideTransition(
          position: Tween<Offset>(
            begin: Offset.zero,
            end: const Offset(-0.25, 0.0),
          ).animate(secondaryCurved),
          child: FadeTransition(
            opacity: forwardCurved,
            child: child,
          ),
        ),
      );
    },
  );
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();

final appRouter = GoRouter(
  navigatorKey: _rootNavigatorKey,
  observers: [authRouteObserver],
  initialLocation: '/welcome',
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
      builder: (context, state, navigationShell) {
        return navigationShell;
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
                  pageBuilder: (context, state) => buildSharedAxisTransitionPage(
                    context: context,
                    state: state,
                    child: const EditProfileScreen(),
                  ),
                ),
                GoRoute(
                  path: 'notifications',
                  parentNavigatorKey: _rootNavigatorKey,
                  pageBuilder: (context, state) => buildSharedAxisTransitionPage(
                    context: context,
                    state: state,
                    child: const NotificationSettingsScreen(),
                  ),
                ),
                GoRoute(
                  path: 'security',
                  parentNavigatorKey: _rootNavigatorKey,
                  pageBuilder: (context, state) => buildSharedAxisTransitionPage(
                    context: context,
                    state: state,
                    child: const SecuritySettingsScreen(),
                  ),
                  routes: [
                    GoRoute(
                      path: 'export-data',
                      parentNavigatorKey: _rootNavigatorKey,
                      pageBuilder: (context, state) => buildSharedAxisTransitionPage(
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
                  pageBuilder: (context, state) => buildSharedAxisTransitionPage(
                    context: context,
                    state: state,
                    child: const AppearanceSettingsScreen(),
                  ),
                ),
                GoRoute(
                  path: 'contact-support',
                  parentNavigatorKey: _rootNavigatorKey,
                  pageBuilder: (context, state) => buildSharedAxisTransitionPage(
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
        final animateLogo = state.extra == true;
        return buildAuthTransitionPage(
          context: context,
          state: state,
          child: SignupScreen(animateLogo: animateLogo),
        );
      },
    ),

    GoRoute(
      path: '/app-lock',
      name: 'app_lock',
      pageBuilder: (context, state) => buildPageWithDefaultTransition(
        context: context,
        state: state,
        child: const AppLockScreen(),
      ),
    ),
  ],
);
