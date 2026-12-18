import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';

/// Multi-user credential & scoped storage registry.
/// Ensures each user's groups, activities, notifications, and seeded pools
/// remain isolated by email while preserving login across resets of app data.
class UserAccountService {
  UserAccountService._();

  static const String _usersMapKey = 'registered_users_v1';
  static const String _activeEmailKey = 'active_user_email';

  static String normalizeEmail(String email) => email.trim().toLowerCase();

  /// Returns the clean account prefix preserving `@` (e.g. `testmac@gmail.com`).
  static String get activeScope {
    final email = StorageService.getString(_activeEmailKey) ??
        StorageService.getString('user_email') ??
        'default';
    final normalized = normalizeEmail(email);
    if (normalized.isEmpty) return 'default';
    return normalized;
  }

  static String scopedKey(String baseKey) => 'acct_${activeScope}__$baseKey';

  static Map<String, Map<String, dynamic>> _loadUsersMap() {
    final raw = StorageService.getString(_usersMapKey);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (key, value) => MapEntry(key, Map<String, dynamic>.from(value as Map)),
      );
    } catch (e) {
      debugPrint('UserAccountService load error: $e');
      return {};
    }
  }

  static Future<void> _saveUsersMap(Map<String, Map<String, dynamic>> map) async {
    await StorageService.setString(_usersMapKey, jsonEncode(map));
  }

  /// Ensures legacy single-user installs are registered inside `registered_users_v1`
  /// and migrates legacy unscoped groups/activities/notifications once.
  static Future<void> ensureLegacyUserMigrated() async {
    final email = StorageService.getString('user_email');
    final password = StorageService.getString('user_password');
    if (email == null || email.trim().isEmpty || password == null) return;

    final normalized = normalizeEmail(email);
    final users = _loadUsersMap();
    if (!users.containsKey(normalized)) {
      users[normalized] = {
        'name': StorageService.getString('user_name') ?? '',
        'email': email.trim(),
        'dob': StorageService.getString('user_dob') ?? '',
        'phone': StorageService.getString('user_phone') ?? '',
        'password': password,
        'pfpBase64': StorageService.getString('user_pfp_base64') ?? '',
        'pfpColor': StorageService.getString('user_pfp_color') ?? '',
      };
      await _saveUsersMap(users);
    }

    if ((StorageService.getString(_activeEmailKey) ?? '').isEmpty) {
      await StorageService.setString(_activeEmailKey, normalized);
    }

    // Migrate `%40` keys from earlier scoped builds -> clean `@` keys
    final encodedScope = Uri.encodeComponent(normalized);
    if (encodedScope != normalized) {
      for (final base in [
        'saved_groups',
        'global_activity',
        'in_app_notifications',
        'dev_seeded_pool_indices',
        'dev_test_group_id',
        'last_reminder_day_map',
      ]) {
        final oldKey = 'acct_${encodedScope}__$base';
        final newKey = scopedKey(base);
        final oldVal = StorageService.getString(oldKey);
        if (oldVal != null && StorageService.getString(newKey) == null) {
          await StorageService.setString(newKey, oldVal);
        }
        if (oldVal != null) {
          await StorageService.remove(oldKey);
        }
      }
    }

    // One-time migration of legacy unscoped lists into the active user's scope
    final scopedGroupsKey = scopedKey('saved_groups');
    final legacyGroups = StorageService.getString('saved_groups');
    if (legacyGroups != null && StorageService.getString(scopedGroupsKey) == null) {
      await StorageService.setString(scopedGroupsKey, legacyGroups);
    }

    final scopedActKey = scopedKey('global_activity');
    final legacyAct = StorageService.getString('global_activity');
    if (legacyAct != null && StorageService.getString(scopedActKey) == null) {
      await StorageService.setString(scopedActKey, legacyAct);
    }

    final scopedNotifKey = scopedKey('in_app_notifications_v1');
    final legacyNotif = StorageService.getString('in_app_notifications_v1');
    if (legacyNotif != null && StorageService.getString(scopedNotifKey) == null) {
      await StorageService.setString(scopedNotifKey, legacyNotif);
    }
  }

  /// Registers or updates a user account on sign up and switches scope to them.
  static Future<void> registerUser({
    required String name,
    required String email,
    required String dob,
    required String phone,
    required String password,
    String pfpBase64 = '',
    String pfpColor = '',
  }) async {
    await ensureLegacyUserMigrated();
    final normalized = normalizeEmail(email);
    final users = _loadUsersMap();
    users[normalized] = {
      'name': name.trim(),
      'email': email.trim(),
      'dob': dob.trim(),
      'phone': phone.trim(),
      'password': password,
      'pfpBase64': pfpBase64,
      'pfpColor': pfpColor,
    };
    await _saveUsersMap(users);
    await activateUserSession(users[normalized]!);
  }

  /// Authenticates an email + password against registered users and activates their scope.
  static Future<bool> authenticateAndActivate(String email, String password) async {
    await ensureLegacyUserMigrated();
    final normalized = normalizeEmail(email);
    final users = _loadUsersMap();
    final user = users[normalized];
    if (user == null) return false;
    if ((user['password']?.toString() ?? '') != password) return false;

    await activateUserSession(user);
    return true;
  }

  static Future<void> activateUserSession(Map<String, dynamic> user) async {
    final normalized = normalizeEmail(user['email']?.toString() ?? '');
    await StorageService.setString(_activeEmailKey, normalized);
    await StorageService.setString('user_name', user['name']?.toString() ?? '');
    await StorageService.setString('user_email', user['email']?.toString() ?? '');
    await StorageService.setString('user_dob', user['dob']?.toString() ?? '');
    await StorageService.setString('user_phone', user['phone']?.toString() ?? '');
    await StorageService.setString('user_password', user['password']?.toString() ?? '');
    await StorageService.setString('user_pfp_base64', user['pfpBase64']?.toString() ?? '');
    await StorageService.setString('user_pfp_color', user['pfpColor']?.toString() ?? '');
  }

  /// Keeps `registered_users_v1` in sync whenever profile or password changes.
  static Future<void> syncActiveUserProfile() async {
    final email = StorageService.getString('user_email');
    if (email == null || email.trim().isEmpty) return;
    final normalized = normalizeEmail(email);
    final users = _loadUsersMap();
    final existing = users[normalized] ?? <String, dynamic>{};
    users[normalized] = {
      ...existing,
      'name': StorageService.getString('user_name') ?? existing['name'] ?? '',
      'email': email.trim(),
      'dob': StorageService.getString('user_dob') ?? existing['dob'] ?? '',
      'phone': StorageService.getString('user_phone') ?? existing['phone'] ?? '',
      'password': StorageService.getString('user_password') ?? existing['password'] ?? '',
      'pfpBase64': StorageService.getString('user_pfp_base64') ?? existing['pfpBase64'] ?? '',
      'pfpColor': StorageService.getString('user_pfp_color') ?? existing['pfpColor'] ?? '',
    };
    await _saveUsersMap(users);
  }

  /// Removes the currently active user's account + scoped data (used on Account Deletion).
  static Future<void> deleteActiveUserCompletely() async {
    final email = StorageService.getString('user_email') ?? '';
    final normalized = normalizeEmail(email);
    final users = _loadUsersMap();
    users.remove(normalized);
    await _saveUsersMap(users);

    await resetActiveUserAppData();

    for (final key in [
      _activeEmailKey,
      'user_name',
      'user_email',
      'user_dob',
      'user_phone',
      'user_password',
      'user_pfp_base64',
      'user_pfp_color',
      'is_logged_in',
      'has_logged_in_once',
      'is_logged_out',
    ]) {
      await StorageService.remove(key);
    }
  }

  /// Clears ONLY the current user's groups, activities, notifications, and seeded
  /// developer pool without logging the user out or affecting other user accounts.
  static Future<void> resetActiveUserAppData() async {
    await StorageService.remove(scopedKey('saved_groups'));
    await StorageService.remove(scopedKey('global_activity'));
    await StorageService.remove(scopedKey('in_app_notifications_v1'));
    await StorageService.remove(scopedKey('dev_seeded_pool_indices'));
    await StorageService.remove(scopedKey('dev_test_group_id'));
    await StorageService.remove('saved_groups');
    await StorageService.remove('global_activity');
    await StorageService.remove('in_app_notifications_v1');
  }
}
