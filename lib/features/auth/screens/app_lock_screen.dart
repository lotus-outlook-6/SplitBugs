import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:splitsbug_app/core/services/app_lock_service.dart';
import 'package:splitsbug_app/core/services/biometric_auth_service.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/utils/color_utils.dart';
import 'package:splitsbug_app/features/main/screens/main_screen.dart';

class AppLockScreen extends StatefulWidget {
  final bool verificationMode;
  final bool autoPromptBiometrics;
  final String verificationTarget;

  const AppLockScreen({
    super.key,
    this.verificationMode = false,
    this.autoPromptBiometrics = true,
    this.verificationTarget = 'password',
  });

  @override
  State<AppLockScreen> createState() => _AppLockScreenState();
}

class _AppLockScreenState extends State<AppLockScreen> with TickerProviderStateMixin {
  String _enteredCode = '';
  String? _errorMessage;
  bool _isUnlocking = false;
  bool _isVerifying = false;
  bool _biometricEnabled = false;
  bool _biometricReady = false;
  bool _biometricLockedOut = false;
  int _biometricCooldownSeconds = 0;
  bool _isBiometricAuthenticating = false;
  int _lastRevealHapticStage = -1;
  Timer? _errorAutoClearTimer;
  Timer? _biometricCooldownTimer;

  late final AnimationController _shakeController;
  late final AnimationController _revealController;
  late final AnimationController _unlockMoveController;
  late final Animation<double> _moveProgress;
  late final Animation<double> _contentFadeOut;

  final FocusNode _keyboardFocusNode = FocusNode();
  final GlobalKey _safeAreaKey = GlobalKey();
  final GlobalKey _logoSlotKey = GlobalKey();
  double? _capturedLogoStartTop;

  late final String _userName;
  late final Uint8List? _pfpBytes;
  late final Color _fallbackAvatarColor;
  late final String _initials;

  @override
  void initState() {
    super.initState();

    _userName = StorageService.getString('user_name') ?? 'User';
    final pfpBase64 = StorageService.getString('user_pfp_base64') ?? '';
    Uint8List? decoded;
    if (pfpBase64.isNotEmpty) {
      try {
        decoded = base64Decode(pfpBase64);
      } catch (_) {
        decoded = null;
      }
    }
    _pfpBytes = decoded;

    final themeColorHex = StorageService.getString('user_pfp_color') ?? '';
    Color? parsedColor;
    if (themeColorHex.isNotEmpty) {
      try {
        parsedColor = Color(int.parse(themeColorHex));
      } catch (_) {}
    }
    _fallbackAvatarColor = parsedColor ?? ColorUtils.getColorForString(_userName);
    _initials = _extractInitials(_userName);

    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _revealController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      value: 0.0,
    );
    _revealController.addListener(_handleRevealHapticTick);
    _unlockMoveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _unlockMoveController.addListener(_handleGlideHapticTick);
    _moveProgress = CurvedAnimation(
      parent: _unlockMoveController,
      curve: Curves.easeInOutCubic,
    );
    _contentFadeOut = Tween<double>(begin: 1.0, end: 0.0).animate(
      CurvedAnimation(
        parent: _unlockMoveController,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
      ),
    );

    _biometricEnabled = AppLockService.isBiometricEnabled();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _keyboardFocusNode.requestFocus();
        _initBiometricsAndAutoPrompt();
      }
    });
  }

  Future<void> _initBiometricsAndAutoPrompt() async {
    if (!_biometricEnabled) return;
    final support = await BiometricAuthService.checkSupport();
    if (!mounted) return;
    final lockedOut = AppLockService.isBiometricLockedOut();
    final hwCooldown = AppLockService.remainingBiometricHardwareCooldownSeconds();
    setState(() {
      _biometricReady = _biometricEnabled && support.canUse;
      _biometricLockedOut = lockedOut;
      _biometricCooldownSeconds = lockedOut ? 0 : hwCooldown;
    });
    if (!_biometricReady) return;

    if (lockedOut) {
      setState(() {
        _errorMessage =
            'Fingerprint disabled after failed attempts. Enter passcode to reset.';
      });
      return;
    }

    if (hwCooldown > 0) {
      _startBiometricCooldownWatcher();
      return;
    }

    if (widget.autoPromptBiometrics &&
        _enteredCode.isEmpty &&
        !_isUnlocking &&
        !_isVerifying &&
        !_isBiometricAuthenticating) {
      await Future.delayed(const Duration(milliseconds: 120));
      if (mounted &&
          widget.autoPromptBiometrics &&
          !_biometricLockedOut &&
          _biometricCooldownSeconds == 0 &&
          _enteredCode.isEmpty &&
          !_isUnlocking &&
          !_isVerifying &&
          !_isBiometricAuthenticating) {
        _triggerFingerprintUnlock();
      }
    }
  }

  void _startBiometricCooldownWatcher() {
    _biometricCooldownTimer?.cancel();
    final initial = AppLockService.remainingBiometricHardwareCooldownSeconds();
    if (initial <= 0) {
      if (mounted) {
        setState(() {
          _biometricCooldownSeconds = 0;
        });
      }
      return;
    }
    setState(() {
      _biometricCooldownSeconds = initial;
      _errorMessage =
          'Phone sensor cooling down (${initial}s). Enter passcode or wait.';
    });
    _biometricCooldownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _biometricLockedOut || _isUnlocking) {
        timer.cancel();
        return;
      }
      final remaining = AppLockService.remainingBiometricHardwareCooldownSeconds();
      if (remaining <= 0) {
        timer.cancel();
        setState(() {
          _biometricCooldownSeconds = 0;
          _errorMessage = null;
        });
        if (_enteredCode.isEmpty && !_isVerifying && !_isBiometricAuthenticating) {
          _triggerFingerprintUnlock();
        }
      } else {
        setState(() {
          _biometricCooldownSeconds = remaining;
          _errorMessage =
              'Phone sensor cooling down (${remaining}s). Enter passcode or wait.';
        });
      }
    });
  }

  void _showTransientBiometricError(String message) {
    _errorAutoClearTimer?.cancel();
    setState(() {
      _errorMessage = message;
    });
    _errorAutoClearTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && _errorMessage == message) {
        setState(() {
          _errorMessage = null;
        });
      }
    });
  }

  void _handleRevealHapticTick() {
    if (_revealController.status != AnimationStatus.forward) return;
    final v = _revealController.value;
    int stage = -1;
    if (v >= 0.78) {
      stage = 2;
    } else if (v >= 0.45) {
      stage = 1;
    } else if (v >= 0.15) {
      stage = 0;
    }
    if (stage > _lastRevealHapticStage) {
      _lastRevealHapticStage = stage;
      FeedbackService.playDecryptTick(stage == 2 ? 'medium' : 'short');
    }
  }

  void _handleGlideHapticTick() {
    // Heavy glide vibration is fired once when downward move starts
  }

  Future<void> _triggerFingerprintUnlock() async {
    if (!_biometricEnabled ||
        !_biometricReady ||
        _isUnlocking ||
        _isVerifying ||
        _isBiometricAuthenticating) {
      return;
    }
    if (_biometricLockedOut || AppLockService.isBiometricLockedOut()) {
      FeedbackService.heavyImpact();
      setState(() {
        _biometricLockedOut = true;
        _errorMessage =
            'Fingerprint disabled. Enter your passcode to unlock and reset it.';
      });
      return;
    }
    final hwCooldown = AppLockService.remainingBiometricHardwareCooldownSeconds();
    if (hwCooldown > 0) {
      FeedbackService.lightImpact();
      _startBiometricCooldownWatcher();
      return;
    }
    _errorAutoClearTimer?.cancel();
    setState(() {
      _isBiometricAuthenticating = true;
      _errorMessage = null;
    });
    final res = await BiometricAuthService.authenticate(
      title: 'Unlock SplitBugs',
      subtitle: 'Touch the fingerprint sensor to unlock',
      negativeText: 'Use PIN',
    );
    if (!mounted) return;
    setState(() {
      _isBiometricAuthenticating = false;
    });
    if (res.success) {
      _biometricCooldownTimer?.cancel();
      AppLockService.clearBiometricLockout();
      await _performUnlockSequence();
    } else if (!res.cancelled && res.error != null) {
      FeedbackService.heavyImpact();
      if (res.isLockout && AppLockService.wasBiometricResetByPasscodeRecently()) {
        AppLockService.recordBiometricLockout();
        AppLockService.resetBiometricsAfterPasscode();
        _startBiometricCooldownWatcher();
      } else {
        AppLockService.recordBiometricLockout();
        _biometricCooldownTimer?.cancel();
        setState(() {
          _biometricLockedOut = true;
          _biometricCooldownSeconds = 0;
        });
        _showTransientBiometricError(
          '${res.error!} Enter passcode to reset fingerprint.',
        );
      }
    }
  }

  String _extractInitials(String name) {
    final cleanName = name.replaceAll(RegExp(r'\s*\([Yy]ou\)\s*'), '').trim();
    if (cleanName.isEmpty) return 'U';
    final parts = cleanName.split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) return parts[0].substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1).toUpperCase()}${parts.last.substring(0, 1).toUpperCase()}';
  }

  @override
  void dispose() {
    _errorAutoClearTimer?.cancel();
    _biometricCooldownTimer?.cancel();
    if (_isBiometricAuthenticating) {
      BiometricAuthService.cancel();
    }
    _revealController.removeListener(_handleRevealHapticTick);
    _unlockMoveController.removeListener(_handleGlideHapticTick);
    _shakeController.dispose();
    _revealController.dispose();
    _unlockMoveController.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  void _onDigitPressed(String digit) {
    if (_isUnlocking || _isVerifying) return;
    if (_enteredCode.length < 4) {
      _errorAutoClearTimer?.cancel();
      FeedbackService.selectionClick();
      setState(() {
        _enteredCode += digit;
        _errorMessage = null;
      });
      if (_enteredCode.length == 4) {
        _verifyCode();
      }
    }
  }

  void _onDeletePressed() {
    if (_isUnlocking || _isVerifying) return;
    if (_enteredCode.isNotEmpty) {
      FeedbackService.selectionClick();
      setState(() {
        _enteredCode = _enteredCode.substring(0, _enteredCode.length - 1);
        _errorMessage = null;
      });
    }
  }

  double? _measureLogoStartTop() {
    final safeBox = _safeAreaKey.currentContext?.findRenderObject() as RenderBox?;
    final logoBox = _logoSlotKey.currentContext?.findRenderObject() as RenderBox?;
    if (safeBox == null || logoBox == null) return null;
    final logoGlobal = logoBox.localToGlobal(Offset.zero);
    final safeLocal = safeBox.globalToLocal(logoGlobal);
    return safeLocal.dy;
  }

  Future<void> _performUnlockSequence() async {
    if (_isUnlocking) return;
    _isVerifying = true;
    _lastRevealHapticStage = -1;
    // Slower circular wipe transition once verified
    await _revealController.animateTo(
      1.0,
      duration: const Duration(milliseconds: 650),
      curve: Curves.easeInOutCubic,
    );
    if (!mounted) return;
    FeedbackService.playDecryptTick('heavy');
    // Brief pause so the completed unlock card/logo settles cleanly
    await Future.delayed(const Duration(milliseconds: 140));
    if (!mounted) return;
    if (widget.verificationMode) {
      AppLockService.resetBiometricsAfterPasscode();
      AppLockService.failedAttempts = 0;
      _isVerifying = false;
      Navigator.of(context).pop(true);
      return;
    }
    final startTop = _measureLogoStartTop();
    setState(() {
      _capturedLogoStartTop = startTop;
      _isUnlocking = true;
    });
    // Heavy vibration as the logo moves down into the splash position
    FeedbackService.vibrateSilentHeavy();
    await _unlockMoveController.forward();
    AppLockService.unlock();
    AppLockService.isUnlockingToSplash = true;
    MainScreen.hasFinishedInitialSplash = false;
    MainScreen.showSplashFromUnlock = true;
    if (mounted) {
      context.go('/groups');
    }
  }

  Future<void> _verifyCode() async {
    _isVerifying = true;
    final isValid = AppLockService.verifyPasscode(_enteredCode);

    if (isValid) {
      _biometricCooldownTimer?.cancel();
      AppLockService.resetBiometricsAfterPasscode();
      await _performUnlockSequence();
    } else {
      if (!mounted) return;
      FeedbackService.heavyImpact();
      _shakeController.forward(from: 0.0);
      AppLockService.failedAttempts++;
      final attempts = AppLockService.failedAttempts;

      if (attempts >= AppLockService.maxFailedAttempts) {
        if (widget.verificationMode) {
          AppLockService.failedAttempts = 0;
          _isVerifying = false;
          if (mounted) {
            Navigator.of(context).pop(false);
          }
          return;
        }
        setState(() {
          _enteredCode = '';
          _errorMessage = 'Too many attempts. Logging out...';
        });
        _revealController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 340),
          curve: Curves.easeOutCubic,
        );

        await Future.delayed(const Duration(milliseconds: 600));
        await AppLockService.handleMaxAttemptsExceeded();
        MainScreen.hasFinishedInitialSplash = false;
        MainScreen.showSplashFromLogin = false;
        MainScreen.showSplashFromUnlock = false;

        if (mounted) {
          context.go('/login');
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: const Row(
                children: [
                  Icon(Icons.lock_reset_rounded, color: Colors.white, size: 20),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Account logged out due to 5 incorrect passcode attempts. App lock is turned off until you log in.',
                      style: TextStyle(fontSize: 13),
                    ),
                  ),
                ],
              ),
              backgroundColor: const Color(0xFFEF4444),
              behavior: SnackBarBehavior.floating,
              duration: const Duration(seconds: 4),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
          );
        }
      } else {
        setState(() {
          _enteredCode = '';
          final remaining = AppLockService.maxFailedAttempts - attempts;
          _errorMessage =
              'Incorrect passcode. $remaining ${remaining == 1 ? "attempt" : "attempts"} remaining.';
        });
        // Smoothly revert circular feathered SB reveal back to the user's PFP
        await _revealController.animateTo(
          0.0,
          duration: const Duration(milliseconds: 360),
          curve: Curves.easeOutCubic,
        );
      }
      _isVerifying = false;
    }
  }

  void _handleForgotPasscode() {
    if (_isUnlocking || _isVerifying) return;
    final theme = Theme.of(context);
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.cardColor,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Forgot Passcode?',
          style: TextStyle(fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface),
        ),
        content: Text(
          'To regain access, you can log out and sign back in using your email and password.',
          style: TextStyle(
            fontSize: 14,
            color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.8),
          ),
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            onPressed: () {
              FeedbackService.lightImpact();
              Navigator.pop(ctx);
            },
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            onPressed: () async {
              FeedbackService.heavyImpact();
              Navigator.pop(ctx);
              await StorageService.setBool('is_logged_in', false);
              await StorageService.setBool('is_logged_out', true);
              AppLockService.unlock();
              MainScreen.hasFinishedInitialSplash = false;
              MainScreen.showSplashFromLogin = false;
              MainScreen.showSplashFromUnlock = false;
              if (mounted) {
                context.go('/login');
              }
            },
            child: const Text('Log Out'),
          ),
        ],
      ),
    );
  }

  Widget _buildPasscodeDot(bool isFilled) {
    return SizedBox(
      width: 24,
      height: 24,
      child: Center(
        child: AnimatedScale(
          scale: isFilled ? 1.0 : 0.88,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutBack,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isFilled ? AppTheme.brandColor : Colors.transparent,
              border: Border.all(
                color: isFilled ? AppTheme.brandColor : Colors.grey.shade400,
                width: 2,
              ),
              boxShadow: isFilled
                  ? [
                      BoxShadow(
                        color: AppTheme.brandColor.withValues(alpha: 0.40),
                        blurRadius: 10,
                        spreadRadius: 1.5,
                      ),
                    ]
                  : const [],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadButton(String digit, {Widget? customChild, VoidCallback? onPressed}) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed ?? () => _onDigitPressed(digit),
        borderRadius: BorderRadius.circular(40),
        splashColor: AppTheme.brandColor.withValues(alpha: 0.15),
        highlightColor: AppTheme.brandColor.withValues(alpha: 0.08),
        child: Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDark
                ? Colors.white.withValues(alpha: 0.04)
                : Colors.black.withValues(alpha: 0.03),
            border: Border.all(
              color: theme.dividerColor.withValues(alpha: 0.3),
              width: 1,
            ),
          ),
          child: Center(
            child: customChild ??
                Text(
                  digit,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
          ),
        ),
      ),
    );
  }

  Widget _buildSquircleHeader(BuildContext context, double revealT) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final pfpWidget = _pfpBytes != null
        ? Image.memory(
            _pfpBytes,
            width: 104,
            height: 104,
            fit: BoxFit.cover,
          )
        : Container(
            width: 104,
            height: 104,
            color: _fallbackAvatarColor,
            alignment: Alignment.center,
            child: Text(
              _initials,
              style: GoogleFonts.plusJakartaSans(
                color: Colors.white,
                fontSize: 40,
                fontWeight: FontWeight.w700,
              ),
            ),
          );

    final verifiedCard = Container(
      width: 104,
      height: 104,
      color: const Color(0xFF10B981),
      alignment: Alignment.center,
      child: const Icon(
        Icons.lock_open_rounded,
        color: Colors.white,
        size: 42,
      ),
    );

    final sbLogoCard = Container(
      width: 104,
      height: 104,
      padding: const EdgeInsets.all(22),
      color: theme.colorScheme.surface,
      child: SvgPicture.asset(
        isDark ? 'assets/images/logo-symbol-dark.svg' : 'assets/images/logo-symbol.svg',
        fit: BoxFit.contain,
      ),
    );

    final revealCard = widget.verificationMode ? verifiedCard : sbLogoCard;

    Widget overlayLayer;
    if (revealT <= 0.001) {
      overlayLayer = const SizedBox.shrink();
    } else if (revealT >= 0.999) {
      overlayLayer = revealCard;
    } else {
      overlayLayer = Stack(
        fit: StackFit.expand,
        children: [
          _FeatheredSquircleMask(
            progress: revealT,
            child: revealCard,
          ),
          CustomPaint(
            painter: _CircularWipeRingPainter(
              progress: revealT,
              ringColor: widget.verificationMode
                  ? const Color(0xFF34D399)
                  : AppTheme.brandColor,
            ),
          ),
        ],
      );
    }

    return Container(
      width: 104,
      height: 104,
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: 0.8),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(26.5),
        child: Stack(
          fit: StackFit.expand,
          children: [
            pfpWidget,
            overlayLayer,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryText =
        theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7) ?? Colors.grey.shade500;

    return PopScope(
      canPop: widget.verificationMode && !_isUnlocking && !_isVerifying,
      child: Scaffold(
        backgroundColor: theme.scaffoldBackgroundColor,
        body: KeyboardListener(
          focusNode: _keyboardFocusNode,
          autofocus: true,
          onKeyEvent: (event) {
            if (event is KeyDownEvent) {
              final keyLabel = event.logicalKey.keyLabel;
              if (RegExp(r'^[0-9]$').hasMatch(keyLabel)) {
                _onDigitPressed(keyLabel);
              } else if (event.logicalKey == LogicalKeyboardKey.backspace) {
                _onDeletePressed();
              }
            }
          },
          child: SafeArea(
            key: _safeAreaKey,
            child: AnimatedBuilder(
              animation: Listenable.merge([_revealController, _unlockMoveController]),
              builder: (context, _) {
                final revealT = _revealController.value;
                final moveT = _moveProgress.value;
                final contentOpacity = _contentFadeOut.value.clamp(0.0, 1.0);

                return Stack(
                  children: [
                    // Lock UI content (fades out smoothly after 4th digit verifies)
                    Opacity(
                      opacity: contentOpacity,
                      child: IgnorePointer(
                        ignoring: _isUnlocking,
                        child: Center(
                          child: SingleChildScrollView(
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 380),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  SizedBox(
                                    key: _logoSlotKey,
                                    width: 104,
                                    height: 104,
                                    child: _isUnlocking
                                        ? const SizedBox.shrink()
                                        : _buildSquircleHeader(context, revealT),
                                  ),
                                  const SizedBox(height: 18),

                                  Text(
                                    widget.verificationMode
                                        ? 'Verify Your Identity'
                                        : 'Welcome back, $_userName',
                                    style: TextStyle(
                                      fontSize: 22,
                                      fontWeight: FontWeight.w700,
                                      color: theme.colorScheme.onSurface,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    widget.verificationMode
                                        ? 'Enter your PIN to decrypt the ${widget.verificationTarget}.'
                                        : 'SplitsBug is locked. Enter your 4-digit PIN.',
                                    style: TextStyle(fontSize: 14, color: secondaryText),
                                  ),
                                  const SizedBox(height: 28),

                                  // Passcode Indicator Dots with Shake Animation
                                  AnimatedBuilder(
                                    animation: _shakeController,
                                    builder: (context, child) {
                                      final sine = math.sin(_shakeController.value * math.pi * 4);
                                      return Transform.translate(
                                        offset: Offset(sine * 12, 0),
                                        child: child,
                                      );
                                    },
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: List.generate(4, (index) {
                                        return Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 8),
                                          child: _buildPasscodeDot(index < _enteredCode.length),
                                        );
                                      }),
                                    ),
                                  ),
                                  const SizedBox(height: 14),

                                  // Error message area (auto-sizes cleanly so long OS messages never clip behind keypad)
                                  AnimatedSize(
                                    duration: const Duration(milliseconds: 220),
                                    curve: Curves.easeOutCubic,
                                    child: AnimatedOpacity(
                                      duration: const Duration(milliseconds: 220),
                                      opacity: _errorMessage != null ? 1.0 : 0.0,
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(minHeight: 24),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 2,
                                          ),
                                          child: Center(
                                            child: Text(
                                              _errorMessage ?? '',
                                              textAlign: TextAlign.center,
                                              maxLines: 3,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                color: Color(0xFFEF4444),
                                                fontSize: 12.5,
                                                height: 1.3,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 16),

                                  // Keypad Matrix
                                  Column(
                                    children: [
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                        children: [
                                          _buildKeypadButton('1'),
                                          _buildKeypadButton('2'),
                                          _buildKeypadButton('3'),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                        children: [
                                          _buildKeypadButton('4'),
                                          _buildKeypadButton('5'),
                                          _buildKeypadButton('6'),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                        children: [
                                          _buildKeypadButton('7'),
                                          _buildKeypadButton('8'),
                                          _buildKeypadButton('9'),
                                        ],
                                      ),
                                      const SizedBox(height: 16),
                                      Row(
                                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                                        children: [
                                          (_biometricEnabled && _biometricReady)
                                              ? _buildKeypadButton(
                                                  '',
                                                  customChild: Opacity(
                                                    opacity: (_biometricLockedOut ||
                                                            _biometricCooldownSeconds > 0)
                                                        ? 0.35
                                                        : 1.0,
                                                    child: Stack(
                                                      alignment: Alignment.center,
                                                      children: [
                                                        Icon(
                                                          Icons.fingerprint_rounded,
                                                          size: 30,
                                                          color: _biometricLockedOut
                                                              ? Colors.grey
                                                              : AppTheme.brandColor,
                                                        ),
                                                        if (_biometricLockedOut)
                                                          Positioned(
                                                            right: 0,
                                                            bottom: 0,
                                                            child: Icon(
                                                              Icons.lock_rounded,
                                                              size: 13,
                                                              color: Colors.grey.shade600,
                                                            ),
                                                          ),
                                                      ],
                                                    ),
                                                  ),
                                                  onPressed: () {
                                                    if (_biometricLockedOut) {
                                                      FeedbackService.heavyImpact();
                                                      _showTransientBiometricError(
                                                        'Fingerprint disabled. Enter your passcode to reset it.',
                                                      );
                                                      return;
                                                    }
                                                    if (_biometricCooldownSeconds > 0) {
                                                      FeedbackService.lightImpact();
                                                      return;
                                                    }
                                                    FeedbackService.lightImpact();
                                                    _triggerFingerprintUnlock();
                                                  },
                                                )
                                              : const SizedBox(width: 72, height: 72),
                                          _buildKeypadButton('0'),
                                          Material(
                                            color: Colors.transparent,
                                            child: InkWell(
                                              borderRadius: BorderRadius.circular(40),
                                              onTap: _onDeletePressed,
                                              child: SizedBox(
                                                width: 72,
                                                height: 72,
                                                child: Center(
                                                  child: Icon(
                                                    Icons.backspace_outlined,
                                                    size: 24,
                                                    color: theme.colorScheme.onSurface,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  // Forgot Passcode Link (hidden when used as in-app verification gate)
                                  if (!widget.verificationMode) ...[
                                    const SizedBox(height: 28),
                                    TextButton(
                                      onPressed: () {
                                        FeedbackService.lightImpact();
                                        _handleForgotPasscode();
                                      },
                                      child: Text(
                                        'Forgot Passcode?',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w600,
                                          color: secondaryText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),

                    // Floating squircle gliding smoothly to the exact splash position
                    if (_isUnlocking)
                      Positioned.fill(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            // Matches AppLaunchSplashScreen: padding 24 + Spacer(2) over (2+3) flex
                            final remaining =
                                (constraints.maxHeight - 48.0 - 266.0).clamp(0.0, double.infinity);
                            final targetTop = 24.0 + remaining * (2.0 / 5.0);
                            final startTop = _capturedLogoStartTop ?? targetTop;
                            final currentTop = startTop + (targetTop - startTop) * moveT;

                            return Stack(
                              children: [
                                Positioned(
                                  top: currentTop,
                                  left: 0,
                                  right: 0,
                                  child: Center(
                                    child: _buildSquircleHeader(context, 1.0),
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _FeatheredSquircleMask extends SingleChildRenderObjectWidget {
  final double progress;

  const _FeatheredSquircleMask({
    required this.progress,
    super.child,
  });

  @override
  RenderObject createRenderObject(BuildContext context) {
    return _RenderFeatheredSquircleMask(progress);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    _RenderFeatheredSquircleMask renderObject,
  ) {
    renderObject.progress = progress;
  }
}

class _RenderFeatheredSquircleMask extends RenderProxyBox {
  double _progress;

  _RenderFeatheredSquircleMask(this._progress);

  double get progress => _progress;

  set progress(double value) {
    if (_progress == value) return;
    _progress = value;
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => _progress > 0.001 && _progress < 0.999;

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    if (child == null || _progress <= 0.001) return;

    if (_progress >= 0.999) {
      context.paintChild(child, offset);
      return;
    }

    final rect = offset & size;
    final t = _progress.clamp(0.0, 1.0);
    final maxRadius =
        (math.sqrt(rect.width * rect.width + rect.height * rect.height) * 0.5) + 8.0;
    final radius = t * maxRadius;
    final sigma = 4.0 * (1.0 - t);

    final canvas = context.canvas;
    canvas.saveLayer(rect, Paint());
    context.paintChild(child, offset);

    canvas.saveLayer(rect, Paint()..blendMode = BlendMode.dstIn);
    final maskPaint = Paint()
      ..color = Colors.white
      ..maskFilter = sigma > 0.2 ? MaskFilter.blur(BlurStyle.normal, sigma) : null;
    canvas.drawCircle(rect.center, radius, maskPaint);
    canvas.restore();
    canvas.restore();
  }
}

class _CircularWipeRingPainter extends CustomPainter {
  final double progress;
  final Color ringColor;

  _CircularWipeRingPainter({
    required this.progress,
    required this.ringColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final t = progress.clamp(0.0, 1.0);
    if (t <= 0.001 || t >= 0.999) return;

    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius =
        (math.sqrt(size.width * size.width + size.height * size.height) * 0.5) + 8.0;
    final wipeRadius = t * maxRadius;
    final fade = (1.0 - ((t - 0.72) / 0.28).clamp(0.0, 1.0));

    // Outer leading accent ring ahead of the wipe edge
    final outerPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.2
      ..color = ringColor.withValues(alpha: 0.75 * fade);
    canvas.drawCircle(center, wipeRadius + 3.0, outerPaint);

    // Subtle trailing secondary ring right behind the outer ring
    if (wipeRadius > 4.0) {
      final innerPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..color = ringColor.withValues(alpha: 0.32 * fade);
      canvas.drawCircle(center, math.max(0.0, wipeRadius - 4.0), innerPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CircularWipeRingPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.ringColor != ringColor;
  }
}
