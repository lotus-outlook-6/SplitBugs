import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/features/activity/models/activity_entry.dart';

class ActivityProvider extends ChangeNotifier {
  final String _storageKey = 'global_activity';
  List<ActivityEntry> _activities = [];

  List<ActivityEntry> get activities => _activities;

  ActivityProvider() {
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
}
