import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';

/// Centralized audio and haptic feedback controller backed by user preferences.
class FeedbackService {
  FeedbackService._();

  static const String soundEnabledKey = 'sound_effects_enabled';
  static const String hapticsEnabledKey = 'haptic_feedback_enabled';

  static AudioPlayer? _player;
  static AudioPlayer? _tapPlayer;

  static AudioPlayer _getPlayer() {
    return _player ??= AudioPlayer();
  }

  static AudioPlayer _getTapPlayer() {
    if (_tapPlayer == null) {
      _tapPlayer = AudioPlayer();
      if (!kIsWeb) {
        _tapPlayer!.setPlayerMode(PlayerMode.lowLatency).catchError((_) {});
      }
    }
    return _tapPlayer!;
  }

  /// Whether UI sound effects are enabled (defaults to `true`).
  static bool get isSoundEnabled {
    try {
      return StorageService.getBool(soundEnabledKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  /// Whether haptic vibrations are enabled (defaults to `true`).
  static bool get isHapticsEnabled {
    try {
      return StorageService.getBool(hapticsEnabledKey) ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<void> setSoundEnabled(bool enabled) async {
    await StorageService.setBool(soundEnabledKey, enabled);
  }

  static Future<void> setHapticsEnabled(bool enabled) async {
    await StorageService.setBool(hapticsEnabledKey, enabled);
  }

  static Future<void> _playAsset(String assetPath) async {
    if (!isSoundEnabled) return;
    try {
      final player = _getPlayer();
      await player.stop();
      await player.play(AssetSource(assetPath));
    } catch (e) {
      debugPrint('FeedbackService audio error ($assetPath): $e');
    }
  }

  /// Plays a crisp Android-style button tap click sound when enabled.
  static void playTapSound() {
    if (!isSoundEnabled) return;
    Future<void>(() async {
      try {
        final player = _getTapPlayer();
        await player.stop();
        await player.play(AssetSource('sounds/tap_click.wav'));
      } catch (e) {
        debugPrint('FeedbackService tap sound error: $e');
        try {
          SystemSound.play(SystemSoundType.click);
        } catch (_) {}
      }
    });
  }

  static void _triggerLightHaptic() {
    if (!isHapticsEnabled) return;
    if (defaultTargetPlatform == TargetPlatform.android) {
      HapticFeedback.vibrate();
    } else {
      HapticFeedback.lightImpact();
    }
  }

  static void _triggerMediumHaptic() {
    if (!isHapticsEnabled) return;
    if (defaultTargetPlatform == TargetPlatform.android) {
      HapticFeedback.vibrate();
    } else {
      HapticFeedback.mediumImpact();
    }
  }

  static void lightImpact() {
    playTapSound();
    _triggerLightHaptic();
  }

  static void selectionClick() {
    playTapSound();
    if (!isHapticsEnabled) return;
    if (defaultTargetPlatform == TargetPlatform.android) {
      HapticFeedback.vibrate();
    } else {
      HapticFeedback.selectionClick();
    }
  }

  static void mediumImpact() {
    playTapSound();
    _triggerMediumHaptic();
  }

  static void heavyImpact() {
    if (!isHapticsEnabled) return;
    HapticFeedback.heavyImpact();
  }

  /// Plays the cash/payment spend chime and medium haptic when an expense is added.
  static void playExpenseAdded() {
    _triggerMediumHaptic();
    _playAsset('sounds/expense_cash.wav');
  }

  /// Plays the settlement tick sound and dual haptic pulse.
  static void playSettledUp() {
    _triggerMediumHaptic();
    _playAsset('sounds/tick.wav');
    Future.delayed(const Duration(milliseconds: 300), heavyImpact);
  }

  /// Plays a gentle two-tone notification chime with light haptic.
  static void playNotificationChime() {
    _triggerLightHaptic();
    _playAsset('sounds/notification_chime.wav');
  }
}
