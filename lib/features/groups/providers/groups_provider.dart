import 'package:flutter/foundation.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/models/expense_model.dart';
import 'package:splitsbug_app/features/groups/models/comment_entry.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';

class GroupsProvider with ChangeNotifier {
  static const String _groupsKey = 'saved_groups';
  List<GroupModel> _groups = [];

  List<GroupModel> get groups => _groups;

  GroupsProvider() {
    _loadGroups();
  }

  void _loadGroups() {
    final List<dynamic>? storedGroups = StorageService.getList(_groupsKey);
    if (storedGroups != null) {
      _groups = storedGroups
          .map((e) => GroupModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      notifyListeners();
    }
  }

  Future<void> _saveGroups() async {
    final List<Map<String, dynamic>> jsonList = _groups.map((g) => g.toJson()).toList();
    await StorageService.setList(_groupsKey, jsonList);
  }

  Future<void> addGroup(GroupModel group) async {
    _groups.add(group);
    notifyListeners();
    await _saveGroups();
  }

  Future<void> updateGroup(GroupModel group) async {
    final index = _groups.indexWhere((g) => g.id == group.id);
    if (index != -1) {
      _groups = List.from(_groups);
      _groups[index] = group;
      notifyListeners();
      await _saveGroups();
    }
  }

  Future<void> deleteGroup(String groupId) async {
    _groups.removeWhere((g) => g.id == groupId);
    notifyListeners();
    await _saveGroups();
  }

  Future<void> addExpense(String groupId, ExpenseModel expense, ActivityProvider activityProvider) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index != -1) {
      final group = _groups[index];
      // Create new list to ensure change detection
      final newExpenses = List<ExpenseModel>.from(group.expenses)..add(expense);
      
      _groups[index] = group.copyWith(expenses: newExpenses);
      
      activityProvider.logActivity(
        groupId,
        '${expense.paidBy} paid ${expense.currency}${expense.amount.toStringAsFixed(2)} for ${expense.description}',
        expenseId: expense.id,
      );
      
      notifyListeners();
      await _saveGroups();
    }
  }

  Future<void> deleteExpense(String groupId, String expenseId, ActivityProvider activityProvider) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index != -1) {
      final group = _groups[index];
      final newExpenses = List<ExpenseModel>.from(group.expenses)..removeWhere((e) => e.id == expenseId);
      
      _groups[index] = group.copyWith(expenses: newExpenses);
      
      activityProvider.removeActivityByExpenseId(expenseId);
      
      notifyListeners();
      await _saveGroups();
    }
  }

  Future<void> addComment(String groupId, CommentEntry comment) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index != -1) {
      final group = _groups[index];
      final newComments = List<CommentEntry>.from(group.comments)..add(comment);
      
      _groups[index] = group.copyWith(comments: newComments);
      
      notifyListeners();
      await _saveGroups();
    }
  }
}
