import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/services/app_lock_service.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/features/groups/providers/groups_provider.dart';
import 'package:splitsbug_app/features/activity/providers/activity_provider.dart';
import 'package:splitsbug_app/features/main/screens/main_screen.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';

class SecuritySettingsScreen extends StatefulWidget {
  const SecuritySettingsScreen({super.key});
  @override
  State<SecuritySettingsScreen> createState() => _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends State<SecuritySettingsScreen> {
  // Password change controllers
  final TextEditingController _currentPasswordController = TextEditingController();
  final TextEditingController _newPasswordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;
  bool _isUpdatingPassword = false;

  // App Lock settings
  bool _pinLock = false;

  @override
  void initState() {
    super.initState();
    _pinLock = AppLockService.isAppLockEnabled();
    _newPasswordController.addListener(_onPasswordChanged);
    _confirmPasswordController.addListener(_onPasswordChanged);
  }

  void _onPasswordChanged() {
    if (mounted) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    _newPasswordController.removeListener(_onPasswordChanged);
    _confirmPasswordController.removeListener(_onPasswordChanged);
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  // Password criteria getters
  bool get _hasMinLength => _newPasswordController.text.length >= 8;
  bool get _hasUpperLower =>
      _newPasswordController.text.contains(RegExp(r'[A-Z]')) &&
      _newPasswordController.text.contains(RegExp(r'[a-z]'));
  bool get _hasNumber => _newPasswordController.text.contains(RegExp(r'[0-9]'));
  bool get _hasSpecialChar =>
      _newPasswordController.text.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>\-_=+\\[\]~`]'));
  bool get _passwordsMatch =>
      _newPasswordController.text.isNotEmpty &&
      _confirmPasswordController.text.isNotEmpty &&
      _newPasswordController.text == _confirmPasswordController.text;

  Future<void> _updatePassword() async {
    final currentPassword = _currentPasswordController.text;
    final newPassword = _newPasswordController.text;

    final savedPassword = StorageService.getString('user_password') ?? '';

    if (currentPassword.isEmpty) {
      _showErrorSnackBar('Please enter your current password');
      return;
    }

    if (currentPassword != savedPassword) {
      _showErrorSnackBar('Current password is incorrect');
      return;
    }

    if (!_hasMinLength || !_hasUpperLower || !_hasNumber || !_hasSpecialChar) {
      _showErrorSnackBar('New password does not meet all security criteria');
      return;
    }

    if (newPassword == currentPassword) {
      _showErrorSnackBar('New password must be different from current password');
      return;
    }

    if (!_passwordsMatch) {
      _showErrorSnackBar('New password and confirmation do not match');
      return;
    }

    setState(() => _isUpdatingPassword = true);

    await StorageService.setString('user_password', newPassword);

    _currentPasswordController.clear();
    _newPasswordController.clear();
    _confirmPasswordController.clear();

    setState(() => _isUpdatingPassword = false);
    HapticFeedback.mediumImpact();

    if (mounted) {
      final messenger = ScaffoldMessenger.of(context);
      FocusScope.of(context).unfocus();
      context.pop();
      Future.delayed(const Duration(milliseconds: 220), () {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
                SizedBox(width: 10),
                Text('Password updated successfully'),
              ],
            ),
            duration: const Duration(seconds: 2),
            backgroundColor: AppTheme.successColor,
          ),
        );
      });
    }
  }

  void _showErrorSnackBar(String message) {
    HapticFeedback.heavyImpact();
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: const Color(0xFFEF4444),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildCard({
    required Widget child,
    Color? borderColor,
    Color? backgroundColor,
    EdgeInsetsGeometry? padding,
  }) {
    final theme = Theme.of(context);
    final isMobile = MediaQuery.of(context).size.width < 600;
    return Container(
      padding: padding ?? EdgeInsets.all(isMobile ? 16 : 24),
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

  Widget _buildPasswordField({
    required String label,
    required TextEditingController controller,
    required bool obscureText,
    required VoidCallback onToggleObscure,
  }) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface, fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: obscureText,
          onChanged: (val) {
            setState(() {});
          },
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
            suffixIcon: IconButton(
              icon: Icon(
                obscureText ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: Colors.grey.shade500,
                size: 20,
              ),
              onPressed: onToggleObscure,
              tooltip: obscureText ? 'Show password' : 'Hide password',
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChecklistItem(String text, bool isSatisfied) {
    final theme = Theme.of(context);
    final secondaryText = theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7) ?? Colors.grey.shade500;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isSatisfied ? const Color(0xFF10B981) : Colors.transparent,
              border: Border.all(
                color: isSatisfied ? const Color(0xFF10B981) : Colors.grey.shade400,
                width: 1.5,
              ),
            ),
            child: isSatisfied
                ? const Icon(Icons.check, size: 12, color: Colors.white)
                : null,
          ),
          const SizedBox(width: 8),
          Text(
            text,
            style: TextStyle(
              fontSize: 13,
              fontWeight: isSatisfied ? FontWeight.w600 : FontWeight.w400,
              color: isSatisfied ? theme.colorScheme.onSurface : secondaryText,
            ),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    String deleteText = '';
    String passwordText = '';
    String? dialogError;

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) {
        final theme = Theme.of(context);
        final secondaryText = theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7) ?? Colors.grey.shade500;

        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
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
                      Text(
                        'Delete Account?',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'This will permanently delete all your stored data locally.',
                        style: TextStyle(fontSize: 13, color: secondaryText),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 10),
                      RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: TextStyle(fontSize: 12, color: secondaryText, height: 1.4),
                          children: [
                            TextSpan(text: 'Warning: ', style: TextStyle(fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface)),
                            const TextSpan(text: 'All your local groups, expenses, activity records, credentials, and app preferences will be permanently wiped.'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),
                      RichText(
                        textAlign: TextAlign.center,
                        text: const TextSpan(
                          style: TextStyle(fontSize: 12.5, color: Colors.grey),
                          children: [
                            TextSpan(text: 'Type '),
                            TextSpan(text: 'DELETE', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFEF4444))),
                            TextSpan(text: ' below and enter your password to confirm.'),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        onChanged: (val) => setDialogState(() {
                          deleteText = val;
                          dialogError = null;
                        }),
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
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFEF4444))),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFEF4444))),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFEF4444), width: 1.5)),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        onChanged: (val) => setDialogState(() {
                          passwordText = val;
                          dialogError = null;
                        }),
                        obscureText: true,
                        style: TextStyle(color: theme.colorScheme.onSurface, fontSize: 14),
                        decoration: InputDecoration(
                          hintText: 'Enter your password to confirm',
                          hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                          filled: true,
                          fillColor: theme.colorScheme.surface,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: theme.dividerColor)),
                          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: theme.dividerColor)),
                          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide(color: theme.dividerColor)),
                        ),
                      ),
                      if (dialogError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          dialogError!,
                          style: const TextStyle(fontSize: 12.5, color: Color(0xFFEF4444), fontWeight: FontWeight.w600),
                        ),
                      ],
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () {
                                FeedbackService.lightImpact();
                                Navigator.pop(dialogContext);
                              },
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
                              onPressed: isButtonEnabled
                                  ? () async {
                                      final savedPassword = StorageService.getString('user_password');
                                      if (passwordText != savedPassword) {
                                        setDialogState(() {
                                          dialogError = 'Incorrect password. Cannot delete account.';
                                        });
                                        HapticFeedback.heavyImpact();
                                        return;
                                      }

                                      Navigator.pop(dialogContext);

                                      // Wipe all stored user data locally
                                      await StorageService.clear();

                                      if (context.mounted) {
                                        context.read<GroupsProvider>().clearAllData();
                                        context.read<ActivityProvider>().clearAllData();
                                      }

                                      MainScreen.hasFinishedInitialSplash = false;
                                      MainScreen.showSplashFromLogin = false;
                                      AppLockService.reset();

                                      if (context.mounted) {
                                        context.go('/welcome');
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(
                                            content: const Row(
                                              children: [
                                                Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
                                                SizedBox(width: 10),
                                                Expanded(
                                                  child: Text(
                                                    'Your account has been deleted successfully',
                                                    style: TextStyle(fontWeight: FontWeight.w500),
                                                  ),
                                                ),
                                              ],
                                            ),
                                            backgroundColor: const Color(0xFF10B981),
                                            behavior: SnackBarBehavior.floating,
                                            duration: const Duration(seconds: 4),
                                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                          ),
                                        );
                                      }
                                    }
                                  : null,
                              style: ElevatedButton.styleFrom(
                                disabledBackgroundColor: const Color(0xFFF18C8E),
                                disabledForegroundColor: Colors.white,
                                backgroundColor: const Color(0xFFEF4444),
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
    );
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
                  FeedbackService.lightImpact();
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
                padding: EdgeInsets.fromLTRB(
                  MediaQuery.of(context).size.width < 600 ? 16 : 24,
                  MediaQuery.of(context).size.width < 600 ? 20 : 32,
                  MediaQuery.of(context).size.width < 600 ? 16 : 24,
                  (MediaQuery.of(context).size.width < 600 ? 20.0 : 32.0) +
                      MediaQuery.of(context).padding.bottom +
                      24.0,
                ),
                children: [
                  // Change Password Card
                  _buildCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Change Password', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: theme.colorScheme.onSurface)),
                        const SizedBox(height: 20),
                        _buildPasswordField(
                          label: 'Current Password',
                          controller: _currentPasswordController,
                          obscureText: _obscureCurrent,
                          onToggleObscure: () => setState(() => _obscureCurrent = !_obscureCurrent),
                        ),
                        const SizedBox(height: 16),
                        _buildPasswordField(
                          label: 'New Password',
                          controller: _newPasswordController,
                          obscureText: _obscureNew,
                          onToggleObscure: () => setState(() => _obscureNew = !_obscureNew),
                        ),
                        const SizedBox(height: 14),
                        _buildChecklistItem('At least 8 characters', _hasMinLength),
                        _buildChecklistItem('1 uppercase & 1 lowercase', _hasUpperLower),
                        _buildChecklistItem('1 number', _hasNumber),
                        _buildChecklistItem('1 special character', _hasSpecialChar),
                        _buildChecklistItem('Passwords match', _passwordsMatch),
                        const SizedBox(height: 14),
                        _buildPasswordField(
                          label: 'Confirm New Password',
                          controller: _confirmPasswordController,
                          obscureText: _obscureConfirm,
                          onToggleObscure: () => setState(() => _obscureConfirm = !_obscureConfirm),
                        ),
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
                            onPressed: _isUpdatingPassword
                                ? null
                                : () {
                                    FeedbackService.mediumImpact();
                                    _updatePassword();
                                  },
                            child: _isUpdatingPassword
                                ? const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Text('Update Password', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Passcode Lock Card
                  Builder(
                    builder: (context) {
                      final isMobile = MediaQuery.of(context).size.width < 600;
                      return _buildCard(
                        padding: EdgeInsets.zero,
                        child: Material(
                          color: Colors.transparent,
                          borderRadius: BorderRadius.circular(16),
                          clipBehavior: Clip.antiAlias,
                          child: InkWell(
                            onTap: () async {
                              await context.push('/settings/security/passcode-lock');
                              if (mounted) {
                                setState(() {
                                  _pinLock = AppLockService.isAppLockEnabled();
                                });
                              }
                            },
                            borderRadius: BorderRadius.circular(16),
                            child: Padding(
                              padding: EdgeInsets.all(isMobile ? 16 : 24),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Passcode Lock',
                                          style: TextStyle(
                                            fontSize: 16,
                                            fontWeight: FontWeight.w700,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Protect your financial data with a 4-digit PIN lock prompt when opening the app',
                                          style: TextStyle(fontSize: 13, color: secondaryText, height: 1.4),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Text(
                                    _pinLock ? 'ON' : 'OFF',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w700,
                                      color: _pinLock ? AppTheme.brandColor : AppTheme.dangerColor,
                                      letterSpacing: 0.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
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
                              FeedbackService.lightImpact();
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
                              FeedbackService.lightImpact();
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
        ],
      ),
    );
  }
}
