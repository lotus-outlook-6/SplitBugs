import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:splitsbug_app/core/services/os_notification_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/services/user_account_service.dart';

enum AppNotificationType {
  expense,
  settlement,
  reminder,
  invite,
  comment,
}

class AppNotification {
  final String id;
  final AppNotificationType type;
  final String title;
  final String body;
  final DateTime timestamp;
  final bool isRead;
  final bool isPinned;
  final String? groupId;
  final String? groupName;
  final String? expenseId;
  final bool isDeveloper;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.timestamp,
    this.isRead = false,
    this.isPinned = false,
    this.groupId,
    this.groupName,
    this.expenseId,
    this.isDeveloper = false,
  });

  AppNotification copyWith({bool? isRead, bool? isPinned}) {
    return AppNotification(
      id: id,
      type: type,
      title: title,
      body: body,
      timestamp: timestamp,
      isRead: isRead ?? this.isRead,
      isPinned: isPinned ?? this.isPinned,
      groupId: groupId,
      groupName: groupName,
      expenseId: expenseId,
      isDeveloper: isDeveloper,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'title': title,
        'body': body,
        'timestamp': timestamp.toIso8601String(),
        'isRead': isRead,
        if (isPinned) 'isPinned': isPinned,
        if (groupId != null) 'groupId': groupId,
        if (groupName != null) 'groupName': groupName,
        if (expenseId != null) 'expenseId': expenseId,
        if (isDeveloper) 'isDeveloper': isDeveloper,
      };

  factory AppNotification.fromJson(Map<String, dynamic> json) {
    final typeName = json['type']?.toString() ?? 'expense';
    final matchedType = AppNotificationType.values.firstWhere(
      (t) => t.name == typeName,
      orElse: () => AppNotificationType.expense,
    );
    return AppNotification(
      id: json['id']?.toString() ?? '',
      type: matchedType,
      title: json['title']?.toString() ?? '',
      body: json['body']?.toString() ?? '',
      timestamp: DateTime.tryParse(json['timestamp']?.toString() ?? '') ?? DateTime.now(),
      isRead: json['isRead'] == true,
      isPinned: json['isPinned'] == true,
      groupId: json['groupId']?.toString(),
      groupName: json['groupName']?.toString(),
      expenseId: json['expenseId']?.toString(),
      isDeveloper: json['isDeveloper'] == true,
    );
  }
}

class NotificationsProvider extends ChangeNotifier {
  static String get _storageKey => UserAccountService.scopedKey('in_app_notifications');
  List<AppNotification> _notifications = [];

  List<AppNotification> get notifications => _notifications;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  NotificationsProvider() {
    _loadNotifications();
  }

  Future<void> reloadForCurrentUser() async {
    _notifications = [];
    _loadNotifications();
    notifyListeners();
  }

  void _sortNotifications() {
    _notifications.sort((a, b) {
      if (a.isPinned != b.isPinned) {
        return a.isPinned ? -1 : 1;
      }
      return b.timestamp.compareTo(a.timestamp);
    });
  }

  void _loadNotifications() {
    try {
      final raw = StorageService.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _notifications = decoded
            .map((e) => AppNotification.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
        _sortNotifications();
      } else {
        _notifications = [];
      }
    } catch (_) {
      _notifications = [];
    }
  }

  Future<void> _saveNotifications() async {
    try {
      await StorageService.setString(
        _storageKey,
        jsonEncode(_notifications.map((n) => n.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> pushNotification({
    required AppNotificationType type,
    required String title,
    required String body,
    String? groupId,
    String? groupName,
    String? expenseId,
    bool isDeveloper = false,
    bool notifyOs = true,
  }) async {
    final item = AppNotification(
      id: '${DateTime.now().microsecondsSinceEpoch}_${type.name}',
      type: type,
      title: title,
      body: body,
      timestamp: DateTime.now(),
      groupId: groupId,
      groupName: groupName,
      expenseId: expenseId,
      isDeveloper: isDeveloper,
    );
    _notifications.insert(0, item);
    _sortNotifications();
    notifyListeners();
    await _saveNotifications();
    if (notifyOs) {
      await OsNotificationService.showNotification(
        type: type,
        title: title,
        body: body,
        groupId: groupId,
        groupName: groupName,
        expenseId: expenseId,
        isDeveloper: isDeveloper,
      );
    }
  }

  Future<void> markAsRead(String id) async {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx == -1 || _notifications[idx].isRead) return;
    _notifications[idx] = _notifications[idx].copyWith(isRead: true);
    notifyListeners();
    await _saveNotifications();
  }

  Future<void> toggleRead(String id) async {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx == -1) return;
    _notifications[idx] = _notifications[idx].copyWith(
      isRead: !_notifications[idx].isRead,
    );
    notifyListeners();
    await _saveNotifications();
  }

  Future<void> togglePin(String id) async {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx == -1) return;
    _notifications[idx] = _notifications[idx].copyWith(
      isPinned: !_notifications[idx].isPinned,
    );
    _sortNotifications();
    notifyListeners();
    await _saveNotifications();
  }

  Future<void> markAllAsRead() async {
    if (unreadCount == 0) return;
    _notifications = _notifications.map((n) => n.copyWith(isRead: true)).toList();
    notifyListeners();
    await _saveNotifications();
  }

  Future<void> dismissNotification(String id) async {
    _notifications.removeWhere((n) => n.id == id);
    notifyListeners();
    await _saveNotifications();
  }

  Future<void> insertNotificationAt(int index, AppNotification item) async {
    _notifications.removeWhere((n) => n.id == item.id);
    final safeIdx = index.clamp(0, _notifications.length);
    _notifications.insert(safeIdx, item);
    _sortNotifications();
    notifyListeners();
    await _saveNotifications();
  }

  Future<void> removeDeveloperNotifications(Set<String> groupIds) async {
    _notifications.removeWhere(
      (n) => n.isDeveloper || (n.groupId != null && groupIds.contains(n.groupId)),
    );
    notifyListeners();
    await _saveNotifications();
  }

  Future<void> clearAll() async {
    _notifications = [];
    notifyListeners();
    await _saveNotifications();
  }
}
