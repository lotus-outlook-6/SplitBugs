import 'package:splitsbug_app/features/groups/models/expense_category.dart';

class ExpenseModel {
  final String id;
  final String description;
  final double amount;
  final String currency;
  final String paidBy;
  final List<String> splitWith; // List of member names
  final Map<String, double> splits; // Member name -> amount they owe (share)
  final ExpenseItem? categoryItem;
  final DateTime date;
  final bool isPayment;

  ExpenseModel({
    required this.id,
    required this.description,
    required this.amount,
    required this.currency,
    required this.paidBy,
    required this.splitWith,
    required this.splits,
    this.categoryItem,
    required this.date,
    this.isPayment = false,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'description': description,
      'amount': amount,
      'currency': currency,
      'paidBy': paidBy,
      'splitWith': splitWith,
      'splits': splits,
      'categoryItemName': categoryItem?.name,
      'date': date.toIso8601String(),
      'isPayment': isPayment,
    };
  }

  factory ExpenseModel.fromJson(Map<String, dynamic> json) {
    return ExpenseModel(
      id: json['id'],
      description: json['description'],
      amount: json['amount'],
      currency: json['currency'],
      paidBy: json['paidBy'],
      splitWith: List<String>.from(json['splitWith']),
      splits: Map<String, double>.from(json['splits']),
      categoryItem: json['categoryItemName'] != null 
          ? ExpenseCategory.findItemByName(json['categoryItemName']) 
          : null,
      date: DateTime.parse(json['date']),
      isPayment: json['isPayment'] == true ||
          json['description'] == 'Payment' ||
          (json['description'] as String?)?.toLowerCase().startsWith('payment') == true,
    );
  }
}
