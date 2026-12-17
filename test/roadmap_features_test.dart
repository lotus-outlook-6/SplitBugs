import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/notifications/providers/notifications_provider.dart';
import 'package:splitsbug_app/features/notifications/screens/notifications_screen.dart';
import 'package:splitsbug_app/features/settings/screens/debug_menu_screen.dart';
import 'package:splitsbug_app/features/settings/screens/settings_screen.dart';

void main() {
  group('FeedbackService and Roadmap Settings features', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({'user_name': 'Test Mac'});
      await StorageService.init();
    });

    test('FeedbackService persists sound and haptics toggles', () async {
      expect(FeedbackService.isSoundEnabled, isTrue);
      expect(FeedbackService.isHapticsEnabled, isTrue);

      await FeedbackService.setSoundEnabled(false);
      await FeedbackService.setHapticsEnabled(false);

      expect(FeedbackService.isSoundEnabled, isFalse);
      expect(FeedbackService.isHapticsEnabled, isFalse);
    });

    testWidgets('SettingsScreen opens Sound & Haptics sheet and 5-tap Debug Menu', (tester) async {
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => GroupsProvider()),
            ChangeNotifierProvider(create: (_) => ActivityProvider()),
            ChangeNotifierProvider(create: (_) => NotificationsProvider()),
          ],
          child: const MaterialApp(
            home: Scaffold(body: SettingsScreen()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Open Sound & Haptics full-screen page
      await tester.tap(find.text('Sound & Haptics'));
      await tester.pumpAndSettle();
      expect(find.text('Sound Effects'), findsOneWidget);
      expect(find.text('Haptic Feedback'), findsOneWidget);
      expect(find.text('TEST FEEDBACK'), findsOneWidget);
      expect(find.text('Tap Click'), findsOneWidget);
      expect(find.text('Expense Chime'), findsOneWidget);
      expect(find.text('Settled Up'), findsOneWidget);
      expect(find.text('Notification'), findsOneWidget);

      // Tapping the text area must NOT toggle the switch (no hitbox on text area)
      await tester.tap(find.text('Sound Effects'));
      await tester.pumpAndSettle();
      expect(FeedbackService.isSoundEnabled, isTrue);

      // Navigate back to SettingsScreen
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // 2. Scroll to version footer and tap 5 times to open Debug Menu
      final versionFinder = find.text('v1.0.0');
      await tester.scrollUntilVisible(versionFinder, 200, scrollable: find.byType(Scrollable));
      for (var i = 0; i < 5; i++) {
        await tester.tap(versionFinder);
      }
      await tester.pumpAndSettle();

      expect(find.text('Developer Debug Menu'), findsOneWidget);
      expect(find.text('Seed Dummy Data'), findsOneWidget);
      expect(find.text('Reset Local Storage'), findsOneWidget);
      expect(find.text('TEST NOTIFICATIONS'), findsOneWidget);
    });

    testWidgets('DebugMenuScreen triggers test notifications and NotificationsScreen renders them', (tester) async {
      final notificationsProvider = NotificationsProvider();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => GroupsProvider()),
            ChangeNotifierProvider(create: (_) => ActivityProvider()),
            ChangeNotifierProvider.value(value: notificationsProvider),
          ],
          child: const MaterialApp(
            home: DebugMenuScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Trigger single Expense Added notification
      await tester.tap(find.text('Expense Added'));
      await tester.pumpAndSettle();
      expect(notificationsProvider.notifications.length, 1);
      expect(notificationsProvider.unreadCount, 1);
      expect(notificationsProvider.notifications.first.type, AppNotificationType.expense);

      // Trigger Send All Types (5 notifications)
      await tester.tap(find.text('Send All Types'));
      await tester.pumpAndSettle();
      expect(notificationsProvider.notifications.length, 6);
      expect(notificationsProvider.unreadCount, 6);

      // Render NotificationsScreen and verify items + markAllAsRead
      await tester.pumpWidget(
        ChangeNotifierProvider.value(
          value: notificationsProvider,
          child: MaterialApp(
            home: Scaffold(body: NotificationsScreen(onClose: () {})),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Notifications'), findsOneWidget);
      expect(find.text('New Expense in Goa Trip'), findsAtLeastNWidgets(1));
      expect(find.text('Payment Received'), findsOneWidget);
      expect(find.text('Settlement Reminder'), findsOneWidget);
      expect(find.text('Group Invitation'), findsOneWidget);
      expect(find.text('New Comment'), findsOneWidget);

      await notificationsProvider.markAllAsRead();
      await tester.pumpAndSettle();
      expect(notificationsProvider.unreadCount, 0);
    });
  });
}
