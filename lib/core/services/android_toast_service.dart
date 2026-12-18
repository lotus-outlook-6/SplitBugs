import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Displays genuine OS-level Android `Toast.makeText` notifications on Android
/// and falls back cleanly to a subtle floating SnackBar on web/desktop.
class AndroidToastService {
  AndroidToastService._();

  static const MethodChannel _channel = MethodChannel('com.splitsbug/toast');

  static Future<void> show(
    BuildContext? context,
    String message,
  ) async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _channel.invokeMethod('showToast', {'message': message});
        return;
      } catch (_) {}
    }

    if (context != null && context.mounted) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.clearSnackBars();
      messenger?.showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(milliseconds: 1600),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// For clipboard copy feedback: suppresses duplicate Toast on Android 13+
  /// where the OS already displays the system clipboard chip automatically.
  static Future<void> showClipboardFeedback(
    BuildContext? context,
    String message,
  ) async {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      try {
        await _channel.invokeMethod('showClipboardToast', {'message': message});
        return;
      } catch (_) {}
    }

    if (context != null && context.mounted) {
      final messenger = ScaffoldMessenger.maybeOf(context);
      messenger?.clearSnackBars();
      messenger?.showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(milliseconds: 1600),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}
