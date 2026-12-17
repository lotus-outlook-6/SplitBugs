import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';
import 'package:splitsbug_app/features/activity/screens/activity_screen.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';

void main() {
  group('ActivityScreen load more pagination', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({'user_name': 'Test Mac'});
      await StorageService.init();
    });

    testWidgets('shows 10 activities initially and loads next 10 on down arrow tap', (tester) async {
      final activityProvider = ActivityProvider();
      final groupsProvider = GroupsProvider();

      for (var i = 1; i <= 15; i++) {
        activityProvider.logActivity(
          'g1',
          'You added Item $i (₹10.00)',
          type: 'expense_added',
          groupName: 'Trip',
          targetName: 'Item $i',
          amount: 10.0,
          currency: '₹',
          actorName: 'Test Mac (You)',
        );
      }

      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: activityProvider),
            ChangeNotifierProvider.value(value: groupsProvider),
          ],
          child: const MaterialApp(home: ActivityScreen()),
        ),
      );
      await tester.pump();

      expect(find.textContaining('Item 15 (', findRichText: true), findsOneWidget);
      expect(find.textContaining('Item 1 (', findRichText: true), findsNothing);

      final loadMoreArrow = find.byIcon(Icons.keyboard_arrow_down_rounded);
      await tester.scrollUntilVisible(loadMoreArrow, 300, scrollable: find.byType(Scrollable));
      await tester.tap(loadMoreArrow);
      await tester.pumpAndSettle();

      final item1 = find.textContaining('Item 1 (', findRichText: true);
      await tester.scrollUntilVisible(item1, 300, scrollable: find.byType(Scrollable));
      expect(item1, findsOneWidget);
      expect(find.byIcon(Icons.keyboard_arrow_down_rounded), findsNothing);
      expect(activityProvider.activities.length, 15);
    });
  });
}
