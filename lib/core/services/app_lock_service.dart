import 'package:splitsbug_app/core/services/crypto_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';

class AppLockService {
  static const int maxFailedAttempts = 5;
  static int failedAttempts = 0;
  static int? _pausedTimestamp;
  static bool isUnlockingToSplash = false;

  /// Whether the app is currently in a locked state requiring passcode entry.
  /// Initialized to true on cold starts if app lock is enabled.
  static bool _isLocked = true;

  static bool get isLocked {
    if (!isAppLockEnabled()) {
      return false;
    }
    return _isLocked;
  }

  static void setLocked(bool locked) {
    _isLocked = locked;
  }

  static bool isAppLockEnabled() {
    return StorageService.getBool('app_lock_enabled') ?? false;
  }

  static String? getPasscode() {
    final raw = StorageService.getString('app_lock_passcode');
    if (raw == null || raw.isEmpty) return null;
    final decrypted = CryptoService.decrypt(raw);
    return decrypted.isEmpty ? null : decrypted;
  }

  static Future<void> setPasscode(String code) async {
    await StorageService.setString('app_lock_passcode', CryptoService.encrypt(code));
  }

  static String getTimerOption() {
    return StorageService.getString('app_lock_timer') ?? 'After 5 minutes';
  }

  static void onAppPaused() {
    _pausedTimestamp = DateTime.now().millisecondsSinceEpoch;
    StorageService.setInt('app_lock_paused_timestamp', _pausedTimestamp!);
  }

  static bool shouldLockOnResume() {
    if (!isAppLockEnabled()) {
      return false;
    }
    if (_isLocked) {
      return true;
    }

    final timer = getTimerOption();
    if (timer.startsWith('Immediately')) {
      return true;
    }

    final paused = _pausedTimestamp ?? StorageService.getInt('app_lock_paused_timestamp');
    if (paused == null) {
      return true;
    }

    final elapsedMs = DateTime.now().millisecondsSinceEpoch - paused;
    int thresholdMs = 0;
    if (timer.contains('5 min')) {
      thresholdMs = 5 * 60 * 1000;
    } else if (timer.contains('10 min')) {
      thresholdMs = 10 * 60 * 1000;
    } else if (timer.contains('30 min')) {
      thresholdMs = 30 * 60 * 1000;
    }

    return elapsedMs >= thresholdMs;
  }

  static void lock() {
    if (isAppLockEnabled()) {
      _isLocked = true;
    }
  }

  static void unlock() {
    _isLocked = false;
    failedAttempts = 0;
    _pausedTimestamp = null;
    StorageService.remove('app_lock_paused_timestamp');
  }

  static bool verifyPasscode(String entered) {
    final actual = getPasscode();
    return actual != null && actual == entered;
  }

  static Future<void> handleMaxAttemptsExceeded() async {
    // Log out user
    await StorageService.setBool('is_logged_in', false);
    await StorageService.setBool('is_logged_out', true);

    // Disable app lock, but remember it was auto-disabled so it turns back on upon successful login
    await StorageService.setBool('app_lock_enabled', false);
    await StorageService.setBool('app_lock_was_auto_disabled', true);

    _isLocked = false;
    failedAttempts = 0;
    isUnlockingToSplash = false;
  }

  static void reset() {
    _isLocked = false;
    failedAttempts = 0;
    _pausedTimestamp = null;
    isUnlockingToSplash = false;
  }
}
