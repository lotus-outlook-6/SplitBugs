import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/utils/math_expression_evaluator.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/widgets/add_expense_dialog.dart';

void main() {
  group('MathExpressionEvaluator', () {
    test('evaluates basic operations from prompt examples', () {
      expect(MathExpressionEvaluator.evaluateToFormattedString('80+30'), '110');
      expect(MathExpressionEvaluator.evaluateToFormattedString('80*3'), '240');
    });

    test('respects operator precedence and brackets', () {
      expect(MathExpressionEvaluator.evaluateToFormattedString('2+3*4'), '14');
      expect(MathExpressionEvaluator.evaluateToFormattedString('(2+3)*4'), '20');
      expect(MathExpressionEvaluator.evaluateToFormattedString('100-(20+30)/2'), '75');
      expect(MathExpressionEvaluator.evaluateToFormattedString('((10+5)*2-6)/3'), '8');
    });

    test('handles long multi-operator expressions accurately', () {
      expect(
        MathExpressionEvaluator.evaluateToFormattedString(
          '120 + 45.5 * 2 - (30 / 4) + (18.25 - 3.25) * 3',
        ),
        '248.5',
      );
      expect(
        MathExpressionEvaluator.evaluateToFormattedString('10/3*3'),
        '10',
      );
    });

    test('handles decimals, unary operators, implicit multiplication, and unicode signs', () {
      expect(MathExpressionEvaluator.evaluateToFormattedString('0.1+0.2'), '0.3');
      expect(MathExpressionEvaluator.evaluateToFormattedString('12.5*3.2+4/2'), '42');
      expect(MathExpressionEvaluator.evaluateToFormattedString('-5+10'), '5');
      expect(MathExpressionEvaluator.evaluateToFormattedString('2(3+4)'), '14');
      expect(MathExpressionEvaluator.evaluateToFormattedString('(2+3)(4+5)'), '45');
      expect(MathExpressionEvaluator.evaluateToFormattedString('(2+3)4'), '20');
      expect(MathExpressionEvaluator.evaluateToFormattedString('80×3÷2'), '120');
      expect(MathExpressionEvaluator.evaluateToFormattedString('.5+.25'), '0.75');
    });

    test('rounds recurring decimals cleanly to 2 decimal places', () {
      expect(MathExpressionEvaluator.evaluateToFormattedString('100/3'), '33.33');
      expect(MathExpressionEvaluator.evaluateToFormattedString('200/3'), '66.67');
    });

    test('rejects invalid expressions and division by zero', () {
      expect(MathExpressionEvaluator.evaluate(''), isNull);
      expect(MathExpressionEvaluator.evaluate('80+'), isNull);
      expect(MathExpressionEvaluator.evaluate('(80+30'), isNull);
      expect(MathExpressionEvaluator.evaluate('80+30)'), isNull);
      expect(MathExpressionEvaluator.evaluate('10/0'), isNull);
      expect(MathExpressionEvaluator.evaluate('10/(5-5)'), isNull);
      expect(MathExpressionEvaluator.evaluate('1.2.3+4'), isNull);
    });

    test('identifies expressions vs plain numbers', () {
      expect(MathExpressionEvaluator.isExpression('80+30'), isTrue);
      expect(MathExpressionEvaluator.isExpression('(80)'), isTrue);
      expect(MathExpressionEvaluator.isExpression('80'), isFalse);
      expect(MathExpressionEvaluator.isExpression('80.50'), isFalse);
    });
  });

  group('AddExpenseDialog inline amount calculation', () {
    setUp(() async {
      SharedPreferences.setMockInitialValues({'user_name': 'Kunal'});
      await StorageService.init();
    });

    Widget wrapDialog() {
      final group = GroupModel(
        id: 'g1',
        name: 'Trip',
        type: 'Trip',
        currency: 'INR',
        members: const ['Kunal (You)', 'Anupam'],
        createdAt: DateTime(2026, 1, 1),
      );
      return MaterialApp(
        home: Scaffold(
          body: AddExpenseDialog(group: group),
        ),
      );
    }

    testWidgets('calculates expression on submit and plays morph transition', (tester) async {
      await tester.pumpWidget(wrapDialog());

      final amountFieldFinder = find.widgetWithText(TextField, '0.00');
      await tester.enterText(amountFieldFinder, '80+30');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 150));

      final textField = tester.widget<TextField>(amountFieldFinder);
      expect(textField.controller?.text, '110');

      await tester.pumpAndSettle();
      expect(find.text('110'), findsOneWidget);
    });

    testWidgets('calculates complex bracketed expression on unfocus', (tester) async {
      await tester.pumpWidget(wrapDialog());

      final amountFieldFinder = find.widgetWithText(TextField, '0.00');
      await tester.enterText(amountFieldFinder, '(80*3)+10.5');

      // Focus another input to unfocus the Amount box.
      final descriptionFieldFinder = find.byType(TextField).first;
      await tester.tap(descriptionFieldFinder);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 180));

      final amountField = tester.widget<TextField>(amountFieldFinder);
      expect(amountField.controller?.text, '250.5');

      await tester.pumpAndSettle();
      expect(find.text('250.5'), findsOneWidget);
    });
  });
}
