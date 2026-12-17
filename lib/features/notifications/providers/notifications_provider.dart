import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';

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
  final String? groupId;
  final String? expenseId;

  const AppNotification({
    required this.id,
    required this.type,
    required this.title,
    required this.body,
    required this.timestamp,
    this.isRead = false,
    this.groupId,
    this.expenseId,
  });

  AppNotification copyWith({bool? isRead}) {
    return AppNotification(
      id: id,
      type: type,
      title: title,
      body: body,
      timestamp: timestamp,
      isRead: isRead ?? this.isRead,
      groupId: groupId,
      expenseId: expenseId,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'title': title,
        'body': body,
        'timestamp': timestamp.toIso8601String(),
        'isRead': isRead,
        if (groupId != null) 'groupId': groupId,
        if (expenseId != null) 'expenseId': expenseId,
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
      groupId: json['groupId']?.toString(),
      expenseId: json['expenseId']?.toString(),
    );
  }
}

class NotificationsProvider extends ChangeNotifier {
  static const String _storageKey = 'in_app_notifications';
  List<AppNotification> _notifications = [];

  List<AppNotification> get notifications => _notifications;
  int get unreadCount => _notifications.where((n) => !n.isRead).length;

  NotificationsProvider() {
    _loadNotifications();
  }

  void _loadNotifications() {
    try {
      final raw = StorageService.getString(_storageKey);
      if (raw != null && raw.isNotEmpty) {
        final decoded = jsonDecode(raw) as List<dynamic>;
        _notifications = decoded
            .map((e) => AppNotification.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList();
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
    String? expenseId,
  }) async {
    final item = AppNotification(
      id: '${DateTime.now().microsecondsSinceEpoch}_${type.name}',
      type: type,
      title: title,
      body: body,
      timestamp: DateTime.now(),
      groupId: groupId,
      expenseId: expenseId,
    );
    _notifications.insert(0, item);
    notifyListeners();
    await _saveNotifications();
  }

  Future<void> markAsRead(String id) async {
    final idx = _notifications.indexWhere((n) => n.id == id);
    if (idx == -1 || _notifications[idx].isRead) return;
    _notifications[idx] = _notifications[idx].copyWith(isRead: true);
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

  Future<void> clearAll() async {
    _notifications = [];
    notifyListeners();
    await _saveNotifications();
  }
}
