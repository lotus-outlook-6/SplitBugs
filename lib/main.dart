import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/router/app_router.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/services/os_notification_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/services/user_account_service.dart';
import 'package:splitsbug_app/core/services/app_lock_service.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/core/theme/theme_provider.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';
import 'package:splitsbug_app/features/notifications/providers/notifications_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StorageService.init();
  await UserAccountService.ensureLegacyUserMigrated();
  await OsNotificationService.init();
  // TODO: Initialize Firebase here once flutterfire is configured
  // await Firebase.initializeApp();
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => GroupsProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => ActivityProvider()),
        ChangeNotifierProvider(create: (_) => NotificationsProvider()),
      ],
      child: const SplitsbugApp(),
    ),
  );
}

class AppScrollBehavior extends MaterialScrollBehavior {
  const AppScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
  };
}

class SplitsbugApp extends StatefulWidget {
  const SplitsbugApp({super.key});

  @override
  State<SplitsbugApp> createState() => _SplitsbugAppState();
}

class _SplitsbugAppState extends State<SplitsbugApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      AppLockService.onAppPaused();
    } else if (state == AppLifecycleState.resumed) {
      final isLoggedIn = StorageService.getBool('is_logged_in') ?? false;
      if (isLoggedIn && AppLockService.shouldLockOnResume()) {
        AppLockService.lock();
        appRouter.go('/app-lock');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<ThemeProvider>(
      builder: (context, themeProvider, child) {
        final resolved = themeProvider.resolvedThemeId;

        // For 'system': follow device preference with white/darkGrey pair
        if (resolved == 'system') {
          return MaterialApp.router(
            title: 'SplitBugs',
            theme: AppTheme.lightWhite,
            darkTheme: AppTheme.darkGrey,
            themeMode: ThemeMode.system,
            themeAnimationDuration: const Duration(milliseconds: 500),
            themeAnimationCurve: Curves.easeInOutCubic,
            routerConfig: appRouter,
            scrollBehavior: const AppScrollBehavior(),
            debugShowCheckedModeBanner: false,
          );
        }

        // For all explicit themes: use that exact theme always
        final resolvedTheme = AppTheme.getTheme(resolved);
        final mode = resolved.startsWith('dark_') ? ThemeMode.dark : ThemeMode.light;

        return MaterialApp.router(
          title: 'SplitBugs',
          theme: resolvedTheme,
          darkTheme: resolvedTheme,
          themeMode: mode,
          themeAnimationDuration: const Duration(milliseconds: 500),
          themeAnimationCurve: Curves.easeInOutCubic,
          routerConfig: appRouter,
          scrollBehavior: const AppScrollBehavior(),
          debugShowCheckedModeBanner: false,
        );
      },
    );
  }
}
