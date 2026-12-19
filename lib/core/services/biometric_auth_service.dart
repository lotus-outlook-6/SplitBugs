import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:splitsbug_app/core/services/app_lock_service.dart';

class BiometricSupportInfo {
  final bool available;
  final bool enrolled;
  final String reason;

  const BiometricSupportInfo({
    required this.available,
    required this.enrolled,
    required this.reason,
  });

  bool get canUse => available && enrolled;
}

class BiometricAuthResult {
  final bool success;
  final bool cancelled;
  final String? error;

  const BiometricAuthResult({
    required this.success,
    required this.cancelled,
    this.error,
  });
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

  static Future<void> cancel() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    try {
      await _channel.invokeMethod('cancelAuthentication');
    } catch (_) {}
  }
}
