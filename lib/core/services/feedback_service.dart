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

  static DateTime? _lastHapticAt;

  static bool _canFireHapticNow({bool overrideCooldown = false}) {
    final now = DateTime.now();
    if (!overrideCooldown &&
        _lastHapticAt != null &&
        now.difference(_lastHapticAt!).inMilliseconds < 45) {
      return false;
    }
    _lastHapticAt = now;
    return true;
  }

  static void _triggerVibration(String strength) {
    if (!isHapticsEnabled ||
        !_canFireHapticNow(overrideCooldown: strength == 'heavy')) {
      return;
    }
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _channel.invokeMethod<bool>('vibrateWithStrength', {
        'strength': strength,
      }).then((ok) {
        if (ok != true) {
          strength == 'heavy'
              ? HapticFeedback.heavyImpact()
              : HapticFeedback.vibrate();
        }
      }).catchError((_) {
        strength == 'heavy'
            ? HapticFeedback.heavyImpact()
            : HapticFeedback.vibrate();
      });
    } else {
      if (strength == 'heavy' || strength == 'strong') {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.mediumImpact();
      }
    }
  }

  /// Dispatches zero-latency tap audio (Android `SoundPool`) + tiered vibration
  /// together so rapid taps never clip or lag behind.
  static void _triggerTap({
    required bool sound,
    required bool haptic,
    String strength = 'medium',
  }) {
    final wantsSound = sound && isSoundEnabled;
    final wantsHaptic = haptic &&
        isHapticsEnabled &&
        _canFireHapticNow(overrideCooldown: strength == 'heavy');
    if (!wantsSound && !wantsHaptic) return;

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _channel.invokeMethod<dynamic>('triggerTap', {
        'sound': wantsSound,
        'haptic': wantsHaptic,
        'strength': strength,
      }).then((res) {
        final map = res is Map ? res : null;
        final playedSound = map?['sound'] == true;
        final playedHaptic = map?['haptic'] == true;
        if (wantsSound && !playedSound) {
          _playFallbackTapSound();
        }
        if (wantsHaptic && !playedHaptic) {
          strength == 'heavy'
              ? HapticFeedback.heavyImpact()
              : HapticFeedback.vibrate();
        }
      }).catchError((_) {
        if (wantsSound) _playFallbackTapSound();
        if (wantsHaptic) {
          strength == 'heavy'
              ? HapticFeedback.heavyImpact()
              : HapticFeedback.vibrate();
        }
      });
      return;
    }

    if (wantsSound) _playFallbackTapSound();
    if (wantsHaptic) {
      if (strength == 'heavy' || strength == 'strong') {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.mediumImpact();
      }
    }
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

  /// Plays tap click sound without vibration.
  static void playTapSound() {
    _triggerTap(sound: true, haptic: false);
  }

  /// Medium tactile click (standard buttons, tiles, chips, filters).
  static void lightImpact() {
    _triggerTap(sound: true, haptic: true, strength: 'medium');
  }

  /// Medium tactile selection click (switches, chips, radio options).
  static void selectionClick() {
    _triggerTap(sound: true, haptic: true, strength: 'medium');
  }

  /// Medium tactile impact (buttons, search controls, copy, menus).
  static void mediumImpact() {
    _triggerTap(sound: true, haptic: true, strength: 'medium');
  }

  /// Strong tactile impact (bottom navigation tabs: Groups, Activity, Settings).
  static void strongImpact() {
    _triggerTap(sound: true, haptic: true, strength: 'strong');
  }

  /// Heavy hard double-pulse tactile impact (destructive red buttons, red
  /// confirmations, creating new group, expense/settlement milestones).
  static void heavyImpact({bool playSound = true}) {
    _triggerTap(sound: playSound, haptic: true, strength: 'heavy');
  }

  /// Plays pure heavy vibration without tap audio.
  static void vibrateSilentHeavy() {
    _triggerVibration('heavy');
  }

  /// Descending triple-pulse cascade (`dup heavy -> dup medium -> dup low`)
  /// when the unlock splash icon expands fullscreen.
  static void playUnlockFinale() {
    if (!isHapticsEnabled) return;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _channel.invokeMethod<bool>('decryptFinale').then((ok) {
        if (ok != true) {
          HapticFeedback.mediumImpact();
        }
      }).catchError((_) {});
    } else if (!kIsWeb) {
      HapticFeedback.mediumImpact();
    }
  }

  /// Plays the cash/payment spend chime paired with heavy milestone vibration.
  static void playExpenseAdded() {
    _triggerVibration('heavy');
    _playAsset('sounds/expense_cash.wav');
  }

  /// Plays the settlement tick sound paired with heavy milestone vibration.
  static void playSettledUp() {
    _triggerVibration('heavy');
    _playAsset('sounds/tick.wav');
  }

  /// Plays a gentle three-note notification chime paired with medium vibration.
  static void playNotificationChime() {
    _triggerVibration('medium');
    _playAsset('sounds/notification_chime.wav');
  }

  static DateTime? _lastDecryptTickAt;
  static DateTime? _lastSplashPulseAt;

  /// Motor-safe micro-haptic tick (`short`, `medium`, or `heavy`) synced to
  /// scrolling cipher text during credential decryption (capped <= ~9 ticks/sec).
  static void playDecryptTick(String tier) {
    if (!isHapticsEnabled) return;
    final now = DateTime.now();
    if (_lastDecryptTickAt != null &&
        now.difference(_lastDecryptTickAt!).inMilliseconds < 105) {
      return;
    }
    _lastDecryptTickAt = now;
    _invokeNativePulse(tier);
  }

  /// Tangible haptic pulse for splash word drops and ticker word transitions
  /// (`60ms` cooldown so every rapid staggered drop lands cleanly).
  static void playSplashPulse(String tier) {
    if (!isHapticsEnabled) return;
    final now = DateTime.now();
    if (_lastSplashPulseAt != null &&
        now.difference(_lastSplashPulseAt!).inMilliseconds < 60) {
      return;
    }
    _lastSplashPulseAt = now;
    _invokeNativePulse('splash_$tier');
  }

  static void _invokeNativePulse(String tier) {
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      _channel.invokeMethod<bool>('decryptTick', {'tier': tier}).then((ok) {
        if (ok != true) {
          tier == 'heavy'
              ? HapticFeedback.heavyImpact()
              : HapticFeedback.selectionClick();
        }
      }).catchError((_) {});
    } else if (!kIsWeb) {
      switch (tier) {
        case 'heavy':
          HapticFeedback.heavyImpact();
          break;
        case 'medium':
          HapticFeedback.mediumImpact();
          break;
        default:
          HapticFeedback.selectionClick();
      }
    }
  }
}
