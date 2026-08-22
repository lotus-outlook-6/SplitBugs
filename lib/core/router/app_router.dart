import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/features/auth/screens/login_screen.dart';
import 'package:splitsbug_app/features/auth/screens/signup_screen.dart';
import 'package:splitsbug_app/features/main/screens/main_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/login',
  routes: [
    GoRoute(
      path: '/login',
      name: 'login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/signup',
      name: 'signup',
      builder: (context, state) => const SignupScreen(),
    ),
    GoRoute(
      path: '/main',
      name: 'main',
      builder: (context, state) => const MainScreen(),
    ),
  ],
);
