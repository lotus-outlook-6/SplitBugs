import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:splitsbug_app/core/services/android_toast_service.dart';
import 'package:splitsbug_app/core/utils/ui_scale.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';
import 'package:splitsbug_app/features/settings/screens/about_legal_screen.dart';
import 'package:splitsbug_app/features/settings/screens/debug_menu_screen.dart';
import 'package:splitsbug_app/features/settings/screens/sound_haptics_screen.dart';
import 'package:splitsbug_app/core/services/app_lock_service.dart';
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
  Timer? _versionResetTimer;
  bool _isDeveloperMode = false;

  @override
  void initState() {
    super.initState();
    _isDeveloperMode = StorageService.getBool('is_developer_mode') ?? false;
    _loadUserProfile();
  }

  @override
  void dispose() {
    _versionResetTimer?.cancel();
    super.dispose();
  }

  Route<T> _buildSlideRoute<T>(Widget page) {
    return PageRouteBuilder<T>(
      transitionDuration: const Duration(milliseconds: 620),
      reverseTransitionDuration: const Duration(milliseconds: 540),
      pageBuilder: (context, animation, secondaryAnimation) => page,
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        // Matches buildAuthTransitionPage used by Contact Support & other settings routes
        const softCurve = Cubic(0.25, 0.1, 0.25, 1.0);
        final primaryCurve = CurvedAnimation(
          parent: animation,
          curve: softCurve,
          reverseCurve: softCurve,
        );
        final secondaryCurve = CurvedAnimation(
          parent: secondaryAnimation,
          curve: softCurve,
          reverseCurve: softCurve,
        );

        final inSlide = Tween<Offset>(
          begin: const Offset(1.0, 0.0),
          end: Offset.zero,
        ).animate(primaryCurve);

        final outSlide = Tween<Offset>(
          begin: Offset.zero,
          end: const Offset(-0.25, 0.0),
        ).animate(secondaryCurve);

        return SlideTransition(
          position: outSlide,
          child: AnimatedBuilder(
            animation: secondaryCurve,
            builder: (context, staticChild) {
              final dimVal = secondaryCurve.value;
              return Stack(
                children: [
                  staticChild!,
                  if (dimVal > 0.001)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: ColoredBox(
                          color: Colors.black.withValues(alpha: 0.10 * dimVal),
                        ),
                      ),
                    ),
                ],
              );
            },
            child: SlideTransition(
              position: inSlide,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 32,
                      spreadRadius: 0,
                      offset: const Offset(-5, 0),
                    ),
                  ],
                ),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }

  Future<void> _openDeveloperHub() async {
    await Navigator.of(context, rootNavigator: true).push(
      _buildSlideRoute(const DebugMenuScreen()),
    );
    if (!mounted) return;
    setState(() {
      _isDeveloperMode = StorageService.getBool('is_developer_mode') ?? false;
    });
  }

  Future<void> _handleVersionTap() async {
    if (_isDeveloperMode) {
      FeedbackService.selectionClick();
      await AndroidToastService.show(context, 'You are already a developer');
      return;
    }

    _versionTapCount++;
    _versionResetTimer?.cancel();
    _versionResetTimer = Timer(const Duration(milliseconds: 1600), () {
      _versionTapCount = 0;
    });
    FeedbackService.selectionClick();

    // Sequence: 5 -> 4 -> 3 -> 2 -> 1 -> "You are a developer now!"
    final remaining = 6 - _versionTapCount;
    if (remaining > 0) {
      final word = remaining == 1 ? 'time' : 'times';
      await AndroidToastService.show(
        context,
        'Press $remaining more $word to become a developer',
      );
      return;
    }

    _versionResetTimer?.cancel();
    _versionTapCount = 0;
    await StorageService.setBool('is_developer_mode', true);
    if (!mounted) return;
    setState(() {
      _isDeveloperMode = true;
    });
    await AndroidToastService.show(context, 'You are a developer now!');
    FeedbackService.mediumImpact();
    await _openDeveloperHub();
  }

  void _openSoundAndHapticsScreen() {
    Navigator.of(context, rootNavigator: true).push(
      _buildSlideRoute(const SoundHapticsScreen()),
    );
  }

  void _openLegalScreen(LegalDocumentType type) {
    Navigator.of(context, rootNavigator: true).push(
      _buildSlideRoute(AboutLegalScreen(type: type)),
    );
  }

  Future<void> _openRateSplitBugs() async {
    final uri = Uri.parse('https://forms.gle/L5eN2T8jMvHC4jdw8');
    try {
      bool launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
      if (!launched && mounted) {
        await AndroidToastService.show(context, 'Could not open feedback form');
      }
    } catch (_) {
      if (mounted) {
        await AndroidToastService.show(context, 'Could not open feedback form');
      }
    }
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
    final hPad = UiScale.hPadding(context, wide: 24, medium: 20, compact: 14);
    final vPad = UiScale.space(context, 32);

    return ListView(
      padding: EdgeInsets.symmetric(horizontal: hPad, vertical: vPad),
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
          ],
        ),
        const SizedBox(height: 28),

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
          _buildSettingsTile(context, Icons.star_outline, 'Rate SplitBugs', onTap: _openRateSplitBugs),
          _buildSettingsTile(context, Icons.help_outline, 'Contact Support', route: '/settings/contact-support'),
        ]),
        const SizedBox(height: 32),

        // Legal & About Section
        _buildSectionHeader(context, 'LEGAL & ABOUT'),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            border: Border.all(color: divider),
            borderRadius: BorderRadius.circular(16),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: Column(
              children: [
                _buildSettingsTile(
                  context,
                  Icons.privacy_tip_outlined,
                  'Privacy Policy',
                  onTap: () => _openLegalScreen(LegalDocumentType.privacyPolicy),
                ),
                Divider(height: 1, thickness: 1, color: divider),
                _buildSettingsTile(
                  context,
                  Icons.description_outlined,
                  'Terms of Service',
                  onTap: () => _openLegalScreen(LegalDocumentType.termsOfService),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  child: _isDeveloperMode
                      ? Column(
                          children: [
                            Divider(height: 1, thickness: 1, color: divider),
                            _buildSettingsTile(
                              context,
                              Icons.developer_mode_outlined,
                              'Developer Hub',
                              onTap: _openDeveloperHub,
                            ),
                          ],
                        )
                      : const SizedBox(width: double.infinity, height: 0),
                ),
                Divider(height: 1, thickness: 1, color: divider),
                _buildSettingsTile(
                  context,
                  Icons.info_outline,
                  'App Info & Changelog',
                  onTap: () => _openLegalScreen(LegalDocumentType.appInfoChangelog),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 32),

        // Log Out Button
        OutlinedButton(
          onPressed: () {
            FeedbackService.heavyImpact();
            _confirmLogout(context);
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

  void _confirmLogout(BuildContext context) {
    final theme = Theme.of(context);
    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: theme.cardColor,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: theme.dividerColor),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  color: Colors.red,
                  size: 28,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Log out?',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Are you sure you want to log out of your SplitBugs account on this device?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: theme.textTheme.bodySmall?.color,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        FeedbackService.lightImpact();
                        Navigator.pop(dialogContext);
                      },
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(color: theme.dividerColor),
                      ),
                      child: Text(
                        'Cancel',
                        style: TextStyle(
                          color: theme.colorScheme.onSurface,
                          fontSize: 16,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () async {
                        FeedbackService.heavyImpact();
                        Navigator.pop(dialogContext);
                        await StorageService.setBool('is_logged_in', false);
                        await StorageService.setBool('is_logged_out', true);
                        AppLockService.reset();
                        MainScreen.hasFinishedInitialSplash = false;
                        MainScreen.showSplashFromLogin = false;
                        if (context.mounted) {
                          context.go('/login');
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      child: const Text(
                        'Log out',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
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
