import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/router/app_router.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await StorageService.init();
  // TODO: Initialize Firebase here once flutterfire is configured
  // await Firebase.initializeApp();
  
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => GroupsProvider()),
      ],
      child: const SplitsbugApp(),
    ),
  );
}

class SplitsbugApp extends StatelessWidget {
  const SplitsbugApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Splitsbug',
      theme: AppTheme.lightTheme,
      routerConfig: appRouter,
      debugShowCheckedModeBanner: false,
    );
  }
}
