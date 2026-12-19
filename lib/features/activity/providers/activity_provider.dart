import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/services/user_account_service.dart';
import 'package:splitsbug_app/features/activity/models/activity_entry.dart';

enum ActivityTypeFilter { all, expenses, payments, comments, groups }

enum ActivityDateFilter { allTime, today, last7Days, last30Days }

class ActivityProvider extends ChangeNotifier {
  String get _storageKey => UserAccountService.scopedKey('global_activity');
  List<ActivityEntry> _activities = [];
  String _searchQuery = '';
  ActivityTypeFilter _typeFilter = ActivityTypeFilter.all;
  ActivityDateFilter _dateFilter = ActivityDateFilter.allTime;
  String? _groupFilterId;

  List<ActivityEntry> get activities => _activities;
  String get searchQuery => _searchQuery;
  ActivityTypeFilter get typeFilter => _typeFilter;
  ActivityDateFilter get dateFilter => _dateFilter;
  String? get groupFilterId => _groupFilterId;

  bool get hasActiveFilters =>
      _typeFilter != ActivityTypeFilter.all ||
      _dateFilter != ActivityDateFilter.allTime ||
      (_groupFilterId != null && _groupFilterId!.isNotEmpty);

  int get activeFilterCount {
    int count = 0;
    if (_typeFilter != ActivityTypeFilter.all) count++;
    if (_dateFilter != ActivityDateFilter.allTime) count++;
    if (_groupFilterId != null && _groupFilterId!.isNotEmpty) count++;
    return count;
  }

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

  void setFilters({
    ActivityTypeFilter? typeFilter,
    ActivityDateFilter? dateFilter,
    String? groupFilterId,
    bool updateGroup = false,
  }) {
    bool changed = false;
    if (typeFilter != null && typeFilter != _typeFilter) {
      _typeFilter = typeFilter;
      changed = true;
    }
    if (dateFilter != null && dateFilter != _dateFilter) {
      _dateFilter = dateFilter;
      changed = true;
    }
    if (updateGroup && groupFilterId != _groupFilterId) {
      _groupFilterId = groupFilterId;
      changed = true;
    }
    if (changed) {
      notifyListeners();
    }
  }

  void clearFilters() {
    if (!hasActiveFilters) return;
    _typeFilter = ActivityTypeFilter.all;
    _dateFilter = ActivityDateFilter.allTime;
    _groupFilterId = null;
    notifyListeners();
  }

  List<ActivityEntry> get filteredActivities {
    Iterable<ActivityEntry> list = _activities;

    if (_typeFilter != ActivityTypeFilter.all) {
      list = list.where((a) {
        switch (_typeFilter) {
          case ActivityTypeFilter.expenses:
            return a.type == 'expense_added';
          case ActivityTypeFilter.payments:
            return a.type == 'payment_settled';
          case ActivityTypeFilter.comments:
            return a.type == 'comment_added';
          case ActivityTypeFilter.groups:
            return a.type == 'group_created' || a.type == 'group_deleted';
          case ActivityTypeFilter.all:
            return true;
        }
      });
    }

    if (_dateFilter != ActivityDateFilter.allTime) {
      final now = DateTime.now();
      final todayStart = DateTime(now.year, now.month, now.day);
      list = list.where((a) {
        final itemDay = DateTime(a.timestamp.year, a.timestamp.month, a.timestamp.day);
        switch (_dateFilter) {
          case ActivityDateFilter.today:
            return itemDay == todayStart;
          case ActivityDateFilter.last7Days:
            return !itemDay.isBefore(todayStart.subtract(const Duration(days: 6)));
          case ActivityDateFilter.last30Days:
            return !itemDay.isBefore(todayStart.subtract(const Duration(days: 29)));
          case ActivityDateFilter.allTime:
            return true;
        }
      });
    }

    if (_groupFilterId != null && _groupFilterId!.isNotEmpty) {
      list = list.where((a) => a.groupId == _groupFilterId);
    }

    if (_searchQuery.trim().isEmpty) {
      return list.toList();
    }

    final query = _searchQuery.trim().toLowerCase();
    final matching = list.where((a) {
      final textMatch = a.text.toLowerCase().contains(query);
      final groupMatch = (a.groupName ?? '').toLowerCase().contains(query);
      final targetMatch = (a.targetName ?? '').toLowerCase().contains(query);
      final actorMatch = (a.actorName ?? '').toLowerCase().contains(query);
      final payeeMatch = (a.payeeName ?? '').toLowerCase().contains(query);
      return textMatch || groupMatch || targetMatch || actorMatch || payeeMatch;
    }).toList();

    matching.sort((a, b) {
      final aScore = _getActivityScore(a, query);
      final bScore = _getActivityScore(b, query);
      if (aScore != bScore) {
        return aScore.compareTo(bScore);
      }
      return b.timestamp.compareTo(a.timestamp);
    });

    return matching;
  }

  int _getActivityScore(ActivityEntry a, String query) {
    final target = (a.targetName ?? '').toLowerCase();
    final group = (a.groupName ?? '').toLowerCase();
    final text = a.text.toLowerCase();

    if (target.startsWith(query) || group.startsWith(query)) return 0;
    if (target.split(RegExp(r'\s+')).any((w) => w.startsWith(query)) ||
        group.split(RegExp(r'\s+')).any((w) => w.startsWith(query))) return 1;
    if (target.contains(query) || group.contains(query)) return 2;
    if (text.startsWith(query)) return 3;
    return 4;
  }

  ActivityProvider() {
    _loadActivities();
  }

  Future<void> reloadForCurrentUser() async {
    _searchQuery = '';
    _typeFilter = ActivityTypeFilter.all;
    _dateFilter = ActivityDateFilter.allTime;
    _groupFilterId = null;
    _activities = [];
    _loadActivities();
  }

  void _loadActivities() {
    final String? activitiesJson = StorageService.getString(_storageKey);
    if (activitiesJson != null) {
      try {
        final List<dynamic> decoded = jsonDecode(activitiesJson);
        _activities = decoded.map((e) => ActivityEntry.fromJson(e)).toList();
      } catch (e) {
        debugPrint('Error loading activities: $e');
        _activities = [];
      }
    }
    notifyListeners();
  }

  Future<void> _saveActivities() async {
    final String encoded = jsonEncode(_activities.map((e) => e.toJson()).toList());
    await StorageService.setString(_storageKey, encoded);
  }

  void logActivity(
    String groupId,
    String text, {
    String? expenseId,
    String? type,
    String? groupName,
    String? targetName,
    double? amount,
    String? currency,
    String? actorName,
    String? payeeName,
    String? extraData,
  }) {
    final newEntry = ActivityEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      groupId: groupId,
      text: text,
      timestamp: DateTime.now(),
      expenseId: expenseId,
      type: type,
      groupName: groupName,
      targetName: targetName,
      amount: amount,
      currency: currency,
      actorName: actorName,
      payeeName: payeeName,
      extraData: extraData,
    );
    _activities.insert(0, newEntry); // prepend
    _saveActivities();
    notifyListeners();
  }

  void removeActivityByExpenseId(String expenseId) {
    _activities.removeWhere((a) => a.expenseId == expenseId);
    _saveActivities();
    notifyListeners();
  }

  void updateGroupId(String oldId, String newId) {
    bool changed = false;
    for (int i = 0; i < _activities.length; i++) {
      if (_activities[i].groupId == oldId) {
        _activities[i] = _activities[i].copyWith(groupId: newId);
        changed = true;
      }
    }
    if (changed) {
      _saveActivities();
      notifyListeners();
    }
  }

  Future<void> refreshActivities() async {
    _loadActivities();
    _activities.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    notifyListeners();
  }

  void removeActivitiesByGroupIds(Set<String> groupIds) {
    if (groupIds.isEmpty) return;
    _activities.removeWhere((a) => groupIds.contains(a.groupId));
    _saveActivities();
    notifyListeners();
  }

  void clearAllData() {
    _activities = [];
    _searchQuery = '';
    notifyListeners();
  }
}
