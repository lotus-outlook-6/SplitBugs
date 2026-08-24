import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';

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
                child: Text(
                  'JD',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.brandColor,
                    letterSpacing: -1.0,
                  ),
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
                onPressed: () {},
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

class SettingsSubScreen extends StatelessWidget {
  final String title;

  const SettingsSubScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    Widget content;
    if (title == 'Notification settings') {
      content = const NotificationSettingsView();
    } else if (title == 'Security') {
      content = const SecuritySettingsView();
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
                activeColor: Colors.white,
                activeTrackColor: AppTheme.brandColor,
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: Colors.grey.withValues(alpha: 0.3),
                trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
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
  const SecuritySettingsView({super.key});

  @override
  State<SecuritySettingsView> createState() => _SecuritySettingsViewState();
}

class _SecuritySettingsViewState extends State<SecuritySettingsView> {
  bool _pinLock = false;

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

  @override
  Widget build(BuildContext context) {
    return ListView(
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
          child: Row(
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
                onChanged: (v) => setState(() => _pinLock = v),
                activeColor: Colors.white,
                activeTrackColor: AppTheme.brandColor,
                inactiveThumbColor: Colors.white,
                inactiveTrackColor: Colors.grey.withValues(alpha: 0.3),
                trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
              ),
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
                  onPressed: () {},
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
                  onPressed: () {},
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
