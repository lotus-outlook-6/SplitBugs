import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';

/// Centralized audio and haptic feedback controller backed by user preferences.
/// Uses Android native `SoundPool` + `Vibrator` (`com.splitsbug/feedback`) for
/// zero-latency polyphonic tap clicks paired consistently with medium vibration.
class FeedbackService {
  FeedbackService._();

  static const String soundEnabledKey = 'sound_effects_enabled';
  static const String hapticsEnabledKey = 'haptic_feedback_enabled';
  static const MethodChannel _channel = MethodChannel('com.splitsbug/feedback');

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

  static void _triggerMediumVibration() {
    if (!isHapticsEnabled) return;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _channel.invokeMethod('vibrateMedium').catchError((_) {
        HapticFeedback.mediumImpact();
      });
    } else {
      HapticFeedback.mediumImpact();
    }
  }

  /// Dispatches zero-latency tap audio (Android `SoundPool`) + medium vibration
  /// together so rapid taps never clip or lag behind.
  static void _triggerTap({required bool sound, required bool haptic}) {
    final wantsSound = sound && isSoundEnabled;
    final wantsHaptic = haptic && isHapticsEnabled;
    if (!wantsSound && !wantsHaptic) return;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _channel.invokeMethod<bool>('triggerTap', {
        'sound': wantsSound,
        'haptic': wantsHaptic,
      }).then((playedNative) {
        if (wantsSound && playedNative != true) {
          _playFallbackTapSound();
        }
      }).catchError((_) {
        if (wantsSound) _playFallbackTapSound();
        if (wantsHaptic) HapticFeedback.mediumImpact();
      });
      return;
    }

    if (wantsSound) _playFallbackTapSound();
    if (wantsHaptic) HapticFeedback.mediumImpact();
  }

  static void _playFallbackTapSound() {
    Future<void>(() async {
      try {
        final player = _getTapPlayer();
        await player.play(AssetSource('sounds/tap_click.wav'));
      } catch (_) {
        try {
          SystemSound.play(SystemSoundType.click);
        } catch (_) {}
      }
    });
  }

  /// Plays tap click sound (with medium vibration when Haptics is enabled).
  static void playTapSound() {
    _triggerTap(sound: true, haptic: false);
  }

  static void lightImpact() {
    _triggerTap(sound: true, haptic: true);
  }

  static void selectionClick() {
    _triggerTap(sound: true, haptic: true);
  }

  static void mediumImpact() {
    _triggerTap(sound: true, haptic: true);
  }

  static void heavyImpact() {
    _triggerMediumVibration();
  }

  /// Plays the cash/payment spend chime and medium haptic when an expense is added.
  static void playExpenseAdded() {
    _triggerMediumVibration();
    _playAsset('sounds/expense_cash.wav');
  }

  /// Plays the settlement tick sound and dual medium haptic pulse.
  static void playSettledUp() {
    _triggerMediumVibration();
    _playAsset('sounds/tick.wav');
    Future.delayed(const Duration(milliseconds: 300), _triggerMediumVibration);
  }

  /// Plays a gentle three-note notification chime paired with medium vibration.
  static void playNotificationChime() {
    _triggerMediumVibration();
    _playAsset('sounds/notification_chime.wav');
  }
}
