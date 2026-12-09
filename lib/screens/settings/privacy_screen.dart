import 'package:flutter/material.dart';

import '../../core/constants/ui_constants.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/section_header.dart';

/// Plain-language summary of where the app keeps data.
///
/// Every statement here was checked against the app: no account or login,
/// no analytics, crash-reporting or ads SDKs, no network calls in app code,
/// no receipt text scanning, and no export feature. Android Auto Backup is
/// not disabled and iOS backs up app documents, so device backups are
/// mentioned rather than claiming data exists only on this phone.
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  static const _statements = [
    (Icons.person_off_outlined, 'No account needed. There is no sign-in.'),
    (
      Icons.phone_android_outlined,
      'Your home, assets, receipt photos, tasks and plan are stored on this device.',
    ),
    (
      Icons.cloud_off_outlined,
      'The app has no server and does not upload your data.',
    ),
    (
      Icons.insights_outlined,
      'No analytics, ads or tracking are built into the app.',
    ),
    (
      Icons.notifications_none_outlined,
      'Reminders are scheduled on this device.',
    ),
    (
      Icons.open_in_new,
      'Data leaves the app only when you choose to, for example by opening an attached file in another app.',
    ),
    (
      Icons.backup_outlined,
      'If your phone\'s own backup (Google or iCloud) is turned on, it may include this app\'s data. That is controlled in your device settings.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Privacy')),
      body: ListView(
        padding: const EdgeInsets.all(UiConstants.screenPadding),
        children: [
          const SectionHeader(
            title: 'Your data stays with you',
            subtitle: 'How Home Maintenance Log handles your information',
          ),
          const SizedBox(height: UiConstants.itemGap),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (icon, text) in _statements)
                  ListTile(
                    leading: ExcludeSemantics(
                      child: Icon(icon, color: colors.primary),
                    ),
                    title: Text(text, style: theme.textTheme.bodyMedium),
                  ),
              ],
            ),
          ),
          const SizedBox(height: UiConstants.itemGap),
          Text(
            'Uninstalling the app or clearing its data deletes everything it '
            'stores. This version has no export, so a device backup is the '
            'only other copy.',
            style: theme.textTheme.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: UiConstants.pageBottomPadding),
        ],
      ),
    );
  }
}
