import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
class _PasscodeDialogWidget extends StatefulWidget {
  final bool turningOn;
  const _PasscodeDialogWidget({required this.turningOn});

  @override
  State<_PasscodeDialogWidget> createState() => _PasscodeDialogWidgetState();
}

class _PasscodeDialogWidgetState extends State<_PasscodeDialogWidget> {
  int _step = 1; // 1 = Set, 2 = Confirm
  String _firstPasscode = '';
  final List<TextEditingController> _controllers = List.generate(4, (i) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(4, (i) => FocusNode());

  @override
  void initState() {
    super.initState();
    Future.microtask(() => _focusNodes[0].requestFocus());
  }

  @override
  void dispose() {
    for (var c in _controllers) {
      c.dispose();
    }
    for (var f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _onChanged(String val, int index) {
    if (val.isNotEmpty && index < 3) {
      _focusNodes[index + 1].requestFocus();
    } else if (val.isEmpty && index > 0) {
      _focusNodes[index - 1].requestFocus();
    }
    
    String code = _controllers.map((c) => c.text).join();
    if (code.length == 4) {
      if (widget.turningOn && _step == 1) {
        setState(() {
          _firstPasscode = code;
          _step = 2;
          for (var c in _controllers) {
            c.clear();
          }
        });
        _focusNodes[0].requestFocus();
      }
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    String code = _controllers.map((c) => c.text).join();
    bool isComplete = code.length == 4;
    if (widget.turningOn && _step == 2) {
      isComplete = isComplete && code == _firstPasscode;
    }

    String title = widget.turningOn 
        ? (_step == 1 ? 'Set 4-Digit Passcode' : 'Confirm Passcode') 
        : 'Turn Off Passcode Lock';
    String subtitle = widget.turningOn 
        ? (_step == 1 ? 'Create a passcode to secure SplitsBug' : 'Re-enter your passcode to confirm') 
        : 'Enter your current 4-digit passcode to disable lock';

    // Red color only for the "Turn Off" button, otherwise keep brand color or orange
    Color themeColor = widget.turningOn ? const Color(0xFF6366F1) : const Color(0xFFF97316);
    Color buttonColor = widget.turningOn ? const Color(0xFF6366F1) : const Color(0xFFEF4444);

    final theme = Theme.of(context);
    final secondaryText = theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7) ?? Colors.grey.shade500;

    return AlertDialog(
      backgroundColor: theme.cardColor,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
        side: BorderSide(color: theme.dividerColor),
      ),
      contentPadding: const EdgeInsets.all(20),
      content: SizedBox(
        width: 320,
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: themeColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Icon(
                    widget.turningOn ? Icons.lock_rounded : Icons.lock_open_rounded, 
                    color: themeColor, 
                    size: 24
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Text(title, style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface)),
              const SizedBox(height: 6),
              Text(subtitle, style: TextStyle(fontSize: 13, color: secondaryText), textAlign: TextAlign.center),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(4, (index) {
                  return Container(
                    width: 50,
                    height: 60,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    child: TextField(
                      controller: _controllers[index],
                      focusNode: _focusNodes[index],
                      onChanged: (val) => _onChanged(val, index),
                      textAlign: TextAlign.center,
                      textAlignVertical: TextAlignVertical.center,
                      keyboardType: TextInputType.number,
                      cursorHeight: 26,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(1)],
                      style: GoogleFonts.plusJakartaSans(fontSize: 24, fontWeight: FontWeight.w800, color: theme.colorScheme.onSurface),
                      decoration: InputDecoration(
                        contentPadding: EdgeInsets.zero,
                        filled: true,
                        fillColor: theme.colorScheme.surface,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: theme.dividerColor)),
                        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: theme.dividerColor)),
                        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: themeColor, width: 2)),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 22),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context, false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: BorderSide(color: theme.dividerColor),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        foregroundColor: theme.colorScheme.onSurface,
                      ),
                      child: const Text('Cancel', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: isComplete ? () => Navigator.pop(context, true) : null,
                      style: ElevatedButton.styleFrom(
                        disabledBackgroundColor: buttonColor.withValues(alpha: 0.5),
                        disabledForegroundColor: Colors.white,
                        backgroundColor: buttonColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                      ),
                      child: Text(widget.turningOn ? 'Save Passcode' : 'Turn Off', style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class SecuritySettingsScreen extends StatefulWidget {
  const SecuritySettingsScreen({super.key});
  @override
  State<SecuritySettingsScreen> createState() => _SecuritySettingsScreenState();
}
class _SecuritySettingsScreenState extends State<SecuritySettingsScreen> {
  bool _pinLock = false;
  String _autoLockTimer = 'Immediately (On refresh / load)';
  bool _isAutoLockDropdownOpen = false;
  final LayerLink _autoLockLayerLink = LayerLink();

  Widget _buildCard({required Widget child, Color? borderColor, Color? backgroundColor}) {
    final theme = Theme.of(context);
    final isMobile = MediaQuery.of(context).size.width < 600;
    return Container(
      padding: EdgeInsets.all(isMobile ? 16 : 24),
      margin: EdgeInsets.only(bottom: isMobile ? 16 : 24),
      decoration: BoxDecoration(
        color: backgroundColor ?? theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor ?? theme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: child,
    );
  }

  Widget _buildPasswordField(String label) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        TextField(
          obscureText: true,
          style: TextStyle(color: theme.colorScheme.onSurface),
          decoration: InputDecoration(
            hintText: '••••••••',
            hintStyle: TextStyle(color: Colors.grey.shade400, letterSpacing: 2),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: theme.dividerColor)),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: theme.dividerColor)),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppTheme.brandColor)),
            filled: true,
            fillColor: theme.colorScheme.surface,
          ),
        ),
      ],
    );
  }

  Widget _buildChecklistItem(String text) {
    final theme = Theme.of(context);
    final secondaryText = theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7) ?? Colors.grey.shade500;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(Icons.radio_button_unchecked, size: 16, color: Colors.grey.shade400),
          const SizedBox(width: 8),
          Text(text, style: TextStyle(fontSize: 13, color: secondaryText)),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    String deleteText = '';
    String passwordText = '';

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Dismiss',
      barrierColor: Colors.black.withValues(alpha: 0.5),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, anim1, anim2) {
        final theme = Theme.of(context);
        final secondaryText = theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7) ?? Colors.grey.shade500;

        return StatefulBuilder(
          builder: (context, setState) {
            final bool isButtonEnabled = deleteText == 'DELETE' && passwordText.isNotEmpty;
            
            return AlertDialog(
              backgroundColor: theme.cardColor,
              surfaceTintColor: Colors.transparent,
              insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(color: theme.dividerColor),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          content: SizedBox(
            width: 400,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Icon
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444), size: 24),
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Title
                  Text(
                    'Delete Account?',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  const SizedBox(height: 6),
                  
                  // Subtitle
                  Text(
                    'This will delete your profile and personal settings.',
                    style: TextStyle(
                      fontSize: 13,
                      color: secondaryText,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 10),
                  
                  // Note
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: TextStyle(fontSize: 12, color: secondaryText, height: 1.4),
                      children: [
                        TextSpan(text: 'Note: ', style: TextStyle(fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface)),
                        const TextSpan(text: 'Shared group data (like expenses and activity) is retained to preserve history for other members. If you create a new account with this email in the future, you will regain access to those shared records.'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  
                  // Instructions
                  RichText(
                    textAlign: TextAlign.center,
                    text: TextSpan(
                      style: TextStyle(fontSize: 12.5, color: secondaryText),
                      children: const [
                        TextSpan(text: 'Type '),
                        TextSpan(text: 'DELETE', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFEF4444))),
                        TextSpan(text: ' below and enter your password to confirm.'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  
                  // Delete field
                  TextField(
                    onChanged: (val) => setState(() => deleteText = val),
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, letterSpacing: 4, fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[A-Z]')),
                    ],
                    decoration: InputDecoration(
                      hintText: 'DELETE',
                      hintStyle: TextStyle(color: Colors.grey.shade400, letterSpacing: 4),
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
                      filled: true,
                      fillColor: theme.colorScheme.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFEF4444)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFEF4444)),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  
                  // Password field
                  TextField(
                    onChanged: (val) => setState(() => passwordText = val),
                    obscureText: true,
                    style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Enter your password to confirm',
                      hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      filled: true,
                      fillColor: theme.colorScheme.surface,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: theme.dividerColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: theme.dividerColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: theme.dividerColor),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Action Buttons
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: BorderSide(color: theme.dividerColor),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            foregroundColor: theme.colorScheme.onSurface,
                          ),
                          child: const Text('Cancel', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: isButtonEnabled ? () {
                            Navigator.pop(context);
                          } : null,
                          style: ElevatedButton.styleFrom(
                            disabledBackgroundColor: const Color(0xFFF18C8E), // Lighter red for disabled state
                            disabledForegroundColor: Colors.white,
                            backgroundColor: const Color(0xFFEF4444), // Strong red for active state
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          child: const Text('Delete Forever', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
            );
          },
        );
      },
      transitionBuilder: (context, anim1, anim2, child) {
        return Transform.scale(
          scale: CurvedAnimation(parent: anim1, curve: Curves.easeOutBack).value,
          child: Opacity(
            opacity: anim1.value,
            child: child,
          ),
        );
      },
    );
  }

  void _showPasscodeDialog(BuildContext context, bool turningOn) {
    showGeneralDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, anim1, anim2) {
        return _PasscodeDialogWidget(turningOn: turningOn);
      },
      transitionBuilder: (context, anim1, anim2, child) {
        return Transform.scale(
          scale: CurvedAnimation(parent: anim1, curve: Curves.easeOutBack).value,
          child: Opacity(
            opacity: anim1.value,
            child: child,
          ),
        );
      },
    ).then((result) {
      if (result == true) {
        setState(() {
          _pinLock = turningOn;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryText = theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7) ?? Colors.grey.shade500;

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
                  context.pop();
                },
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Security',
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
      body: Stack(
        children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: EdgeInsets.symmetric(
                horizontal: MediaQuery.of(context).size.width < 600 ? 16 : 24,
                vertical: MediaQuery.of(context).size.width < 600 ? 20 : 32,
              ),
              children: [
                // Change Password Card
                _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Change Password', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface)),
              const SizedBox(height: 20),
              _buildPasswordField('Current Password'),
              const SizedBox(height: 16),
              _buildPasswordField('New Password'),
              const SizedBox(height: 12),
              _buildChecklistItem('At least 8 characters'),
              _buildChecklistItem('1 uppercase & 1 lowercase'),
              _buildChecklistItem('1 number'),
              _buildChecklistItem('1 special character'),
              const SizedBox(height: 12),
              _buildPasswordField('Confirm New Password'),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.brandColor,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                  onPressed: () {},
                  child: const Text('Update Password', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                ),
              ),
            ],
          ),
        ),
        
        // App PIN Lock Card
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('App PIN / Passcode Lock', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface)),
                        const SizedBox(height: 4),
                        Text(
                          'Protect your financial data with a 4-digit PIN lock prompt when opening the app', 
                          style: TextStyle(fontSize: 13, color: secondaryText, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  Switch(
                    value: _pinLock,
                    onChanged: (v) {
                      _showPasscodeDialog(context, v);
                    },
                    activeThumbColor: Colors.white,
                    activeTrackColor: const Color(0xFF6366F1), // Indigo color for active switch
                    inactiveThumbColor: Colors.white,
                    inactiveTrackColor: theme.dividerColor,
                    trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
                  ),
                ],
              ),
              if (_pinLock) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Divider(height: 1, color: theme.dividerColor),
                ),
                Text('Auto-Lock Timer', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface)),
                const SizedBox(height: 4),
                Text(
                  'Choose when SplitsBug automatically locks after inactivity',
                  style: TextStyle(fontSize: 13, color: secondaryText),
                ),
                const SizedBox(height: 12),
                
                // Expanded dropdown (positioned above the button)
                // The dropdown list is now rendered in the CompositedTransformFollower below
                
                CompositedTransformTarget(
                  link: _autoLockLayerLink,
                  child: GestureDetector(
                    onTap: () {
                      setState(() {
                        _isAutoLockDropdownOpen = !_isAutoLockDropdownOpen;
                      });
                    },
                    child: Container(
                      height: 52,
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      decoration: BoxDecoration(
                        color: theme.cardColor,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _isAutoLockDropdownOpen ? const Color(0xFF6366F1) : theme.dividerColor,
                          width: _isAutoLockDropdownOpen ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_autoLockTimer, style: TextStyle(fontSize: 15, color: theme.colorScheme.onSurface, fontWeight: FontWeight.w400)),
                          AnimatedRotation(
                            turns: _isAutoLockDropdownOpen ? 0.5 : 0.0,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOutCubic,
                            child: Icon(Icons.keyboard_arrow_down, size: 20, color: theme.colorScheme.onSurface),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        
        // Export Account Data Card
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Export Account Data', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface)),
              const SizedBox(height: 4),
              Text(
                'Download a complete Excel archive of your personal profile, group memberships, and expense history.', 
                style: TextStyle(fontSize: 13, color: secondaryText, height: 1.4),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.file_download_outlined, size: 20),
                  label: const Text('Go to Data Export', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: theme.colorScheme.onSurface,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: BorderSide(color: theme.dividerColor),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                   onPressed: () {
                    context.go('/settings/security/export-data');
                  },
                ),
              ),
            ],
          ),
        ),

        // Danger Zone Card
        _buildCard(
          borderColor: const Color(0xFFEF4444).withValues(alpha: 0.3),
          backgroundColor: const Color(0xFFEF4444).withValues(alpha: 0.02),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Danger Zone', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFFEF4444))),
              const SizedBox(height: 4),
              Text(
                'Permanently delete your user profile and database records. This action cannot be undone and next login will be treated as a brand new account.', 
                style: TextStyle(fontSize: 13, color: secondaryText, height: 1.4),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(CupertinoIcons.delete, size: 20),
                  label: const Text('Delete Account & Data', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEF4444),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                  onPressed: () {
                    _showDeleteAccountDialog(context);
                  },
                ),
              ),
            ],
          ),
        ),
              ],
            ),
          ),
        ),
        CompositedTransformFollower(
          link: _autoLockLayerLink,
          targetAnchor: Alignment.topCenter,
          followerAnchor: Alignment.bottomCenter,
          showWhenUnlinked: false,
          child: SizedBox(
            width: (MediaQuery.of(context).size.width < 600
                ? MediaQuery.of(context).size.width - 64.0
                : 552.0).clamp(240.0, 552.0).toDouble(),
            child: IgnorePointer(
          ignoring: !_isAutoLockDropdownOpen,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(
              begin: 0.0,
              end: _isAutoLockDropdownOpen ? 1.0 : 0.0,
            ),
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOutCubic,
            builder: (context, value, child) {
              return Opacity(
                opacity: value,
                child: ClipRect(
                  child: Align(
                    alignment: Alignment.bottomCenter,
                    heightFactor: value,
                    child: child,
                  ),
                ),
              );
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              decoration: BoxDecoration(
                color: theme.cardColor,
                border: Border.all(color: theme.dividerColor),
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 12,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    'Immediately (On refresh / load)',
                    'After 5 minutes',
                    'After 10 minutes',
                    'After 30 minutes',
                  ].map((option) {
                    final isSelected = _autoLockTimer == option;
                    return Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _autoLockTimer = option;
                            _isAutoLockDropdownOpen = false;
                          });
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          decoration: BoxDecoration(
                            color: isSelected ? const Color(0xFF6366F1).withValues(alpha: 0.08) : Colors.transparent,
                          ),
                          child: Text(
                            option,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                              color: isSelected ? const Color(0xFF6366F1) : theme.colorScheme.onSurface,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
          ],
        ),
      );
  }
}

