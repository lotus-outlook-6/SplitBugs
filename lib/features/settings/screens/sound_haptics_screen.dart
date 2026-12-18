import 'package:flutter/material.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';

class SoundHapticsScreen extends StatefulWidget {
  const SoundHapticsScreen({super.key});

  @override
  State<SoundHapticsScreen> createState() => _SoundHapticsScreenState();
}

class _SoundHapticsScreenState extends State<SoundHapticsScreen> {
  late bool _soundEnabled;
  late bool _hapticsEnabled;

  @override
  void initState() {
    super.initState();
    _soundEnabled = FeedbackService.isSoundEnabled;
    _hapticsEnabled = FeedbackService.isHapticsEnabled;
  }

  Future<void> _toggleSound(bool value) async {
    await FeedbackService.setSoundEnabled(value);
    if (!mounted) return;
    setState(() => _soundEnabled = value);
    if (value) {
      FeedbackService.playNotificationChime();
    } else {
      FeedbackService.lightImpact();
    }
  }

  Future<void> _toggleHaptics(bool value) async {
    await FeedbackService.setHapticsEnabled(value);
    if (!mounted) return;
    setState(() => _hapticsEnabled = value);
    if (value) {
      FeedbackService.mediumImpact();
    } else {
      FeedbackService.playTapSound();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final onSurface = cs.onSurface;
    final secondary = theme.textTheme.bodySmall?.color ?? Colors.grey;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.scaffoldBackgroundColor,
        elevation: 0,
        scrolledUnderElevation: 0,
        leadingWidth: 68,
        leading: Padding(
          padding: const EdgeInsets.only(left: 20),
          child: Center(
            child: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: theme.cardColor,
                border: Border.all(color: theme.dividerColor),
              ),
              clipBehavior: Clip.antiAlias,
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: () {
                    FeedbackService.lightImpact();
                    Navigator.of(context).pop();
                  },
                  child: Icon(Icons.arrow_back, color: onSurface, size: 20),
                ),
              ),
            ),
          ),
        ),
        titleSpacing: 8,
        title: Text(
          'Sound & Haptics',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: onSurface,
            letterSpacing: -0.4,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(height: 1, thickness: 1, color: theme.dividerColor),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          _SectionLabel('FEEDBACK PREFERENCES', secondary),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: theme.dividerColor),
            ),
            child: Column(
              children: [
                _ToggleRow(
                  icon: Icons.volume_up_outlined,
                  title: 'Sound Effects',
                  subtitle: 'Android-style tap clicks, chimes & settlement sounds',
                  value: _soundEnabled,
                  onChanged: _toggleSound,
                ),
                Divider(height: 1, thickness: 1, color: theme.dividerColor),
                _ToggleRow(
                  icon: Icons.vibration_outlined,
                  title: 'Haptic Feedback',
                  subtitle: 'Tactile vibration for buttons, tabs & passcode keys',
                  value: _hapticsEnabled,
                  onChanged: _toggleHaptics,
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          _SectionLabel('TEST FEEDBACK', secondary),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: theme.dividerColor),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Preview how each interaction sounds and feels',
                  style: TextStyle(
                    fontSize: 13,
                    color: secondary,
                  ),
                ),
                const SizedBox(height: 14),
                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  childAspectRatio: 2.55,
                  children: [
                    _PreviewTile(
                      icon: Icons.touch_app_outlined,
                      label: 'Tap Click',
                      color: AppTheme.brandColor,
                      onTap: () => FeedbackService.selectionClick(),
                    ),
                    _PreviewTile(
                      icon: Icons.receipt_long_outlined,
                      label: 'Expense Chime',
                      color: const Color(0xFF4CAF50),
                      onTap: () => FeedbackService.playExpenseAdded(),
                    ),
                    _PreviewTile(
                      icon: Icons.check_circle_outline_rounded,
                      label: 'Settled Up',
                      color: const Color(0xFF26A69A),
                      onTap: () => FeedbackService.playSettledUp(),
                    ),
                    _PreviewTile(
                      icon: Icons.notifications_active_outlined,
                      label: 'Notification',
                      color: const Color(0xFFFFA726),
                      onTap: () => FeedbackService.playNotificationChime(),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String text;
  final Color color;

  const _SectionLabel(this.text, this.color);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: color,
          letterSpacing: 1.1,
        ),
      ),
    );
  }
}

class _ToggleRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const _ToggleRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final secondary = theme.textTheme.bodySmall?.color ?? Colors.grey;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppTheme.brandColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: AppTheme.brandColor, size: 20),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: onSurface,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: secondary,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch.adaptive(
            value: value,
            activeThumbColor: AppTheme.brandColor,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}

class _PreviewTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _PreviewTile({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: color.withValues(alpha: 0.1),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          child: Row(
            children: [
              Icon(icon, size: 18, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
