import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/features/auth/screens/welcome_screen.dart';
import 'package:splitsbug_app/features/auth/screens/login_screen.dart';
import 'package:splitsbug_app/features/auth/screens/signup_screen.dart';
import 'package:splitsbug_app/features/auth/screens/app_lock_screen.dart';
import 'package:splitsbug_app/features/main/screens/main_screen.dart';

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

final appRouter = GoRouter(
  initialLocation: '/welcome',
  routes: [
    GoRoute(
      path: '/welcome',
      name: 'welcome',
      pageBuilder: (context, state) => buildPageWithDefaultTransition(
        context: context,
        state: state,
        child: const WelcomeScreen(),
      ),
    ),
    GoRoute(
      path: '/login',
      name: 'login',
      pageBuilder: (context, state) {
        final animateLogo = state.extra == true;
        return buildPageWithDefaultTransition(
          context: context,
          state: state,
          child: LoginScreen(animateLogo: animateLogo),
        );
      },
    ),
    GoRoute(
      path: '/signup',
      name: 'signup',
      pageBuilder: (context, state) {
        final animateLogo = state.extra == true;
        return buildPageWithDefaultTransition(
          context: context,
          state: state,
          child: SignupScreen(animateLogo: animateLogo),
        );
      },
    ),
    GoRoute(
      path: '/main',
      name: 'main',
      builder: (context, state) => const MainScreen(),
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
