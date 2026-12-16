import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:splitsbug_app/core/services/app_lock_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';

enum _PasscodeViewMode {
  manage,
  setupNew,
  changeVerifyOld,
  changeEnterNew,
  changeConfirmNew,
  verifyTurnOff,
}

class PasscodeLockScreen extends StatefulWidget {
  const PasscodeLockScreen({super.key});

  @override
  State<PasscodeLockScreen> createState() => _PasscodeLockScreenState();
}

class _PasscodeLockScreenState extends State<PasscodeLockScreen>
    with SingleTickerProviderStateMixin {
  late bool _isEnabled;
  late String _autoLockTimer;
  bool _isTimerExpanded = false;

  late _PasscodeViewMode _mode;
  int _setupStep = 1;
  String _firstPasscode = '';
  String _currentInput = '';
  String? _errorMessage;

  late final AnimationController _shakeController;
  final FocusNode _keyboardFocusNode = FocusNode();

  static const List<String> _timerOptions = [
    'Immediately (On refresh / load)',
    'After 5 minutes',
    'After 10 minutes',
    'After 30 minutes',
  ];

  @override
  void initState() {
    super.initState();
    _isEnabled = AppLockService.isAppLockEnabled();
    _autoLockTimer = AppLockService.getTimerOption();
    _mode = _isEnabled ? _PasscodeViewMode.manage : _PasscodeViewMode.setupNew;
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
  }

  @override
  void dispose() {
    _shakeController.dispose();
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  void _triggerShake(String message) {
    HapticFeedback.heavyImpact();
    setState(() {
      _errorMessage = message;
      _currentInput = '';
    });
    _shakeController.forward(from: 0.0);
  }

  void _onDigit(String digit) {
    if (_mode == _PasscodeViewMode.manage) return;
    if (_currentInput.length < 4) {
      HapticFeedback.selectionClick();
      setState(() {
        _currentInput += digit;
        _errorMessage = null;
      });
      if (_currentInput.length == 4) {
        _handleCompleteInput();
      }
    }
  }

  void _onBackspace() {
    if (_mode == _PasscodeViewMode.manage) return;
    if (_currentInput.isNotEmpty) {
      HapticFeedback.selectionClick();
      setState(() {
        _currentInput = _currentInput.substring(0, _currentInput.length - 1);
        _errorMessage = null;
      });
    }
  }

  Future<void> _handleCompleteInput() async {
    final code = _currentInput;

    switch (_mode) {
      case _PasscodeViewMode.setupNew:
        if (_setupStep == 1) {
          setState(() {
            _firstPasscode = code;
            _currentInput = '';
            _setupStep = 2;
            _errorMessage = null;
          });
        } else {
          if (code == _firstPasscode) {
            HapticFeedback.mediumImpact();
            await StorageService.setString('app_lock_passcode', code);
            await StorageService.setBool('app_lock_enabled', true);
            await StorageService.remove('app_lock_was_auto_disabled');
            if (StorageService.getString('app_lock_timer') == null) {
              await StorageService.setString('app_lock_timer', 'After 5 minutes');
            }
            AppLockService.setLocked(false);
            if (!mounted) return;
            setState(() {
              _isEnabled = true;
              _autoLockTimer = AppLockService.getTimerOption();
              _mode = _PasscodeViewMode.manage;
              _currentInput = '';
              _firstPasscode = '';
              _setupStep = 1;
              _errorMessage = null;
            });
            _showToast(
              'Passcode lock enabled successfully',
              AppTheme.brandColor,
              Icons.lock_outline_rounded,
            );
          } else {
            _triggerShake('Passcodes do not match. Try again.');
          }
        }
        break;

      case _PasscodeViewMode.changeVerifyOld:
        if (AppLockService.verifyPasscode(code)) {
          HapticFeedback.selectionClick();
          setState(() {
            _mode = _PasscodeViewMode.changeEnterNew;
            _currentInput = '';
            _errorMessage = null;
          });
        } else {
          _triggerShake('Incorrect current passcode. Try again.');
        }
        break;

      case _PasscodeViewMode.changeEnterNew:
        setState(() {
          _firstPasscode = code;
          _mode = _PasscodeViewMode.changeConfirmNew;
          _currentInput = '';
          _errorMessage = null;
        });
        break;

      case _PasscodeViewMode.changeConfirmNew:
        if (code == _firstPasscode) {
          HapticFeedback.mediumImpact();
          await StorageService.setString('app_lock_passcode', code);
          if (!mounted) return;
          setState(() {
            _mode = _PasscodeViewMode.manage;
            _currentInput = '';
            _firstPasscode = '';
            _errorMessage = null;
          });
          _showToast(
            'Passcode updated successfully',
            AppTheme.successColor,
            Icons.check_circle_outline,
          );
        } else {
          _triggerShake('Passcodes do not match. Try again.');
        }
        break;

      case _PasscodeViewMode.verifyTurnOff:
        final currentPasscode = AppLockService.getPasscode();
        if (currentPasscode == null || code == currentPasscode) {
          HapticFeedback.mediumImpact();
          await StorageService.setBool('app_lock_enabled', false);
          await StorageService.remove('app_lock_passcode');
          await StorageService.remove('app_lock_was_auto_disabled');
          AppLockService.setLocked(false);
          if (!mounted) return;
          final messenger = ScaffoldMessenger.of(context);
          context.pop();
          Future.delayed(const Duration(milliseconds: 200), () {
            messenger.hideCurrentSnackBar();
            messenger.showSnackBar(
              SnackBar(
                content: const Row(
                  children: [
                    Icon(Icons.lock_open_rounded, color: Colors.white, size: 20),
                    SizedBox(width: 10),
                    Text('Passcode lock turned off'),
                  ],
                ),
                backgroundColor: AppTheme.dangerColor,
                behavior: SnackBarBehavior.floating,
                duration: const Duration(seconds: 2),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            );
          });
        } else {
          _triggerShake('Incorrect passcode. Try again.');
        }
        break;

      case _PasscodeViewMode.manage:
        break;
    }
  }

  void _showToast(String message, Color bgColor, IconData icon) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: bgColor,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _enterPinMode(_PasscodeViewMode mode) {
    setState(() {
      _mode = mode;
      _currentInput = '';
      _firstPasscode = '';
      _errorMessage = null;
      _isTimerExpanded = false;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _keyboardFocusNode.requestFocus();
    });
  }

  Widget _buildDot(bool isFilled, Color activeColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: SizedBox(
        width: 24,
        height: 24,
        child: Center(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOutCubic,
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isFilled ? activeColor : Colors.transparent,
              border: Border.all(
                color: isFilled ? activeColor : Colors.grey.shade400,
                width: 2,
              ),
              boxShadow: isFilled
                  ? [
                      BoxShadow(
                        color: activeColor.withValues(alpha: 0.4),
                        blurRadius: 8,
                        spreadRadius: 1,
                      ),
                    ]
                  : const [],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKeypadButton(
    String digit,
    BuildContext context, {
    Widget? customChild,
    VoidCallback? onPressed,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed ?? () => _onDigit(digit),
        borderRadius: BorderRadius.circular(36),
        child: Container(
          width: 68,
          height: 68,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isDark
                ? Colors.white.withValues(alpha: 0.05)
                : Colors.black.withValues(alpha: 0.04),
            border: Border.all(color: theme.dividerColor.withValues(alpha: 0.3)),
          ),
          child: Center(
            child: customChild ??
                Text(
                  digit,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 24,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
          ),
        ),
      ),
    );
  }

  Widget _buildPinEntryView(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryText =
        theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7) ?? Colors.grey.shade500;

    late String title;
    late String subtitle;
    Color accentColor = AppTheme.brandColor;
    IconData headerIcon = Icons.lock_rounded;

    switch (_mode) {
      case _PasscodeViewMode.setupNew:
        title = _setupStep == 1 ? 'Set 4-Digit Passcode' : 'Confirm Passcode';
        subtitle = _setupStep == 1
            ? 'Step 1 of 2: Create a 4-digit passcode to protect your app'
            : 'Step 2 of 2: Re-enter your passcode to confirm';
        break;
      case _PasscodeViewMode.changeVerifyOld:
        title = 'Enter Current Passcode';
        subtitle = 'Verify your current 4-digit passcode before changing it';
        break;
      case _PasscodeViewMode.changeEnterNew:
        title = 'Enter New Passcode';
        subtitle = 'Step 1 of 2: Choose a new 4-digit passcode';
        break;
      case _PasscodeViewMode.changeConfirmNew:
        title = 'Confirm New Passcode';
        subtitle = 'Step 2 of 2: Re-enter your new passcode';
        break;
      case _PasscodeViewMode.verifyTurnOff:
        title = 'Turn Off Passcode Lock';
        subtitle = 'Re-enter your 4-digit passcode to turn off passcode lock';
        accentColor = AppTheme.dangerColor;
        headerIcon = Icons.lock_open_rounded;
        break;
      case _PasscodeViewMode.manage:
        title = '';
        subtitle = '';
        break;
    }

    return KeyboardListener(
      key: ValueKey(_mode),
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: (event) {
        if (event is KeyDownEvent) {
          final keyLabel = event.logicalKey.keyLabel;
          if (RegExp(r'^[0-9]$').hasMatch(keyLabel)) {
            _onDigit(keyLabel);
          } else if (event.logicalKey == LogicalKeyboardKey.backspace) {
            _onBackspace();
          }
        }
      },
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 360),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(headerIcon, color: accentColor, size: 28),
                ),
                const SizedBox(height: 18),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: theme.colorScheme.onSurface,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 40,
                  child: Center(
                    child: Text(
                      subtitle,
                      style: TextStyle(fontSize: 14, color: secondaryText, height: 1.4),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                AnimatedBuilder(
                  animation: _shakeController,
                  builder: (context, child) {
                    final sine = math.sin(_shakeController.value * math.pi * 4);
                    return Transform.translate(
                      offset: Offset(sine * 8, 0),
                      child: child,
                    );
                  },
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(4, (index) {
                      return _buildDot(index < _currentInput.length, accentColor);
                    }),
                  ),
                ),
                Container(
                  height: 28,
                  alignment: Alignment.center,
                  margin: const EdgeInsets.only(top: 10),
                  child: _errorMessage != null
                      ? Text(
                          _errorMessage!,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppTheme.dangerColor,
                            fontWeight: FontWeight.w600,
                          ),
                          textAlign: TextAlign.center,
                        )
                      : null,
                ),
                const SizedBox(height: 16),
                Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildKeypadButton('1', context),
                        _buildKeypadButton('2', context),
                        _buildKeypadButton('3', context),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildKeypadButton('4', context),
                        _buildKeypadButton('5', context),
                        _buildKeypadButton('6', context),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildKeypadButton('7', context),
                        _buildKeypadButton('8', context),
                        _buildKeypadButton('9', context),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        const SizedBox(width: 68, height: 68),
                        _buildKeypadButton('0', context),
                        _buildKeypadButton(
                          '',
                          context,
                          customChild: Icon(
                            Icons.backspace_outlined,
                            size: 22,
                            color: theme.colorScheme.onSurface,
                          ),
                          onPressed: _onBackspace,
                        ),
                      ],
                    ),
                  ],
                ),
                if (_isEnabled) ...[
                  const SizedBox(height: 28),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        setState(() {
                          _mode = _PasscodeViewMode.manage;
                          _currentInput = '';
                          _firstPasscode = '';
                          _errorMessage = null;
                        });
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: theme.dividerColor),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        foregroundColor: theme.colorScheme.onSurface,
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildManageView(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryText =
        theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7) ?? Colors.grey.shade500;

    return ListView(
      key: const ValueKey('manage'),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Passcode Options Card
                Container(
                  decoration: BoxDecoration(
                    color: theme.cardColor,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: theme.dividerColor),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.02),
                        blurRadius: 10,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Column(
                      children: [
                        // Change Passcode
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => _enterPinMode(_PasscodeViewMode.changeVerifyOld),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                              child: Row(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: AppTheme.brandColor.withValues(alpha: 0.12),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.password_rounded,
                                      color: AppTheme.brandColor,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Change Passcode',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Update your 4-digit app lock PIN',
                                          style: TextStyle(fontSize: 13, color: secondaryText),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(
                                    Icons.chevron_right,
                                    color: theme.colorScheme.onSurface.withValues(alpha: 0.4),
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        Divider(height: 1, thickness: 1, color: theme.dividerColor),

                        // Auto-Lock Timer
                        Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                              setState(() {
                                _isTimerExpanded = !_isTimerExpanded;
                              });
                            },
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                              child: Row(
                                children: [
                                  Container(
                                    width: 38,
                                    height: 38,
                                    decoration: BoxDecoration(
                                      color: AppTheme.brandColor.withValues(alpha: 0.12),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.timer_outlined,
                                      color: AppTheme.brandColor,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Auto-Lock',
                                          style: TextStyle(
                                            fontSize: 15,
                                            fontWeight: FontWeight.w600,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _autoLockTimer,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w500,
                                            color: AppTheme.brandColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  AnimatedRotation(
                                    turns: _isTimerExpanded ? 0.5 : 0.0,
                                    duration: const Duration(milliseconds: 250),
                                    curve: Curves.easeInOutCubic,
                                    child: Icon(
                                      Icons.keyboard_arrow_down,
                                      color: theme.colorScheme.onSurface.withValues(alpha: 0.6),
                                      size: 22,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        AnimatedCrossFade(
                          firstChild: const SizedBox.shrink(),
                          secondChild: Column(
                            children: _timerOptions.map((option) {
                              final isSelected = _autoLockTimer == option;
                              return Column(
                                children: [
                                  Divider(
                                    height: 1,
                                    thickness: 1,
                                    color: theme.dividerColor.withValues(alpha: 0.6),
                                  ),
                                  Material(
                                    color: isSelected
                                        ? AppTheme.brandColor.withValues(alpha: 0.08)
                                        : Colors.transparent,
                                    child: InkWell(
                                      onTap: () async {
                                        HapticFeedback.selectionClick();
                                        await StorageService.setString('app_lock_timer', option);
                                        if (!mounted) return;
                                        setState(() {
                                          _autoLockTimer = option;
                                          _isTimerExpanded = false;
                                        });
                                      },
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 20,
                                          vertical: 14,
                                        ),
                                        child: Row(
                                          children: [
                                            Expanded(
                                              child: Text(
                                                option,
                                                style: TextStyle(
                                                  fontSize: 14,
                                                  fontWeight: isSelected
                                                      ? FontWeight.w600
                                                      : FontWeight.w400,
                                                  color: isSelected
                                                      ? AppTheme.brandColor
                                                      : theme.colorScheme.onSurface,
                                                ),
                                              ),
                                            ),
                                            if (isSelected)
                                              const Icon(
                                                Icons.check_rounded,
                                                color: AppTheme.brandColor,
                                                size: 18,
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            }).toList(),
                          ),
                          crossFadeState: _isTimerExpanded
                              ? CrossFadeState.showSecond
                              : CrossFadeState.showFirst,
                          duration: const Duration(milliseconds: 250),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 24),

                // Turn Passcode Off Button (Red)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () => _enterPinMode(_PasscodeViewMode.verifyTurnOff),
                    icon: const Icon(Icons.lock_open_rounded, size: 20),
                    label: const Text(
                      'Turn Passcode Off',
                      style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.dangerColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        titleSpacing: 24,
        title: Row(
          children: [
            Container(
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(
                color: theme.dividerColor.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: Icon(Icons.arrow_back, color: theme.colorScheme.onSurface, size: 24),
                onPressed: () {
                  if (_isEnabled && _mode != _PasscodeViewMode.manage) {
                    setState(() {
                      _mode = _PasscodeViewMode.manage;
                      _currentInput = '';
                      _firstPasscode = '';
                      _errorMessage = null;
                    });
                  } else {
                    context.pop();
                  }
                },
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Passcode Lock',
              style: TextStyle(
                color: theme.colorScheme.onSurface,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(
            color: theme.dividerColor,
            height: 1.0,
          ),
        ),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        child: _mode == _PasscodeViewMode.manage
            ? _buildManageView(context)
            : _buildPinEntryView(context),
      ),
    );
  }
}
