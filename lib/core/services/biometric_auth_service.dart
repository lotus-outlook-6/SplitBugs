import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:splitsbug_app/core/services/app_lock_service.dart';

class BiometricSupportInfo {
  final bool available;
  final bool enrolled;
  final bool deviceSecure;
  final String reason;

  const BiometricSupportInfo({
    required this.available,
    required this.enrolled,
    this.deviceSecure = false,
    required this.reason,
  });

  bool get canUse => available && enrolled;
}

class BiometricAuthResult {
  final bool success;
  final bool cancelled;
  final bool notSecured;
  final int? errorCode;
  final String? error;

  const BiometricAuthResult({
    required this.success,
    required this.cancelled,
    this.notSecured = false,
    this.errorCode,
    this.error,
  });

  bool get isLockout => errorCode == 7 || errorCode == 9;
}

/// Thin platform wrapper over Android's native `BiometricPrompt` & `BiometricManager`.
class BiometricAuthService {
  BiometricAuthService._();

  static const MethodChannel _channel = MethodChannel('com.splitsbug/biometrics');

  static Future<BiometricSupportInfo> checkSupport() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const BiometricSupportInfo(
        available: false,
        enrolled: false,
        reason: 'unsupported_platform',
      );
    }
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('canAuthenticate');
      return BiometricSupportInfo(
        available: res?['available'] == true,
        enrolled: res?['enrolled'] == true,
        deviceSecure: res?['deviceSecure'] == true,
        reason: res?['reason']?.toString() ?? 'unavailable',
      );
    } catch (_) {
      return const BiometricSupportInfo(
        available: false,
        enrolled: false,
        reason: 'unavailable',
      );
    }
  }

  static Future<BiometricAuthResult> authenticate({
    String title = 'Unlock SplitBugs',
    String subtitle = 'Touch the fingerprint sensor',
    String negativeText = 'Cancel',
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const BiometricAuthResult(
        success: false,
        cancelled: false,
        error: 'Fingerprint unlock is only available on Android devices.',
      );
    }
    AppLockService.beginBiometricAuth();
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('authenticate', {
        'title': title,
        'subtitle': subtitle,
        'negativeText': negativeText,
      });
      return BiometricAuthResult(
        success: res?['success'] == true,
        cancelled: res?['cancelled'] == true,
        errorCode: (res?['errorCode'] as num?)?.toInt(),
        error: res?['error']?.toString(),
      );
    } on PlatformException catch (e) {
      return BiometricAuthResult(
        success: false,
        cancelled: false,
        error: e.message ?? 'Fingerprint authentication failed.',
      );
    } finally {
      AppLockService.endBiometricAuth();
    }
  }

  /// Authenticates using the phone's own lockscreen security (fingerprint OR device PIN/pattern/password).
  static Future<BiometricAuthResult> authenticateDeviceOwner({
    String title = 'Verify Device Owner',
    String subtitle = 'Use your phone fingerprint, PIN, or pattern to reveal',
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return const BiometricAuthResult(
        success: false,
        cancelled: false,
        notSecured: true,
        error: 'This device is not secured. Cannot show the password until the user is verified.',
      );
    }
    AppLockService.beginBiometricAuth();
    try {
      final res = await _channel.invokeMapMethod<String, dynamic>('authenticateDeviceOwner', {
        'title': title,
        'subtitle': subtitle,
      });
      return BiometricAuthResult(
        success: res?['success'] == true,
        cancelled: res?['cancelled'] == true,
        notSecured: res?['notSecured'] == true,
        errorCode: (res?['errorCode'] as num?)?.toInt(),
        error: res?['error']?.toString(),
      );
    } on PlatformException catch (e) {
      return BiometricAuthResult(
        success: false,
        cancelled: false,
        error: e.message ?? 'Device verification failed.',
      );
    } finally {
      AppLockService.endBiometricAuth();
    }
  }

  static Future<void> cancel() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod('cancelAuthentication');
    } catch (_) {}
  }
}
