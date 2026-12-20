import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/services/user_account_service.dart';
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
  static Map<String, dynamic>? _pendingTapPayload;

  static Stream<Map<String, dynamic>> get onNotificationTap => _tapStreamController.stream;
  static Stream<Map<String, dynamic>> get onInlineReply => _replyStreamController.stream;

  /// Returns and clears any notification tap received while `MainScreen` was
  /// unmounted (e.g. cold launch behind `/app-lock` or background lock screen).
  static Map<String, dynamic>? consumePendingTap() {
    final pending = _pendingTapPayload;
    _pendingTapPayload = null;
    return pending;
  }

  static Future<void> init() async {
    if (_initialized) return;
    _initialized = true;
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;

    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onNotificationTap') {
        final args = call.arguments;
        if (args is Map) {
          final map = Map<String, dynamic>.from(args);
          _pendingTapPayload = map;
          _tapStreamController.add(map);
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
        final map = Map<String, dynamic>.from(initial);
        _pendingTapPayload = map;
        Future.delayed(const Duration(milliseconds: 500), () {
          if (_pendingTapPayload != null) {
            _tapStreamController.add(map);
          }
        });
      }
    } catch (_) {}
  }

  static Future<List<Map<String, dynamic>>> drainPendingInlineReplies() async {
    final combined = <Map<String, dynamic>>[];

    // Drain any account-scoped replies stashed during an earlier mismatched-user session
    final scopedQueueKey = UserAccountService.scopedKey('pending_inline_replies_v1');
    final stashed = StorageService.getList(scopedQueueKey);
    if (stashed != null && stashed.isNotEmpty) {
      combined.addAll(
        stashed.whereType<Map>().map((m) => Map<String, dynamic>.from(m)),
      );
      await StorageService.remove(scopedQueueKey);
    }

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        final raw = await _channel.invokeMethod<List<dynamic>>('getPendingInlineReplies');
        if (raw != null) {
          combined.addAll(
            raw.whereType<Map>().map((m) => Map<String, dynamic>.from(m)),
          );
        }
      } catch (_) {}
    }

    return combined;
  }

  /// Holds an inline reply in the target user's scoped queue if a different
  /// account happens to be active when Android delivers the notification reply.
  static Future<void> stashInlineReplyForUser(
    String targetUser,
    Map<String, dynamic> payload,
  ) async {
    if (targetUser.isEmpty) return;
    final key = UserAccountService.scopedKeyForEmail(
      targetUser,
      'pending_inline_replies_v1',
    );
    final existing = StorageService.getList(key)?.whereType<Map>().map(
              (m) => Map<String, dynamic>.from(m),
            ).toList() ??
        <Map<String, dynamic>>[];
    existing.add(payload);
    await StorageService.setList(key, existing);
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
        'targetUser': UserAccountService.activeScope,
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
        'targetUser': UserAccountService.activeScope,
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
