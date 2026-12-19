import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/features/notifications/providers/notifications_provider.dart';

/// Bridges in-app notifications & reminders to Android OS system-tray notifications
/// via `com.splitsbug/notifications`.
class OsNotificationService {
  OsNotificationService._();

  static const MethodChannel _channel = MethodChannel('com.splitsbug/notifications');
  static final StreamController<Map<String, dynamic>> _tapStreamController =
      StreamController<Map<String, dynamic>>.broadcast();
  static final StreamController<Map<String, dynamic>> _replyStreamController =
      StreamController<Map<String, dynamic>>.broadcast();
  static bool _initialized = false;

  static Stream<Map<String, dynamic>> get onNotificationTap => _tapStreamController.stream;
  static Stream<Map<String, dynamic>> get onInlineReply => _replyStreamController.stream;

  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onNotificationTap') {
        final args = call.arguments;
        if (args is Map) {
          _tapStreamController.add(Map<String, dynamic>.from(args));
        }
      } else if (call.method == 'onInlineReply') {
        final args = call.arguments;
        if (args is Map) {
          _replyStreamController.add(Map<String, dynamic>.from(args));
        }
      }
    });

    try {
      final initial = await _channel.invokeMethod<dynamic>('getInitialNotification');
      if (initial is Map) {
        Future.delayed(const Duration(milliseconds: 500), () {
          _tapStreamController.add(Map<String, dynamic>.from(initial));
        });
      }
    } catch (_) {}
  }

  static Future<List<Map<String, dynamic>>> drainPendingInlineReplies() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return [];
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('getPendingInlineReplies');
      if (raw == null) return [];
      return raw
          .whereType<Map>()
          .map((m) => Map<String, dynamic>.from(m))
          .toList();
    } catch (_) {
      return [];
    }
  }

  static bool shouldShowOsForType(AppNotificationType type) {
    final pushEnabled = StorageService.getBool('notif_browser_push') ?? true;
    if (!pushEnabled) return false;
    switch (type) {
      case AppNotificationType.expense:
        return StorageService.getBool('notif_expenses') ?? true;
      case AppNotificationType.settlement:
        return StorageService.getBool('notif_settlements') ?? true;
      case AppNotificationType.reminder:
        return StorageService.getBool('notif_reminders') ?? true;
      case AppNotificationType.invite:
        return StorageService.getBool('notif_invites') ?? true;
      case AppNotificationType.comment:
        return StorageService.getBool('notif_comments') ?? true;
    }
  }

  static Future<void> showNotification({
    required AppNotificationType type,
    required String title,
    required String body,
    String? groupId,
    String? groupName,
    String? expenseId,
    bool isDeveloper = false,
    bool bypassPrefCheck = false,
  }) async {
    if (!bypassPrefCheck && !shouldShowOsForType(type)) return;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    try {
      await _channel.invokeMethod('showNotification', {
        'id': DateTime.now().microsecondsSinceEpoch & 0x7fffffff,
        'type': type.name,
        'title': title,
        'body': body,
        'groupId': groupId,
        'groupName': groupName,
        'expenseId': expenseId,
        'isDeveloper': isDeveloper,
      });
    } catch (e) {
      debugPrint('OsNotificationService.showNotification error: $e');
    }
  }

  static Future<void> scheduleNotification({
    required int id,
    required DateTime triggerAt,
    required AppNotificationType type,
    required String title,
    required String body,
    String? groupId,
    String? groupName,
    String? expenseId,
    bool isDeveloper = false,
  }) async {
    if (!shouldShowOsForType(type)) return;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    if (triggerAt.isBefore(DateTime.now())) return;

    try {
      await _channel.invokeMethod('scheduleNotification', {
        'id': id & 0x7fffffff,
        'triggerAtMillis': triggerAt.millisecondsSinceEpoch,
        'type': type.name,
        'title': title,
        'body': body,
        'groupId': groupId,
        'groupName': groupName,
        'expenseId': expenseId,
        'isDeveloper': isDeveloper,
      });
    } catch (e) {
      debugPrint('OsNotificationService.scheduleNotification error: $e');
    }
  }

  static Future<void> cancelAllScheduled() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod('cancelAllScheduled');
    } catch (_) {}
  }
}
