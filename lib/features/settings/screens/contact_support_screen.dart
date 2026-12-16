import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';

class ContactSupportScreen extends StatelessWidget {
  const ContactSupportScreen({super.key});

  Future<void> _copyToClipboard(BuildContext context, String text, String label) async {
    await Clipboard.setData(ClipboardData(text: text));
    HapticFeedback.lightImpact();
    if (!context.mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Text('$label copied to clipboard'),
          ],
        ),
        backgroundColor: const Color(0xFF1E293B),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Future<void> _openDialer(BuildContext context, String phone) async {
    final cleanNumber = phone.replaceAll(RegExp(r'[^\d+]'), '');
    final uri = Uri(scheme: 'tel', path: cleanNumber);
    try {
      bool launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
      if (!launched && context.mounted) {
        await _copyToClipboard(context, phone, 'Phone number');
      }
    } catch (_) {
      if (context.mounted) {
        await _copyToClipboard(context, phone, 'Phone number');
      }
    }
  }

  Future<void> _openEmail(BuildContext context, String email, String label) async {
    final uri = Uri(scheme: 'mailto', path: email);
    try {
      bool launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!launched) {
        launched = await launchUrl(uri, mode: LaunchMode.platformDefault);
      }
      if (!launched && context.mounted) {
        await _copyToClipboard(context, email, label);
      }
    } catch (_) {
      if (context.mounted) {
        await _copyToClipboard(context, email, label);
      }
    }
  }

  Widget _buildCard({required BuildContext context, required Widget child}) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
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
    required BuildContext context,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    required VoidCallback onDoubleTap,
  }) {
    final theme = Theme.of(context);
    final secondaryText = theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7) ?? Colors.grey.shade500;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: onTap,
          onDoubleTap: onDoubleTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: AppTheme.brandColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, color: AppTheme.brandColor, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface)),
                      const SizedBox(height: 2),
                      Text(subtitle, style: TextStyle(fontSize: 13, color: secondaryText)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Copy',
                  icon: Icon(Icons.copy_rounded, size: 18, color: secondaryText),
                  onPressed: onTap,
                ),
                IconButton(
                  tooltip: 'Open',
                  icon: Icon(Icons.open_in_new_rounded, size: 18, color: AppTheme.brandColor),
                  onPressed: onDoubleTap,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDeveloperContact(BuildContext context) {
    final theme = Theme.of(context);
    final secondaryText = theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7) ?? Colors.grey.shade500;
    const devEmail = 'kunalrabidas6@proton.me';

    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: theme.dividerColor),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: () => _copyToClipboard(context, devEmail, 'Developer email'),
          onDoubleTap: () => _openEmail(context, devEmail, 'Developer email'),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                ClipOval(
                  child: Image.asset(
                    'assets/images/developer_avatar.png',
                    width: 38,
                    height: 38,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Developer Email', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface)),
                      const SizedBox(height: 2),
                      Text(devEmail, style: TextStyle(fontSize: 13, color: secondaryText)),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Copy',
                  icon: Icon(Icons.copy_rounded, size: 18, color: secondaryText),
                  onPressed: () => _copyToClipboard(context, devEmail, 'Developer email'),
                ),
                IconButton(
                  tooltip: 'Open Mail',
                  icon: Icon(Icons.open_in_new_rounded, size: 18, color: AppTheme.brandColor),
                  onPressed: () => _openEmail(context, devEmail, 'Developer email'),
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
    final theme = Theme.of(context);
    final secondaryText = theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7) ?? Colors.grey.shade500;
    const supportEmail = 'splitsbug.app@gmail.com';
    const supportPhone = '+1 (800) 555-0199';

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
                  context.pop();
                },
              ),
            ),
            const SizedBox(width: 12),
            Text(
              'Contact Support',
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
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        children: [
          // Main Contact Card
          _buildCard(
            context: context,
            child: Column(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppTheme.brandColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.phone_in_talk_outlined, color: AppTheme.brandColor, size: 26),
                ),
                const SizedBox(height: 14),
                Text(
                  "We're here to help",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: theme.colorScheme.onSurface),
                ),
                const SizedBox(height: 8),
                Text(
                  "Click any card to copy contact details. Double-click to open your mail or phone app directly.",
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: secondaryText, height: 1.4),
                ),
                const SizedBox(height: 20),
                _buildContactOption(
                  context: context,
                  icon: Icons.email_outlined,
                  title: 'Email Support',
                  subtitle: supportEmail,
                  onTap: () => _copyToClipboard(context, supportEmail, 'Support email'),
                  onDoubleTap: () => _openEmail(context, supportEmail, 'Support email'),
                ),
                _buildContactOption(
                  context: context,
                  icon: CupertinoIcons.phone,
                  title: 'Call Us',
                  subtitle: supportPhone,
                  onTap: () => _copyToClipboard(context, supportPhone, 'Phone number'),
                  onDoubleTap: () => _openDialer(context, supportPhone),
                ),
              ],
            ),
          ),

          // Developer Details Card
          _buildCard(
            context: context,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "DEVELOPER'S CONTACT DETAILS",
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: secondaryText, letterSpacing: 1.1),
                ),
                const SizedBox(height: 16),
                _buildDeveloperContact(context),
                const SizedBox(height: 16),
                Text(
                  "Click to copy email address. Double-click to open your email client.",
                  style: TextStyle(fontSize: 12, color: secondaryText),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
