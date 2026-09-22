import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/features/settings/screens/export_data_screen.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:splitsbug_app/features/settings/screens/edit_profile_screen.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/widgets/user_avatar.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  String _userName = 'John Doe';
  String _userEmail = 'john.doe@example.com';
  String _pfpBase64 = '';
  String _themeColor = '';

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  Future<void> _loadUserProfile() async {
    final name = StorageService.getString('user_name');
    final email = StorageService.getString('user_email');
    final pfpBase64 = StorageService.getString('user_pfp_base64');
    final themeColor = StorageService.getString('user_pfp_color');
    
    if (mounted) {
      setState(() {
        if (name != null && name.isNotEmpty) _userName = name;
        if (email != null && email.isNotEmpty) _userEmail = email;
        if (pfpBase64 != null) _pfpBase64 = pfpBase64;
        if (themeColor != null) _themeColor = themeColor;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      children: [
        // Profile Header
        Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            UserAvatar(
              radius: 48,
              name: _userName,
              base64Image: _pfpBase64,
              themeColorHex: _themeColor,
            ),
            const SizedBox(height: 16),
            Text(
              _userName,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: Color(0xFF1F1F1F),
                letterSpacing: -1.0,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              _userEmail,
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
                onPressed: () async {
                  await context.push('/settings/edit-profile');
                  _loadUserProfile();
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
            _buildSettingsTile(context, Icons.notifications_outlined, 'Notification settings', route: '/settings/notifications'),
            _buildSettingsTile(context, Icons.lock_outline, 'Security', route: '/settings/security'),
            _buildSettingsTile(context, Icons.palette_outlined, 'Appearance', route: '/settings/appearance'),
          ]),
          const SizedBox(height: 32),

          // Feedback & Support Section
          _buildSectionHeader('FEEDBACK & SUPPORT'),
          const SizedBox(height: 12),
          _buildSettingsGroup([
            _buildSettingsTile(context, Icons.star_outline, 'Rate SplitBugs', isNavigable: false),
            _buildSettingsTile(context, Icons.help_outline, 'Contact Support', route: '/settings/contact-support'),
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

  Widget _buildSettingsTile(BuildContext context, IconData icon, String title, {bool isNavigable = true, String? route}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        hoverColor: Colors.grey.withValues(alpha: 0.1),
        splashColor: AppTheme.brandColor.withValues(alpha: 0.1),
        highlightColor: Colors.grey.withValues(alpha: 0.15),
        onTap: () {
          if (isNavigable && route != null) {
            context.go(route);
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

