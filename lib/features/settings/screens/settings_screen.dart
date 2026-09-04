import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/features/settings/screens/export_data_screen.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:splitsbug_app/features/settings/screens/edit_profile_screen.dart';

class SettingsScreen extends StatelessWidget {
  final ValueChanged<String>? onOpenSubPage;

  const SettingsScreen({super.key, this.onOpenSubPage});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      children: [
        // Profile Header
        Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 96,
              height: 96,
              decoration: BoxDecoration(
                color: AppTheme.brandColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Center(
                child: Icon(
                  Icons.person,
                  size: 48,
                  color: AppTheme.brandColor,
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'John Doe',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1F1F1F),
                letterSpacing: -1.0,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              'john.doe@example.com',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w500,
                color: Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () {
                  onOpenSubPage?.call('Edit Profile');
                },
                style: ButtonStyle(
                  padding: WidgetStateProperty.all(
                    const EdgeInsets.symmetric(vertical: 14),
                  ),
                  shape: WidgetStateProperty.all(
                    RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                  side: WidgetStateProperty.all(
                    BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
                  ),
                  overlayColor: WidgetStateProperty.resolveWith<Color?>(
                    (Set<WidgetState> states) {
                      if (states.contains(WidgetState.hovered)) {
                        return Colors.grey.withValues(alpha: 0.15); // Turns grey on hover
                      }
                      if (states.contains(WidgetState.pressed)) {
                        return Colors.grey.withValues(alpha: 0.25);
                      }
                      return null; // Defer to the widget's default.
                    },
                  ),
                ),
                child: const Text(
                  'Edit Profile',
                  style: TextStyle(
                    color: Color(0xFF1F1F1F),
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            Divider(
              height: 1,
              thickness: 1,
              color: Colors.grey.withValues(alpha: 0.15),
            ),
          ],
        ),
        const SizedBox(height: 32),

          // Preferences Section
          _buildSectionHeader('PREFERENCES'),
          const SizedBox(height: 12),
          _buildSettingsGroup([
            _buildSettingsTile(context, Icons.notifications_outlined, 'Notification settings'),
            _buildSettingsTile(context, Icons.lock_outline, 'Security'),
            _buildSettingsTile(context, Icons.palette_outlined, 'Appearance'),
          ]),
          const SizedBox(height: 32),

          // Feedback & Support Section
          _buildSectionHeader('FEEDBACK & SUPPORT'),
          const SizedBox(height: 12),
          _buildSettingsGroup([
            _buildSettingsTile(context, Icons.star_outline, 'Rate SplitBugs', isNavigable: false),
            _buildSettingsTile(context, Icons.help_outline, 'Contact Support'),
          ]),
          const SizedBox(height: 32),

          // Log Out Button
          OutlinedButton(
            onPressed: () {
              context.go('/login');
            },
            style: ButtonStyle(
              padding: WidgetStateProperty.all(const EdgeInsets.symmetric(vertical: 16)),
              shape: WidgetStateProperty.all(
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              side: WidgetStateProperty.resolveWith<BorderSide>((states) {
                if (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed)) {
                  return BorderSide(color: Colors.red.withValues(alpha: 0.3));
                }
                return BorderSide(color: Colors.grey.withValues(alpha: 0.3));
              }),
              overlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
                if (states.contains(WidgetState.hovered)) {
                  return Colors.red.withValues(alpha: 0.08);
                }
                if (states.contains(WidgetState.pressed)) {
                  return Colors.red.withValues(alpha: 0.15);
                }
                return null;
              }),
              foregroundColor: WidgetStateProperty.all(Colors.red),
            ),
            child: const Text(
              'Log out',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          const SizedBox(height: 48),

          // Footer
          Column(
            children: [
              RichText(
                text: const TextSpan(
                  style: TextStyle(
                    fontFamily: 'Plus Jakarta Sans',
                    color: Colors.grey, 
                    fontSize: 14
                  ),
                  children: [
                    TextSpan(text: 'Made with '),
                    TextSpan(text: '❤️', style: TextStyle(fontSize: 12)),
                    TextSpan(text: ' by '),
                    TextSpan(
                      text: 'Lotus Outlook 6', 
                      style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF1F1F1F)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'Privacy Policy',
                style: TextStyle(
                  color: AppTheme.brandColor, 
                  fontSize: 14, 
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'v1.0.0',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 24),
        ],
    );
  }

  Widget _buildSectionHeader(String title) {
    return Text(
      title,
      style: const TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: Colors.grey,
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _buildSettingsGroup(List<Widget> tiles) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Column(
          children: tiles.asMap().entries.map((entry) {
            final int index = entry.key;
            final Widget tile = entry.value;
            final bool isLast = index == tiles.length - 1;
            
            return Column(
              children: [
                tile,
                if (!isLast)
                  Divider(
                    height: 1,
                    thickness: 1,
                    color: Colors.grey.withValues(alpha: 0.2),
                  ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildSettingsTile(BuildContext context, IconData icon, String title, {bool isNavigable = true}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        hoverColor: Colors.grey.withValues(alpha: 0.1),
        splashColor: AppTheme.brandColor.withValues(alpha: 0.1),
        highlightColor: Colors.grey.withValues(alpha: 0.15),
        onTap: () {
          if (isNavigable && onOpenSubPage != null) {
            onOpenSubPage!(title);
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Icon(icon, color: const Color(0xFF1F1F1F).withValues(alpha: 0.7), size: 24),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF1F1F1F),
                  ),
                ),
              ),
              Icon(Icons.chevron_right, color: Colors.grey.withValues(alpha: 0.5), size: 20),
            ],
          ),
        ),
      ),
    );
  }
}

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

    return AlertDialog(
      backgroundColor: Colors.white,
      surfaceTintColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      contentPadding: const EdgeInsets.all(24),
      content: SizedBox(
        width: 320,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: themeColor.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Icon(
                  widget.turningOn ? Icons.lock_rounded : Icons.lock_open_rounded, 
                  color: themeColor, 
                  size: 28
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Color(0xFF1F1F1F))),
            const SizedBox(height: 8),
            Text(subtitle, style: TextStyle(fontSize: 13, color: Colors.grey.shade500), textAlign: TextAlign.center),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(4, (index) {
                return Container(
                  width: 56,
                  height: 72,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  child: TextField(
                    controller: _controllers[index],
                    focusNode: _focusNodes[index],
                    onChanged: (val) => _onChanged(val, index),
                    textAlign: TextAlign.center,
                    textAlignVertical: TextAlignVertical.center,
                    keyboardType: TextInputType.number,
                    cursorHeight: 32,
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(1)],
                    style: GoogleFonts.plusJakartaSans(fontSize: 28, fontWeight: FontWeight.w800),
                    decoration: InputDecoration(
                      contentPadding: EdgeInsets.zero,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2))),
                      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2))),
                      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: themeColor, width: 1.5)),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 32),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context, false),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      side: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      foregroundColor: const Color(0xFF1F1F1F),
                    ),
                    child: const Text('Cancel', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ElevatedButton(
                    onPressed: isComplete ? () => Navigator.pop(context, true) : null,
                    style: ElevatedButton.styleFrom(
                      disabledBackgroundColor: buttonColor.withValues(alpha: 0.5),
                      disabledForegroundColor: Colors.white,
                      backgroundColor: buttonColor,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                    child: Text(widget.turningOn ? 'Save Passcode' : 'Turn Off', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class SettingsSubScreen extends StatelessWidget {
  final String title;
  final ValueChanged<String>? onOpenSubPage;
  final VoidCallback? onCloseSubPage;

  const SettingsSubScreen({
    super.key,
    required this.title,
    this.onOpenSubPage,
    this.onCloseSubPage,
  });

  @override
  Widget build(BuildContext context) {
    Widget content;
    if (title == 'Notification settings') {
      content = const NotificationSettingsView();
    } else if (title == 'Security') {
      content = SecuritySettingsView(onOpenSubPage: onOpenSubPage);
    } else if (title == 'Appearance') {
      content = const AppearanceSettingsView();
    } else if (title == 'Contact Support') {
      content = const ContactSupportSettingsView();
    } else if (title == 'Export Account Data') {
      content = const ExportDataScreen();
    } else if (title == 'Edit Profile') {
      content = EditProfileScreen(onClose: onCloseSubPage);
    } else {
      content = const Center(child: SizedBox());
    }

    return Container(
      color: const Color(0xFFF9FAFB),
      child: content,
    );
  }
}

class NotificationSettingsView extends StatefulWidget {
  const NotificationSettingsView({super.key});

  @override
  State<NotificationSettingsView> createState() => _NotificationSettingsViewState();
}

class _NotificationSettingsViewState extends State<NotificationSettingsView> {
  bool _browserPush = true;
  bool _email = true;
  bool _expenses = true;
  bool _settlements = true;
  bool _invites = true;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      children: [
        _buildSection(
          'NOTIFICATION CHANNELS',
          [
            _buildToggleRow('Browser & Push Notifications', 'Receive instant notifications in your browser when away', _browserPush, (val) => setState(() => _browserPush = val)),
            _buildToggleRow('Email Notifications', 'Receive an email whenever a notification is triggered', _email, (val) => setState(() => _email = val), isLast: true),
          ],
        ),
        const SizedBox(height: 32),
        _buildSection(
          'NOTIFICATION EVENTS',
          [
            _buildToggleRow('Expenses Added / Edited', 'When someone adds or edits an expense in your groups', _expenses, (val) => setState(() => _expenses = val)),
            _buildToggleRow('Settlements Recorded', 'When a group member records a payment or settlement', _settlements, (val) => setState(() => _settlements = val)),
            _buildToggleRow('Group Invites & Activity', 'When you are invited to a new group or member leaves', _invites, (val) => setState(() => _invites = val), isLast: true),
          ],
        ),
      ],
    );
  }

  Widget _buildSection(String title, List<Widget> children) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 16, bottom: 12),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Colors.grey,
              letterSpacing: 1.2,
            ),
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.02),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: children,
          ),
        ),
      ],
    );
  }

  Widget _buildToggleRow(String title, String subtitle, bool value, ValueChanged<bool> onChanged, {bool isLast = false}) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF1F1F1F),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w400,
                        color: Colors.grey,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Switch(
                value: value,
                onChanged: onChanged,
                activeThumbColor: Colors.white,
                activeTrackColor: AppTheme.brandColor,
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: Colors.grey.withValues(alpha: 0.3),
                trackOutlineColor: MaterialStateProperty.all(Colors.transparent),
              ),
            ],
          ),
        ),
        if (!isLast)
          Divider(
            height: 1,
            thickness: 1,
            color: Colors.grey.withValues(alpha: 0.1),
            indent: 16,
            endIndent: 16,
          ),
      ],
    );
  }
}

class SecuritySettingsView extends StatefulWidget {
  final ValueChanged<String>? onOpenSubPage;
  const SecuritySettingsView({super.key, this.onOpenSubPage});

  @override
  State<SecuritySettingsView> createState() => _SecuritySettingsViewState();
}

class _SecuritySettingsViewState extends State<SecuritySettingsView> {
  bool _pinLock = false;
  String _autoLockTimer = 'Immediately (On refresh / load)';
  bool _isAutoLockDropdownOpen = false;
  final LayerLink _autoLockLayerLink = LayerLink();

  Widget _buildCard({required Widget child, Color? borderColor, Color? backgroundColor}) {
    return Container(
      padding: const EdgeInsets.all(24),
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: borderColor ?? Colors.grey.withValues(alpha: 0.15)),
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 13, color: Color(0xFF1F1F1F), fontWeight: FontWeight.w500)),
        const SizedBox(height: 8),
        TextField(
          obscureText: true,
          decoration: InputDecoration(
            hintText: '••••••••',
            hintStyle: TextStyle(color: Colors.grey.shade400, letterSpacing: 2),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2))),
            enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2))),
            focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(8), borderSide: const BorderSide(color: AppTheme.brandColor)),
            filled: true,
            fillColor: const Color(0xFFF9FAFB),
          ),
        ),
      ],
    );
  }

  Widget _buildChecklistItem(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(Icons.radio_button_unchecked, size: 16, color: Colors.grey.shade400),
          const SizedBox(width: 8),
          Text(text, style: TextStyle(fontSize: 13, color: Colors.grey.shade500)),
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
        return StatefulBuilder(
          builder: (context, setState) {
            final bool isButtonEnabled = deleteText == 'DELETE' && passwordText.isNotEmpty;
            
            return AlertDialog(
              backgroundColor: Colors.white,
              surfaceTintColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              contentPadding: const EdgeInsets.all(24),
          content: SizedBox(
            width: 400,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Icon
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(Icons.warning_amber_rounded, color: Color(0xFFEF4444), size: 28),
                  ),
                ),
                const SizedBox(height: 20),
                
                // Title
                const Text(
                  'Delete Account?',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1F1F1F),
                  ),
                ),
                const SizedBox(height: 8),
                
                // Subtitle
                Text(
                  'This will delete your profile and personal settings.',
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey.shade500,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                
                // Note
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.5),
                    children: const [
                      TextSpan(text: 'Note: ', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFF1F1F1F))),
                      TextSpan(text: 'Shared group data (like expenses and activity) is retained to preserve history for other members. If you create a new account with this email in the future, you will regain access to those shared records.'),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                
                // Instructions
                RichText(
                  textAlign: TextAlign.center,
                  text: TextSpan(
                    style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
                    children: const [
                      TextSpan(text: 'Type '),
                      TextSpan(text: 'DELETE', style: TextStyle(fontWeight: FontWeight.w700, color: Color(0xFFEF4444))),
                      TextSpan(text: ' below and enter your password to confirm.'),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                
                // Delete field
                TextField(
                  onChanged: (val) => setState(() => deleteText = val),
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 16, letterSpacing: 4, fontWeight: FontWeight.w500),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[A-Z]')),
                  ],
                  decoration: InputDecoration(
                    hintText: 'DELETE',
                    hintStyle: TextStyle(color: Colors.grey.shade400, letterSpacing: 4),
                    contentPadding: const EdgeInsets.symmetric(vertical: 16),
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
                const SizedBox(height: 12),
                
                // Password field
                TextField(
                  onChanged: (val) => setState(() => passwordText = val),
                  obscureText: true,
                  decoration: InputDecoration(
                    hintText: 'Enter your password to confirm',
                    hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.4)),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                
                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: BorderSide(color: Colors.grey.withValues(alpha: 0.2)),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          foregroundColor: const Color(0xFF1F1F1F),
                        ),
                        child: const Text('Cancel', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      ),
                    ),
                    const SizedBox(width: 12),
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
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          elevation: 0,
                        ),
                        child: const Text('Delete Forever', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ),
              ],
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
    return Stack(
      children: [
        ListView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          children: [
            // Change Password Card
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Change Password', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1F1F1F))),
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
                        const Text('App PIN / Passcode Lock', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1F1F1F))),
                        const SizedBox(height: 4),
                        Text(
                          'Protect your financial data with a 4-digit PIN lock prompt when opening the app', 
                          style: TextStyle(fontSize: 13, color: Colors.grey.shade500, height: 1.4),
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
                    inactiveTrackColor: Colors.grey.withValues(alpha: 0.3),
                    trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
                  ),
                ],
              ),
              if (_pinLock) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Divider(height: 1, color: Colors.grey.withValues(alpha: 0.15)),
                ),
                const Text('Auto-Lock Timer', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: Color(0xFF1F1F1F))),
                const SizedBox(height: 4),
                Text(
                  'Choose when SplitsBug automatically locks after inactivity',
                  style: TextStyle(fontSize: 13, color: Colors.grey.shade500),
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
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: _isAutoLockDropdownOpen ? const Color(0xFF6366F1) : Colors.grey.withValues(alpha: 0.2),
                          width: _isAutoLockDropdownOpen ? 1.5 : 1,
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(_autoLockTimer, style: const TextStyle(fontSize: 15, color: Color(0xFF1F1F1F), fontWeight: FontWeight.w400)),
                          AnimatedRotation(
                            turns: _isAutoLockDropdownOpen ? 0.5 : 0.0,
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOutCubic,
                            child: const Icon(Icons.keyboard_arrow_down, size: 20, color: Colors.black),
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
              const Text('Export Account Data', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Color(0xFF1F1F1F))),
              const SizedBox(height: 4),
              Text(
                'Download a complete Excel archive of your personal profile, group memberships, and expense history.', 
                style: TextStyle(fontSize: 13, color: Colors.grey.shade500, height: 1.4),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.file_download_outlined, size: 20),
                  label: const Text('Go to Data Export', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF1F1F1F),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    side: BorderSide(color: Colors.grey.withValues(alpha: 0.3)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                  ),
                  onPressed: () {
                    widget.onOpenSubPage?.call('Export Account Data');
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
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600, height: 1.4),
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
    CompositedTransformFollower(
      link: _autoLockLayerLink,
      targetAnchor: Alignment.topCenter,
      followerAnchor: Alignment.bottomCenter,
      showWhenUnlinked: false,
      child: SizedBox(
        width: MediaQuery.of(context).size.width - 96,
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
                color: Colors.white,
                border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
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
                            color: isSelected ? const Color(0xFF6366F1).withValues(alpha: 0.05) : Colors.transparent,
                          ),
                          child: Text(
                            option,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                              color: isSelected ? const Color(0xFF6366F1) : const Color(0xFF1F1F1F),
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
);
  }
}

class AppearanceSettingsView extends StatefulWidget {
  const AppearanceSettingsView({super.key});

  @override
  State<AppearanceSettingsView> createState() => _AppearanceSettingsViewState();
}

class _AppearanceSettingsViewState extends State<AppearanceSettingsView> {
  String _selectedTheme = 'light_white'; // Default dummy state

  Widget _buildThemeCard({
    required String id,
    required String title,
    required String subtitle,
    required String badgeText,
    required String pillText,
    required Color upperColor,
    required Color lowerColor,
    required Color textColor,
    required Color subtitleColor,
    required Color pillColor,
    required Color pillTextColor,
    Color? pillBorderColor,
    required Widget icon,
  }) {
    bool isSelected = _selectedTheme == id;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          )
        ],
      ),
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  setState(() {
                    _selectedTheme = id;
                  });
                },
                child: Column(
                  children: [
                      // Upper half
                      Container(
                        height: 90, // slightly taller to give breathing room for bubbles
                        color: upperColor,
                        padding: const EdgeInsets.all(16),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Align(
                              alignment: Alignment.topRight,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: AppTheme.brandColor.withValues(alpha: 0.8),
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(16),
                                    topRight: Radius.circular(16),
                                    bottomLeft: Radius.circular(16),
                                    bottomRight: Radius.circular(4),
                                  ),
                                ),
                                child: Text(badgeText, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500)),
                              ),
                            ),
                            Align(
                              alignment: Alignment.bottomLeft,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                decoration: BoxDecoration(
                                  color: pillColor,
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(4),
                                    topRight: Radius.circular(16),
                                    bottomRight: Radius.circular(16),
                                    bottomLeft: Radius.circular(16),
                                  ),
                                  border: Border.all(color: pillBorderColor ?? Colors.transparent),
                                  boxShadow: pillColor == Colors.white || pillColor == const Color(0xFFFCF6E5)
                                      ? [
                                          BoxShadow(
                                            color: Colors.black.withValues(alpha: 0.05),
                                            blurRadius: 4,
                                            offset: const Offset(0, 2),
                                          )
                                        ]
                                      : null,
                                ),
                                child: Text(pillText, style: TextStyle(color: pillTextColor, fontSize: 13, fontWeight: FontWeight.w500)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    // Lower half
                    Container(
                      color: lowerColor,
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: upperColor,
                              border: upperColor == lowerColor ? Border.all(color: Colors.grey.withValues(alpha: 0.2)) : null,
                            ),
                            child: Center(child: icon),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(title, style: TextStyle(color: textColor, fontSize: 16, fontWeight: FontWeight.bold)),
                                const SizedBox(height: 2),
                                Text(subtitle, style: TextStyle(color: subtitleColor, fontSize: 13)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 16),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 200),
                            transitionBuilder: (child, animation) => ScaleTransition(scale: animation, child: child),
                            child: isSelected
                                ? Container(
                                    key: const ValueKey('checked'),
                                    width: 24,
                                    height: 24,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: AppTheme.brandColor,
                                    ),
                                    child: const Icon(Icons.check, color: Colors.white, size: 16),
                                  )
                                : Icon(
                                    Icons.circle_outlined,
                                    key: const ValueKey('unchecked'),
                                    color: Colors.grey.withValues(alpha: 0.3),
                                    size: 24,
                                  ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Selection Border Overlay
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected ? AppTheme.brandColor : Colors.grey.withValues(alpha: 0.2),
                    width: isSelected ? 2 : 1,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      children: [
        const Text('Customize how SplitBugs looks on this device.', style: TextStyle(color: Colors.grey, fontSize: 14)),
        const SizedBox(height: 20),
        _buildThemeCard(
          id: 'system',
          title: 'System Default',
          subtitle: 'Auto light/dark',
          badgeText: 'Follows device',
          pillText: 'Auto light/dark',
          upperColor: const Color(0xFF2C2C2E),
          lowerColor: const Color(0xFF1C1C1E),
          textColor: Colors.white,
          subtitleColor: Colors.grey.shade500,
          pillColor: Colors.black.withValues(alpha: 0.3),
          pillTextColor: Colors.white,
          icon: const Icon(Icons.desktop_windows, color: Colors.white, size: 20),
        ),
        _buildThemeCard(
          id: 'light_white',
          title: 'Material You (White)',
          subtitle: 'Clean and bright',
          badgeText: 'Hello, White!',
          pillText: 'Clean and bright',
          upperColor: const Color(0xFFF3F4F6),
          lowerColor: Colors.white,
          textColor: Colors.black,
          subtitleColor: Colors.grey.shade600,
          pillColor: Colors.white,
          pillBorderColor: Colors.grey.shade300,
          pillTextColor: Colors.black,
          icon: const Text('W', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        _buildThemeCard(
          id: 'light_cream',
          title: 'Light (Cream)',
          subtitle: 'Warm and cozy',
          badgeText: 'Warm and cozy',
          pillText: 'Easy on the eyes',
          upperColor: const Color(0xFFEFE3C8),
          lowerColor: const Color(0xFFFCF6E5),
          textColor: Colors.black,
          subtitleColor: Colors.grey.shade600,
          pillColor: const Color(0xFFFCF6E5),
          pillBorderColor: const Color(0xFFDCCCA3),
          pillTextColor: Colors.black,
          icon: const Text('C', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        _buildThemeCard(
          id: 'dark_grey',
          title: 'Dark (Grey)',
          subtitle: 'Sleek grey tones',
          badgeText: 'Hello, Darkness!',
          pillText: 'Sleek grey tones',
          upperColor: const Color(0xFF3A3A3C),
          lowerColor: const Color(0xFF2C2C2E),
          textColor: Colors.white,
          subtitleColor: Colors.grey.shade500,
          pillColor: const Color(0xFF2C2C2E),
          pillTextColor: Colors.white,
          icon: const Text('G', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        _buildThemeCard(
          id: 'dark_amoled',
          title: 'Dark (AMOLED)',
          subtitle: 'Saves battery',
          badgeText: 'Pitch Black',
          pillText: 'Saves battery',
          upperColor: const Color(0xFF111111),
          lowerColor: Colors.black,
          textColor: Colors.white,
          subtitleColor: Colors.grey.shade600,
          pillColor: Colors.black,
          pillBorderColor: Colors.white24,
          pillTextColor: Colors.white,
          icon: const Text('A', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        _buildThemeCard(
          id: 'splitsbug',
          title: 'Splitsbug Theme',
          subtitle: 'Changes automatically',
          badgeText: 'Changes automatically',
          pillText: 'Time based shifts',
          upperColor: const Color(0xFF111111),
          lowerColor: Colors.black,
          textColor: Colors.white,
          subtitleColor: Colors.grey.shade600,
          pillColor: Colors.black,
          pillBorderColor: Colors.white24,
          pillTextColor: Colors.white,
          icon: const Icon(Icons.access_time, color: Colors.white, size: 20),
        ),
      ],
    );
  }
}

class ContactSupportSettingsView extends StatelessWidget {
  const ContactSupportSettingsView({super.key});

  Widget _buildCard({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(24),
      margin: const EdgeInsets.only(bottom: 24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.withValues(alpha: 0.15)),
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

  Widget _buildContactOption({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {},
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: AppTheme.brandColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: AppTheme.brandColor, size: 22),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1F1F1F))),
                      const SizedBox(height: 4),
                      Text(subtitle, style: TextStyle(fontSize: 14, color: Colors.grey.shade500)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeveloperContact() {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Colors.grey.withValues(alpha: 0.2)),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {},
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                ClipOval(
                  child: Image.asset(
                    'assets/images/developer_avatar.png',
                    width: 44,
                    height: 44,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Developer Email', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1F1F1F))),
                      const SizedBox(height: 4),
                      Text('kunalrabidas6@proton.me', style: TextStyle(fontSize: 14, color: Colors.grey.shade500)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      children: [
        // Main Contact Card
        _buildCard(
          child: Column(
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: BoxDecoration(
                  color: AppTheme.brandColor.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.phone_in_talk_outlined, color: AppTheme.brandColor, size: 32),
              ),
              const SizedBox(height: 24),
              const Text(
                "We're here to help",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Color(0xFF1F1F1F)),
              ),
              const SizedBox(height: 12),
              Text(
                "Click any card to copy contact details. Double-click to open your mail or phone app directly.",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14, color: Colors.grey.shade500, height: 1.5),
              ),
              const SizedBox(height: 32),
              _buildContactOption(
                icon: Icons.email_outlined,
                title: 'Email Support',
                subtitle: 'splitsbug.app@gmail.com',
              ),
              _buildContactOption(
                icon: CupertinoIcons.phone,
                title: 'Call Us',
                subtitle: '+1 (800) 555-0199',
              ),
            ],
          ),
        ),

        // Developer Details Card
        _buildCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "DEVELOPER'S CONTACT DETAILS",
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey.shade500, letterSpacing: 1.1),
              ),
              const SizedBox(height: 16),
              _buildDeveloperContact(),
              const SizedBox(height: 16),
              Text(
                "Click to copy email address. Double-click to open your email client.",
                style: TextStyle(fontSize: 12, color: Colors.grey.shade500),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
