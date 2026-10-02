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

  void logActivity(String groupId, String text, {String? expenseId}) {
    final newEntry = ActivityEntry(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      groupId: groupId,
      text: text,
      timestamp: DateTime.now(),
      expenseId: expenseId,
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
}
