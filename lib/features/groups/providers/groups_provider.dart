import 'package:flutter/foundation.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/features/groups/models/group_model.dart';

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
}
