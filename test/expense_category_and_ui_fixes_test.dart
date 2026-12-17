import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/widgets/user_avatar.dart';
import 'package:splitsbug_app/features/groups/models/expense_category.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/widgets/add_expense_dialog.dart';
import 'package:splitsbug_app/features/groups/widgets/balances_card.dart';
import 'package:splitsbug_app/features/groups/widgets/category_icon_widget.dart';
import 'package:splitsbug_app/features/groups/widgets/settle_up_dialog.dart';

void main() {
  group('ExpenseCategory icons and keyword matching', () {
    test('removes Bus/train and gives Bus, Train, Heat/gas, Water distinct crisp icons', () {
      final transport = ExpenseCategory.categories.firstWhere((c) => c.name == 'Transportation');
      expect(transport.items.any((i) => i.name.toLowerCase() == 'bus/train'), isFalse);

      final bus = ExpenseCategory.findItemByName('Bus');
      final train = ExpenseCategory.findItemByName('Train');
      expect(bus?.iconData, isNotNull);
      expect(train?.iconData, isNotNull);
      expect(bus?.iconData, isNot(equals(train?.iconData)));

      final heatGas = ExpenseCategory.findItemByName('Heat/gas');
      final water = ExpenseCategory.findItemByName('Water');
      expect(heatGas?.iconData, isNotNull);
      expect(water?.iconData, isNotNull);
      expect(heatGas?.iconData, isNot(equals(water?.iconData)));

      final home = ExpenseCategory.categories.firstWhere((c) => c.name == 'Home');
      for (final name in ['Furniture', 'Pets', 'Other']) {
        final item = home.items.firstWhere((i) => i.name == name);
        expect(item.iconData, isNotNull, reason: '$name should use crisp iconData');
      }

      for (final name in [
        'Childcare',
        'Clothing',
        'Education',
        'Gifts',
        'Gas/fuel',
        'Sports',
        'Household supplies',
      ]) {
        final item = ExpenseCategory.findItemByName(name);
        expect(item?.iconData, isNotNull, reason: '$name should use crisp iconData');
      }
    });

    test('matches compound names and partial keywords like TV, Phone, Internet', () {
      expect(ExpenseCategory.findItemByName('TV')?.name, 'TV/Phone/Internet');
      expect(ExpenseCategory.findItemByName('Phone')?.name, 'TV/Phone/Internet');
      expect(ExpenseCategory.findItemByName('Internet')?.name, 'TV/Phone/Internet');
      expect(ExpenseCategory.findItemByName('wifi bill')?.name, 'TV/Phone/Internet');

      expect(ExpenseCategory.findItemByName('fuel')?.name, 'Gas/fuel');
      expect(ExpenseCategory.findItemByName('petrol')?.name, 'Gas/fuel');
      expect(ExpenseCategory.findItemByName('heat')?.name, 'Heat/gas');
      expect(ExpenseCategory.findItemByName('Bus/train')?.name, 'Bus');
      expect(ExpenseCategory.findItemByName('dinner')?.name, 'Dining out');
      expect(ExpenseCategory.findItemByName('pet food')?.name, 'Pets');
      expect(ExpenseCategory.findItemByName('ate sweets')?.name, 'Snacks & sweets');
      expect(ExpenseCategory.findItemByName('cupcake')?.name, 'Snacks & sweets');
      expect(ExpenseCategory.findItemByName('cupcake')?.svgPath, 'assets/icons/food_snacks_sweets.svg');
      expect(ExpenseCategory.findItemByName('cupcake')?.iconData, isNull);
      expect(ExpenseCategory.findItemByName('Kishan Sweets')?.name, 'Snacks & sweets');
      expect(ExpenseCategory.findItemByName('chai')?.name, 'Tea / Coffee');
      expect(ExpenseCategory.findItemByName('juice')?.name, 'Drinks');
      expect(ExpenseCategory.findItemByName('mango juice')?.name, 'Drinks');
      expect(ExpenseCategory.findItemByName('Liquor')?.name, 'Drinks');
      expect(ExpenseCategory.findItemByName('zomato order')?.name, 'Food delivery');
      expect(ExpenseCategory.findItemByName('went for shopping')?.name, 'Shopping');
      expect(ExpenseCategory.findItemByName('shopping for cloths')?.name, 'Clothing');
      expect(ExpenseCategory.findItemByName('bought clothes')?.name, 'Clothing');
      expect(ExpenseCategory.findItemByName('stationary shopping')?.name, 'Stationery');
      expect(ExpenseCategory.findItemByName('notebook and pen')?.name, 'Stationery');
      expect(ExpenseCategory.findItemByName('haircut')?.name, 'Personal care');
      expect(ExpenseCategory.findItemByName('scooty')?.name, 'Scooter / Bike');
      expect(ExpenseCategory.findItemByName('highway toll')?.name, 'Tolls & tickets');
      expect(ExpenseCategory.findItemByName('tickets for movie')?.name, 'Movies');
      expect(ExpenseCategory.findItemByName('netflix')?.name, 'Subscriptions');
      expect(ExpenseCategory.findItemByName('concert')?.name, 'Events & shows');
      expect(ExpenseCategory.findItemByName('xyzabc'), isNull);
    });
  });

  group('SettleUpDialog formatting and avatars', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({
        'user_name': 'Kunal',
        'user_pfp_color': '0xFFEC4899',
      });
      await StorageService.init();
    });

    testWidgets('displays currency without brackets and renders UserAvatar for You', (tester) async {
      final group = GroupModel(
        id: 'g1',
        name: 'test',
        type: 'Trip',
        currency: 'INR (₹)',
        members: const ['Kunal (You)', 'Anupam', 'Pritam'],
        createdAt: DateTime(2026, 12, 1),
      );

      final debts = [
        Debt(from: 'Anupam', to: 'Kunal (You)', amount: 73.33),
        Debt(from: 'Kunal (You)', to: 'Pritam', amount: 130.00),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SettleUpDialog(group: group, allDebts: debts),
          ),
        ),
      );

      expect(find.text('₹73.33'), findsOneWidget);
      expect(find.text('₹130.00'), findsOneWidget);
      expect(find.textContaining('INR (₹)'), findsNothing);
      expect(find.byType(UserAvatar), findsOneWidget);
    });

    testWidgets('renders cupcake SVG icon cleanly for Snacks & sweets', (tester) async {
      final item = ExpenseCategory.findItemByName('Snacks & sweets');
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: CategoryIconWidget(item: item),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CategoryIconWidget), findsOneWidget);
    });

    testWidgets('AddExpenseDialog keeps header and action buttons unclipped when keyboard is open', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      tester.view.viewInsets = const FakeViewPadding(bottom: 360);
      tester.view.viewPadding = const FakeViewPadding(top: 32);
      addTearDown(tester.view.reset);

      final group = GroupModel(
        id: 'g1',
        name: 'Silchar',
        type: 'Trip',
        currency: 'INR (₹)',
        members: const ['Test Mac (You)', 'Anupam', 'Pritam'],
        createdAt: DateTime(2026, 12, 1),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AddExpenseDialog(group: group),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Add an expense'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Save Expense'), findsOneWidget);
      expect(
        tester.getBottomRight(find.text('Save Expense')).dy,
        lessThanOrEqualTo(800 - 360),
      );
    });

    testWidgets('SettleUpDialog transitions smoothly to amount step and stays unclipped with keyboard', (tester) async {
      tester.view.physicalSize = const Size(400, 800);
      tester.view.devicePixelRatio = 1.0;
      tester.view.viewInsets = const FakeViewPadding(bottom: 340);
      tester.view.viewPadding = const FakeViewPadding(top: 32);
      addTearDown(tester.view.reset);

      final group = GroupModel(
        id: 'g1',
        name: 'Silchar',
        type: 'Trip',
        currency: 'INR (₹)',
        members: const ['Kunal (You)', 'Anupam'],
        createdAt: DateTime(2026, 12, 1),
      );

      final debts = [
        Debt(from: 'Anupam', to: 'Kunal (You)', amount: 73.33),
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SettleUpDialog(group: group, allDebts: debts),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Anupam pays You'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Next'));
      await tester.pumpAndSettle();

      expect(find.text('Amount paid'), findsOneWidget);
      expect(find.text('Back'), findsOneWidget);
      expect(find.text('Record Payment'), findsOneWidget);
    });
  });
}
