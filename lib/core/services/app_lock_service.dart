import 'package:splitsbug_app/core/services/crypto_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';

class AppLockService {
  static const int maxFailedAttempts = 5;
  static const String biometricEnabledKey = 'app_lock_biometric_enabled';
  static int failedAttempts = 0;
  static int? _pausedTimestamp;
  static bool isUnlockingToSplash = false;
  static bool _isBiometricInProgress = false;

  /// Whether the app is currently in a locked state requiring passcode entry.
  /// Initialized to true on cold starts if app lock is enabled.
  static bool _isLocked = true;

  static bool get isBiometricInProgress => _isBiometricInProgress;

  static void beginBiometricAuth() {
    _isBiometricInProgress = true;
  }

  static void endBiometricAuth() {
    _isBiometricInProgress = false;
  }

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

  static bool isBiometricEnabled() {
    if (!isAppLockEnabled()) return false;
    return StorageService.getBool(biometricEnabledKey) ?? false;
  }

  static Future<void> setBiometricEnabled(bool enabled) async {
    await StorageService.setBool(biometricEnabledKey, enabled);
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
    if (_isBiometricInProgress) return;
    _pausedTimestamp ??= DateTime.now().millisecondsSinceEpoch;
    StorageService.setInt('app_lock_paused_timestamp', _pausedTimestamp!);
  }

  static void clearPauseTimestamp() {
    _pausedTimestamp = null;
    StorageService.remove('app_lock_paused_timestamp');
  }

  static bool shouldLockOnResume() {
    if (!isAppLockEnabled()) {
      return false;
    }
    if (_isBiometricInProgress) {
      return false;
    }
    if (_isLocked) {
      return true;
    }

    final paused = _pausedTimestamp ?? StorageService.getInt('app_lock_paused_timestamp');
    if (paused == null) {
      // Never lock if the app never actually left to the background (e.g. pulling down
      // the Android notification shade or transient system overlay).
      return false;
    }

    final timer = getTimerOption();
    if (timer.startsWith('Immediately')) {
      return true;
    }

    final elapsedMs = DateTime.now().millisecondsSinceEpoch - paused;
    final thresholdMs = getTimeoutDuration().inMilliseconds;
    return elapsedMs >= thresholdMs;
  }

  static Duration getTimeoutDuration() {
    final timer = getTimerOption();
    if (timer.startsWith('Immediately')) {
      return Duration.zero;
    }
    if (timer.contains('10 min')) {
      return const Duration(minutes: 10);
    }
    if (timer.contains('30 min')) {
      return const Duration(minutes: 30);
    }
    return const Duration(minutes: 5);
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
    resetBiometricsAfterPasscode();
  }

  static const String _biometricLockoutAtKey = 'app_lock_biometric_lockout_at';
  static const String _biometricLockedOutKey = 'app_lock_biometric_locked_out';
  static const String _biometricPinResetAtKey =
      'app_lock_biometric_pin_reset_at';

  /// True once Android biometrics fail out / lock out, remaining true across
  /// restarts until the user enters their correct 4-digit app passcode.
  static bool isBiometricLockedOut() {
    return StorageService.getBool(_biometricLockedOutKey) ?? false;
  }

  static void recordBiometricLockout() {
    final now = DateTime.now().millisecondsSinceEpoch;
    StorageService.setBool(_biometricLockedOutKey, true);
    StorageService.setInt(_biometricLockoutAtKey, now);
  }

  /// Called immediately whenever the user enters their correct 4-digit PIN
  /// (either on [AppLockScreen] or in Developer Hub). Re-enables biometric
  /// unlock from this point onward while respecting Android's 30s hardware TEE
  /// cooldown if one was recently triggered.
  static void resetBiometricsAfterPasscode() {
    StorageService.remove(_biometricLockedOutKey);
    StorageService.setInt(
      _biometricPinResetAtKey,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  static void clearBiometricLockout() {
    StorageService.remove(_biometricLockedOutKey);
    StorageService.remove(_biometricLockoutAtKey);
    StorageService.remove(_biometricPinResetAtKey);
  }

  static bool wasBiometricResetByPasscodeRecently() {
    final ts = StorageService.getInt(_biometricPinResetAtKey);
    if (ts == null) return false;
    final elapsed = DateTime.now().millisecondsSinceEpoch - ts;
    if (elapsed >= 36000) {
      StorageService.remove(_biometricPinResetAtKey);
      return false;
    }
    return true;
  }

  static int remainingBiometricHardwareCooldownSeconds() {
    final ts = StorageService.getInt(_biometricLockoutAtKey);
    if (ts == null) return 0;
    final elapsed = DateTime.now().millisecondsSinceEpoch - ts;
    const cooldownMs = 31000;
    if (elapsed >= cooldownMs) {
      StorageService.remove(_biometricLockoutAtKey);
      return 0;
    }
    return ((cooldownMs - elapsed) / 1000).ceil();
  }

  static bool isWithinBiometricLockoutCooldown() {
    return remainingBiometricHardwareCooldownSeconds() > 0;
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
    _isBiometricInProgress = false;
  }
}
