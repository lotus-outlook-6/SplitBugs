import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/widgets/user_avatar.dart';
import 'package:splitsbug_app/features/groups/models/expense_category.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/widgets/balances_card.dart';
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

      for (final name in ['Childcare', 'Clothing', 'Education', 'Gifts', 'Gas/fuel']) {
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
  });
}
