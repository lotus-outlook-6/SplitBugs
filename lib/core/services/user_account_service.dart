import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:splitsbug_app/core/services/crypto_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/utils/color_utils.dart';

/// Multi-user credential & scoped storage registry.
/// Ensures each user's groups, activities, notifications, and seeded pools
/// remain isolated by email while encrypting passwords & app passcodes locally.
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

  static String scopedKeyForEmail(String email, String baseKey) {
    final normalized = normalizeEmail(email);
    final scope = normalized.isEmpty ? 'default' : normalized;
    return 'acct_${scope}__$baseKey';
  }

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

  static String defaultPfpColorForName(String name) {
    return ColorUtils.getColorForString(name.isEmpty ? 'User' : name)
        .toARGB32()
        .toString();
  }

  /// Ensures legacy installs are migrated:
  /// - registers user inside `registered_users_v1`
  /// - migrates `%40` keys -> `@` keys
  /// - encrypts plaintext `user_password` & `app_lock_passcode`
  /// - backfills missing `user_pfp_color`
  static Future<void> ensureLegacyUserMigrated() async {
    final rawPasscode = StorageService.getString('app_lock_passcode');
    if (rawPasscode != null && rawPasscode.isNotEmpty && !CryptoService.isEncrypted(rawPasscode)) {
      await StorageService.setString('app_lock_passcode', CryptoService.encrypt(rawPasscode));
    }

    final email = StorageService.getString('user_email');
    final rawPassword = StorageService.getString('user_password');
    if (email == null || email.trim().isEmpty || rawPassword == null) return;

    final encryptedPassword = CryptoService.encrypt(rawPassword);
    if (rawPassword.isNotEmpty && !CryptoService.isEncrypted(rawPassword)) {
      await StorageService.setString('user_password', encryptedPassword);
    }

    final name = StorageService.getString('user_name') ?? '';
    var pfpColor = StorageService.getString('user_pfp_color') ?? '';
    if (pfpColor.isEmpty && name.isNotEmpty) {
      pfpColor = defaultPfpColorForName(name);
      await StorageService.setString('user_pfp_color', pfpColor);
    }

    final normalized = normalizeEmail(email);
    final users = _loadUsersMap();
    if (!users.containsKey(normalized)) {
      users[normalized] = {
        'name': name,
        'email': email.trim(),
        'dob': StorageService.getString('user_dob') ?? '',
        'phone': StorageService.getString('user_phone') ?? '',
        'password': encryptedPassword,
        'pfpBase64': StorageService.getString('user_pfp_base64') ?? '',
        'pfpColor': pfpColor,
      };
      await _saveUsersMap(users);
    } else {
      // Ensure stored user password in map is also encrypted
      final existing = users[normalized]!;
      final existingPw = existing['password']?.toString() ?? '';
      if (existingPw.isNotEmpty && !CryptoService.isEncrypted(existingPw)) {
        existing['password'] = CryptoService.encrypt(existingPw);
        await _saveUsersMap(users);
      }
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

    // One-time migration of legacy global app_lock_* settings into active user scope
    const boolAppLockKeys = [
      'app_lock_enabled',
      'app_lock_biometric_enabled',
      'app_lock_was_auto_disabled',
      'app_lock_biometric_locked_out',
    ];
    for (final k in boolAppLockKeys) {
      final legacyVal = StorageService.getBool(k);
      final target = scopedKey(k);
      if (legacyVal != null) {
        if (StorageService.getBool(target) == null) {
          await StorageService.setBool(target, legacyVal);
        }
        await StorageService.remove(k);
      }
    }
    const stringAppLockKeys = [
      'app_lock_passcode',
      'app_lock_timer',
    ];
    for (final k in stringAppLockKeys) {
      final legacyVal = StorageService.getString(k);
      final target = scopedKey(k);
      if (legacyVal != null) {
        if (StorageService.getString(target) == null) {
          await StorageService.setString(target, legacyVal);
        }
        await StorageService.remove(k);
      }
    }
    const intAppLockKeys = [
      'app_lock_paused_timestamp',
      'app_lock_biometric_lockout_at',
      'app_lock_biometric_pin_reset_at',
    ];
    for (final k in intAppLockKeys) {
      final legacyVal = StorageService.getInt(k);
      final target = scopedKey(k);
      if (legacyVal != null) {
        if (StorageService.getInt(target) == null) {
          await StorageService.setInt(target, legacyVal);
        }
        await StorageService.remove(k);
      }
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
    final effectiveColor = pfpColor.isNotEmpty ? pfpColor : defaultPfpColorForName(name);
    final users = _loadUsersMap();
    users[normalized] = {
      'name': name.trim(),
      'email': email.trim(),
      'dob': dob.trim(),
      'phone': phone.trim(),
      'password': CryptoService.encrypt(password),
      'pfpBase64': pfpBase64,
      'pfpColor': effectiveColor,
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
    final storedPlain = CryptoService.decrypt(user['password']?.toString() ?? '');
    if (storedPlain != password) return false;

    await activateUserSession(user);
    return true;
  }

  static Future<void> activateUserSession(Map<String, dynamic> user) async {
    final normalized = normalizeEmail(user['email']?.toString() ?? '');
    final name = user['name']?.toString() ?? '';
    var pfpColor = user['pfpColor']?.toString() ?? '';
    if (pfpColor.isEmpty && name.isNotEmpty) {
      pfpColor = defaultPfpColorForName(name);
    }
    final storedPw = user['password']?.toString() ?? '';
    final encPw = storedPw.isNotEmpty ? CryptoService.encrypt(CryptoService.decrypt(storedPw)) : '';

    await StorageService.setString(_activeEmailKey, normalized);
    await StorageService.setString('user_name', name);
    await StorageService.setString('user_email', user['email']?.toString() ?? '');
    await StorageService.setString('user_dob', user['dob']?.toString() ?? '');
    await StorageService.setString('user_phone', user['phone']?.toString() ?? '');
    await StorageService.setString('user_password', encPw);
    await StorageService.setString('user_pfp_base64', user['pfpBase64']?.toString() ?? '');
    await StorageService.setString('user_pfp_color', pfpColor);
  }

  /// Keeps `registered_users_v1` in sync whenever profile or password changes.
  static Future<void> syncActiveUserProfile() async {
    final email = StorageService.getString('user_email');
    if (email == null || email.trim().isEmpty) return;
    final normalized = normalizeEmail(email);
    final users = _loadUsersMap();
    final existing = users[normalized] ?? <String, dynamic>{};
    final name = StorageService.getString('user_name') ?? existing['name']?.toString() ?? '';
    var pfpColor = StorageService.getString('user_pfp_color') ?? existing['pfpColor']?.toString() ?? '';
    if (pfpColor.isEmpty && name.isNotEmpty) {
      pfpColor = defaultPfpColorForName(name);
      await StorageService.setString('user_pfp_color', pfpColor);
    }
    final currentPw = StorageService.getString('user_password') ?? existing['password']?.toString() ?? '';
    final encPw = currentPw.isNotEmpty ? CryptoService.encrypt(CryptoService.decrypt(currentPw)) : '';

    users[normalized] = {
      ...existing,
      'name': name,
      'email': email.trim(),
      'dob': StorageService.getString('user_dob') ?? existing['dob'] ?? '',
      'phone': StorageService.getString('user_phone') ?? existing['phone'] ?? '',
      'password': encPw,
      'pfpBase64': StorageService.getString('user_pfp_base64') ?? existing['pfpBase64'] ?? '',
      'pfpColor': pfpColor,
    };
    await _saveUsersMap(users);
  }

  /// Verifies [candidate] against the active account's encrypted password.
  static bool verifyActivePassword(String candidate) {
    final stored = StorageService.getString('user_password');
    if (stored == null || stored.isEmpty) return false;
    return CryptoService.decrypt(stored) == candidate;
  }

  /// Stores a new password encrypted for the active user.
  static Future<void> setActivePassword(String newPassword) async {
    await StorageService.setString('user_password', CryptoService.encrypt(newPassword));
    await syncActiveUserProfile();
  }

  /// Removes the currently active user's account + scoped data (used on Account Deletion).
  static Future<void> deleteActiveUserCompletely() async {
    final email = StorageService.getString('user_email') ?? '';
    final normalized = normalizeEmail(email);
    final users = _loadUsersMap();
    users.remove(normalized);
    await _saveUsersMap(users);

    await resetActiveUserAppData();

    for (final base in [
      'app_lock_enabled',
      'app_lock_passcode',
      'app_lock_biometric_enabled',
      'app_lock_timer',
      'app_lock_paused_timestamp',
      'app_lock_was_auto_disabled',
      'app_lock_biometric_locked_out',
      'app_lock_biometric_lockout_at',
      'app_lock_biometric_pin_reset_at',
      'overdue_daily_slots_v1',
      'pending_inline_replies_v1',
    ]) {
      await StorageService.remove(scopedKey(base));
    }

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
    await StorageService.remove(scopedKey('in_app_notifications'));
    await StorageService.remove(scopedKey('in_app_notifications_v1'));
    await StorageService.remove(scopedKey('dev_seeded_pool_indices'));
    await StorageService.remove(scopedKey('dev_test_group_id'));
    await StorageService.remove('saved_groups');
    await StorageService.remove('global_activity');
    await StorageService.remove('in_app_notifications_v1');
  }
}
