import 'package:flutter/material.dart';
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
    );
  }

  Widget _buildSettingsTile(BuildContext context, IconData icon, String title, {bool isNavigable = true}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      leading: Icon(icon, color: const Color(0xFF1F1F1F).withValues(alpha: 0.7), size: 24),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w500,
          color: Color(0xFF1F1F1F),
        ),
      ),
      trailing: Icon(Icons.chevron_right, color: Colors.grey.withValues(alpha: 0.5), size: 20),
      onTap: () {
        if (isNavigable && onOpenSubPage != null) {
          onOpenSubPage!(title);
        }
      },
    );
  }
}

class SettingsSubScreen extends StatelessWidget {
  final String title;

  const SettingsSubScreen({super.key, required this.title});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.white,
      child: const Center(
        child: SizedBox(), // Empty body as requested
      ),
    );
  }
}
