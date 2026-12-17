import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/features/settings/screens/debug_menu_screen.dart';
import 'package:splitsbug_app/features/settings/screens/sound_haptics_screen.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/services/storage_service.dart';
import 'package:splitsbug_app/core/widgets/user_avatar.dart';
import 'package:splitsbug_app/features/main/screens/main_screen.dart';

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
  int _versionTapCount = 0;
  DateTime? _lastVersionTap;

  @override
  void initState() {
    super.initState();
    _loadUserProfile();
  }

  void _handleVersionTap() {
    final now = DateTime.now();
    if (_lastVersionTap == null || now.difference(_lastVersionTap!).inSeconds > 2) {
      _versionTapCount = 1;
    } else {
      _versionTapCount++;
    }
    _lastVersionTap = now;

    if (_versionTapCount >= 5) {
      _versionTapCount = 0;
      FeedbackService.mediumImpact();
      Navigator.of(context, rootNavigator: true).push(
        MaterialPageRoute(builder: (_) => const DebugMenuScreen()),
      );
    }
  }

  void _openSoundAndHapticsScreen() {
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(builder: (_) => const SoundHapticsScreen()),
    );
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
    final cs = Theme.of(context).colorScheme;
    final divider = Theme.of(context).dividerColor;
    final onSurface = cs.onSurface;
    final secondary = Theme.of(context).textTheme.bodySmall?.color ?? Colors.grey;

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
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: onSurface,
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
                color: secondary,
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton(
                onPressed: () async {
                  FeedbackService.lightImpact();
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
                    BorderSide(color: divider),
                  ),
                  foregroundColor: WidgetStateProperty.all(onSurface),
                  overlayColor: WidgetStateProperty.resolveWith<Color?>(
                    (Set<WidgetState> states) {
                      if (states.contains(WidgetState.hovered)) {
                        return onSurface.withValues(alpha: 0.06);
                      }
                      if (states.contains(WidgetState.pressed)) {
                        return onSurface.withValues(alpha: 0.12);
                      }
                      return null;
                    },
                  ),
                ),
                child: Text(
                  'Edit Profile',
                  style: TextStyle(
                    color: onSurface,
                    fontSize: 15,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 32),
            Divider(height: 1, thickness: 1, color: divider),
          ],
        ),
        const SizedBox(height: 32),

        // Preferences Section
        _buildSectionHeader(context, 'PREFERENCES'),
        const SizedBox(height: 12),
        _buildSettingsGroup(context, [
          _buildSettingsTile(context, Icons.notifications_outlined, 'Notification', route: '/settings/notifications'),
          _buildSettingsTile(context, Icons.volume_up_outlined, 'Sound & Haptics', onTap: _openSoundAndHapticsScreen),
          _buildSettingsTile(context, Icons.lock_outline, 'Security', route: '/settings/security'),
          _buildSettingsTile(context, Icons.palette_outlined, 'Appearance', route: '/settings/appearance'),
        ]),
        const SizedBox(height: 32),

        // Feedback & Support Section
        _buildSectionHeader(context, 'FEEDBACK & SUPPORT'),
        const SizedBox(height: 12),
        _buildSettingsGroup(context, [
          _buildSettingsTile(context, Icons.star_outline, 'Rate SplitBugs', isNavigable: false),
          _buildSettingsTile(context, Icons.help_outline, 'Contact Support', route: '/settings/contact-support'),
        ]),
        const SizedBox(height: 32),

        // Log Out Button
        OutlinedButton(
          onPressed: () async {
            FeedbackService.mediumImpact();
            await StorageService.setBool('is_logged_in', false);
            await StorageService.setBool('is_logged_out', true);
            MainScreen.hasFinishedInitialSplash = false;
            MainScreen.showSplashFromLogin = false;
            if (context.mounted) {
              context.go('/login');
            }
          },
          style: ButtonStyle(
            padding: WidgetStateProperty.all(const EdgeInsets.symmetric(vertical: 16)),
            shape: WidgetStateProperty.all(
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            side: WidgetStateProperty.resolveWith<BorderSide>((states) {
              if (states.contains(WidgetState.hovered) || states.contains(WidgetState.pressed)) {
                return BorderSide(color: Colors.red.withValues(alpha: 0.4));
              }
              return BorderSide(color: divider);
            }),
            overlayColor: WidgetStateProperty.resolveWith<Color?>((states) {
              if (states.contains(WidgetState.hovered)) return Colors.red.withValues(alpha: 0.08);
              if (states.contains(WidgetState.pressed)) return Colors.red.withValues(alpha: 0.15);
              return null;
            }),
            foregroundColor: WidgetStateProperty.all(Colors.red),
          ),
          child: const Text('Log out', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
        ),
        const SizedBox(height: 48),

        // Footer
        Column(
          children: [
            RichText(
              text: TextSpan(
                style: TextStyle(fontFamily: 'Plus Jakarta Sans', color: secondary, fontSize: 14),
                children: [
                  const TextSpan(text: 'Made with '),
                  const TextSpan(text: '❤️', style: TextStyle(fontSize: 12)),
                  const TextSpan(text: ' by '),
                  TextSpan(
                    text: 'Lotus Outlook 6',
                    style: TextStyle(fontWeight: FontWeight.bold, color: onSurface),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Privacy Policy',
              style: TextStyle(color: AppTheme.brandColor, fontSize: 14, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _handleVersionTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Text('v1.0.0', style: TextStyle(color: secondary, fontSize: 12)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Text(
      title,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        color: Theme.of(context).textTheme.bodySmall?.color,
        letterSpacing: 1.2,
      ),
    );
  }

  Widget _buildSettingsGroup(BuildContext context, List<Widget> tiles) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).dividerColor),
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
                if (!isLast) Divider(height: 1, thickness: 1, color: Theme.of(context).dividerColor),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildSettingsTile(BuildContext context, IconData icon, String title, {bool isNavigable = true, String? route, VoidCallback? onTap}) {
    final onSurface = Theme.of(context).colorScheme.onSurface;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        hoverColor: onSurface.withValues(alpha: 0.05),
        splashColor: AppTheme.brandColor.withValues(alpha: 0.1),
        highlightColor: onSurface.withValues(alpha: 0.08),
        onTap: () {
          FeedbackService.lightImpact();
          if (onTap != null) {
            onTap();
          } else if (isNavigable && route != null) {
            context.go(route);
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Row(
            children: [
              Icon(icon, color: onSurface.withValues(alpha: 0.75), size: 24),
              const SizedBox(width: 16),
              Expanded(
                child: Text(title, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500, color: onSurface)),
              ),
              Icon(Icons.chevron_right, color: onSurface.withValues(alpha: 0.35), size: 20),
            ],
          ),
        ),
      ),
    );
  }
}
