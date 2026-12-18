import 'package:flutter/material.dart';
import 'package:splitsbug_app/core/services/feedback_service.dart';
import 'package:splitsbug_app/core/theme/app_theme.dart';

enum LegalDocumentType {
  privacyPolicy,
  termsOfService,
  appInfoChangelog,
}

class AboutLegalScreen extends StatelessWidget {
  final LegalDocumentType type;

  const AboutLegalScreen({super.key, required this.type});

  String get _title {
    switch (type) {
      case LegalDocumentType.privacyPolicy:
        return 'Privacy Policy';
      case LegalDocumentType.termsOfService:
        return 'Terms of Service';
      case LegalDocumentType.appInfoChangelog:
        return 'App Info & Changelog';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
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
          _title,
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
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          28 + MediaQuery.paddingOf(context).bottom,
        ),
        children: _buildSections(context, onSurface, secondary),
      ),
    );
  }

  List<Widget> _buildSections(BuildContext context, Color onSurface, Color secondary) {
    switch (type) {
      case LegalDocumentType.privacyPolicy:
        return [
          const _DocCard(
            heading: 'Your Data & Privacy',
            body:
                'SplitBugs keeps your profile details, groups, expenses, settlements, comments, and notification preferences organized safely on your device inside your account.',
          ),
          const _DocCard(
            heading: 'App Access & Device Features',
            body:
                '• Notifications: Used to alert you about deadline payment reminders, expenses, and group activity.\n'
                '• Tactile Haptics: Used when interacting with buttons, tabs, and controls (configurable in Sound & Haptics).\n'
                '• Camera & Gallery: Used only when you choose to set a custom profile or group picture.',
          ),
          const _DocCard(
            heading: 'Account Control',
            body:
                'Each registered account maintains its own separate workspace. You can delete your account and associated records anytime from Settings → Security.',
          ),
        ];

      case LegalDocumentType.termsOfService:
        return [
          const _DocCard(
            heading: '1. Using SplitBugs',
            body:
                'SplitBugs helps friends, roommates, and trip groups track shared expenses and calculate settlements transparently. SplitBugs does not process or transfer bank funds directly.',
          ),
          const _DocCard(
            heading: '2. Accuracy of Splits',
            body:
                'Group admins and members are responsible for verifying amounts, payer selections, and settlement confirmations recorded within each group.',
          ),
          const _DocCard(
            heading: '3. Data Stewardship',
            body:
                'Uninstalling the app or resetting your account storage clears your saved groups and expense history.',
          ),
        ];

      case LegalDocumentType.appInfoChangelog:
        return [
          const _DocCard(
            badge: 'v1.0.0',
            heading: 'SplitBugs — Expense Tracker & Settler',
            body:
                'Built with Flutter & Material You.\n'
                'Currency symbols and number formatting automatically adapt to your registered country code.',
          ),
          const _DocCard(
            heading: 'What\'s Included',
            body:
                '• Isolated multi-user accounts\n'
                '• Smart expense calculator & category auto-matching\n'
                '• Interactive settlement breakdowns & share formatting\n'
                '• Deadline-aware payment reminders & system notifications\n'
                '• Sound effects, medium tactile haptics & 4-digit squircle App Lock\n'
                '• Pure Dark, Light White & Light Cream themes',
          ),
        ];
    }
  }
}

class _DocCard extends StatelessWidget {
  final String? badge;
  final String heading;
  final String body;

  const _DocCard({
    this.badge,
    required this.heading,
    required this.body,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final onSurface = theme.colorScheme.onSurface;
    final secondary = theme.textTheme.bodySmall?.color ?? Colors.grey;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (badge != null) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.brandColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                badge!,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.brandColor,
                ),
              ),
            ),
            const SizedBox(height: 10),
          ],
          Text(
            heading,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            body,
            style: TextStyle(
              fontSize: 13.5,
              color: secondary,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }
}
