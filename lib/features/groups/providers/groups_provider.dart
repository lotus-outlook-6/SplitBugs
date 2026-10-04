import 'package:flutter/foundation.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/utils/id_utils.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';
import 'package:splitsbug_app/features/groups/models/expense_model.dart';
import 'package:splitsbug_app/features/groups/models/comment_entry.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';

class GroupsProvider with ChangeNotifier {
  static const String _groupsKey = 'saved_groups';
  List<GroupModel> _groups = [];
  String _searchQuery = '';

  List<GroupModel> get groups => _groups;
  String get searchQuery => _searchQuery;

  void setSearchQuery(String query) {
    if (_searchQuery != query) {
      _searchQuery = query;
      notifyListeners();
    }
  }

  void clearSearchQuery() {
    if (_searchQuery.isNotEmpty) {
      _searchQuery = '';
      notifyListeners();
    }
  }

  List<GroupModel> get filteredGroups {
    if (_searchQuery.trim().isEmpty) {
      return _groups;
    }
    final query = _searchQuery.trim().toLowerCase();
    final matching = _groups.where((g) {
      final nameMatch = g.name.toLowerCase().contains(query);
      final memberMatch = g.members.any((m) => m.toLowerCase().contains(query));
      final typeMatch = g.type.toLowerCase().contains(query);
      return nameMatch || memberMatch || typeMatch;
    }).toList();

    matching.sort((a, b) {
      final aScore = _getMatchScore(a, query);
      final bScore = _getMatchScore(b, query);
      if (aScore != bScore) {
        return aScore.compareTo(bScore);
      }
      return a.name.toLowerCase().compareTo(b.name.toLowerCase());
    });

    return matching;
  }

  int _getMatchScore(GroupModel group, String query) {
    final name = group.name.toLowerCase();
    // 0: Exact name match
    if (name == query) return 0;
    // 1: Name starts with query (e.g. "test" starts with "t")
    if (name.startsWith(query)) return 1;
    // 2: A word inside the name starts with query (e.g. "another test" has word "test")
    final words = name.split(RegExp(r'\s+'));
    if (words.any((w) => w.startsWith(query))) return 2;
    // 3: Name contains query anywhere
    if (name.contains(query)) return 3;
    // 4: Any member name starts with query
    if (group.members.any((m) => m.toLowerCase().startsWith(query))) return 4;
    // 5: Any member contains query
    if (group.members.any((m) => m.toLowerCase().contains(query))) return 5;
    // 6: Group type starts with query
    if (group.type.toLowerCase().startsWith(query)) return 6;
    return 7;
  }

  GroupsProvider() {
    _loadGroups();
  }

  void _loadGroups() {
    final List<dynamic>? storedGroups = StorageService.getList(_groupsKey);
    if (storedGroups != null) {
      _groups = storedGroups
          .map((e) => GroupModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();

      // Automatically migrate any legacy numeric timestamp IDs (e.g. 1791080482009) to clean slugs
      final Map<String, String> migratedIds = {};
      for (int i = 0; i < _groups.length; i++) {
        final g = _groups[i];
        if (RegExp(r'^\d{11,15}$').hasMatch(g.id)) {
          final newId = IdUtils.generateGroupId(g.name);
          migratedIds[g.id] = newId;
          _groups[i] = g.copyWith(id: newId);
        }
      }
      if (migratedIds.isNotEmpty) {
        _saveGroups();
        // Also update stored activities so they link to the new slug
        final String? activitiesJson = StorageService.getString('global_activity');
        if (activitiesJson != null) {
          try {
            var updatedJson = activitiesJson;
            for (final entry in migratedIds.entries) {
              updatedJson = updatedJson.replaceAll('"${entry.key}"', '"${entry.value}"');
            }
            StorageService.setString('global_activity', updatedJson);
          } catch (_) {}
        }
      }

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
      
      final isPayment = expense.description.trim().toLowerCase() == 'payment';
      final payer = expense.paidBy;
      final payee = expense.splitWith.isNotEmpty ? expense.splitWith.first : '';
      final text = isPayment
          ? '$payer paid $payee ${expense.currency}${expense.amount.toStringAsFixed(2)} for Payment'
          : '$payer added ${expense.description} (${expense.currency}${expense.amount.toStringAsFixed(2)})';

      activityProvider.logActivity(
        groupId,
        text,
        expenseId: expense.id,
        type: isPayment ? 'payment_settled' : 'expense_added',
        groupName: group.name,
        targetName: expense.description,
        amount: expense.amount,
        currency: expense.currency,
        actorName: payer,
        payeeName: isPayment ? payee : null,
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

  Future<void> addComment(String groupId, CommentEntry comment, [ActivityProvider? activityProvider]) async {
    final index = _groups.indexWhere((g) => g.id == groupId);
    if (index != -1) {
      final group = _groups[index];
      final newComments = List<CommentEntry>.from(group.comments)..add(comment);
      
      _groups[index] = group.copyWith(comments: newComments);
      
      activityProvider?.logActivity(
        groupId,
        '${comment.authorName} commented: "${comment.text}"',
        type: 'comment_added',
        groupName: group.name,
        actorName: comment.authorName,
        extraData: comment.text,
      );
      
      notifyListeners();
      await _saveGroups();
    }
  }
}
