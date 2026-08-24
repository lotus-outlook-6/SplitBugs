import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        centerTitle: false,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        titleSpacing: 24, // Matches the standard padding
        title: const Text(
          'Account Settings',
          style: TextStyle(
            color: Color(0xFF1F1F1F),
            fontSize: 24,
            fontWeight: FontWeight.w700,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.0),
          child: Container(
            color: Colors.grey.withValues(alpha: 0.2),
            height: 1.0,
          ),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
        children: [
          // Profile Header
          Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              const CircleAvatar(
                radius: 40, // Reverted to normal size
                backgroundColor: AppTheme.brandColor,
                child: Icon(Icons.person, color: Colors.white, size: 40), 
              ),
              const SizedBox(height: 16),
              const Text(
                'John Doe',
                style: TextStyle(
                  fontSize: 24, // Reverted to normal size
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1F1F1F),
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'john.doe@example.com',
                style: TextStyle(
                  fontSize: 14, // Reverted to normal size
                  color: Colors.grey.shade500,
                ),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton.tonal(
                  onPressed: () {},
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.grey.shade100, // Light grey background to make it visible
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(100),
                      side: BorderSide(color: Colors.grey.withValues(alpha: 0.4), width: 1), // Stronger border
                    ),
                  ),
                  child: const Text(
                    'Edit Profile',
                    style: TextStyle(
                      color: Color(0xFF1F1F1F),
                      fontSize: 15,
                      fontWeight: FontWeight.w600, // Bolder text
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              Divider(
                height: 1,
                thickness: 1,
                color: Colors.grey.withValues(alpha: 0.2),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // Preferences Section
          _buildSectionHeader('PREFERENCES'),
          const SizedBox(height: 12),
          _buildSettingsGroup([
            _buildSettingsTile(Icons.notifications_outlined, 'Notification settings'),
            _buildSettingsTile(Icons.lock_outline, 'Security'),
            _buildSettingsTile(Icons.palette_outlined, 'Appearance'),
          ]),
          const SizedBox(height: 32),

          // Feedback & Support Section
          _buildSectionHeader('FEEDBACK & SUPPORT'),
          const SizedBox(height: 12),
          _buildSettingsGroup([
            _buildSettingsTile(Icons.star_outline, 'Rate SplitBugs'),
            _buildSettingsTile(Icons.help_outline, 'Contact Support'),
          ]),
          const SizedBox(height: 32),

          // Log Out Button
          OutlinedButton(
            onPressed: () {
              context.go('/login');
            },
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              side: BorderSide(color: Colors.grey.withValues(alpha: 0.3)), 
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text(
              'Log out',
              style: TextStyle(
                color: Colors.red,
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
      ),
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

  Widget _buildSettingsTile(IconData icon, String title) {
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
      onTap: () {}, // Intentionally empty as requested
    );
  }
}
