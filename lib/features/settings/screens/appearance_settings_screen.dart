import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:splitsbug_app/core/theme/theme_provider.dart';

class AppearanceSettingsScreen extends StatefulWidget {
  const AppearanceSettingsScreen({super.key});
  @override
  State<AppearanceSettingsScreen> createState() => _AppearanceSettingsScreenState();
}
class _AppearanceSettingsScreenState extends State<AppearanceSettingsScreen> {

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
    bool isSelected = context.watch<ThemeProvider>().currentThemeId == id;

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
                  context.read<ThemeProvider>().setTheme(id);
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
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: Theme.of(context).scaffoldBackgroundColor,
        elevation: 0,
        titleSpacing: 24,
        title: Row(
          children: [
            Container(
              margin: const EdgeInsets.only(right: 4),
              decoration: BoxDecoration(
                color: Colors.grey.withValues(alpha: 0.05),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                padding: EdgeInsets.zero,
                icon: Icon(Icons.arrow_back, color: Theme.of(context).colorScheme.onSurface, size: 24),
                onPressed: () {
                  context.pop();
                },
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Appearance',
              style: TextStyle(
                color: Theme.of(context).colorScheme.onSurface,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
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
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      children: [
        Text('Customize how SplitBugs looks on this device.', style: TextStyle(color: Theme.of(context).textTheme.bodySmall?.color, fontSize: 14)),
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
          upperColor: const Color(0xFFF5EEDB),
          lowerColor: const Color(0xFFFFFDF8),
          textColor: const Color(0xFF2E2415),
          subtitleColor: const Color(0xFF7D705C),
          pillColor: const Color(0xFFFFFDF8),
          pillBorderColor: const Color(0xFFDECFA8),
          pillTextColor: const Color(0xFF2E2415),
          icon: const Text('C', style: TextStyle(color: Color(0xFF2E2415), fontWeight: FontWeight.bold, fontSize: 16)),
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
          upperColor: const Color(0xFF4F46E5),
          lowerColor: const Color(0xFF312E81),
          textColor: Colors.white,
          subtitleColor: Colors.white70,
          pillColor: Colors.white.withValues(alpha: 0.15),
          pillBorderColor: Colors.white24,
          pillTextColor: Colors.white,
          icon: const Icon(Icons.access_time, color: Colors.white, size: 20),
        ),
      ],
      ),
    );
  }
}

