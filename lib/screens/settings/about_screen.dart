import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/ui_constants.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_snack_bar.dart';
import '../../widgets/common/section_header.dart';

/// About / legal info for the production build.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  Future<void> _copySupportEmail(BuildContext context) async {
    await Clipboard.setData(
      const ClipboardData(text: AppConstants.supportEmail),
    );
    if (!context.mounted) return;
    AppSnackBar.show(context, 'Support email copied');
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('About'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(UiConstants.screenPadding),
        children: [
          Center(
            child: Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: Image.asset(
                    'assets/branding/app_icon.png',
                    width: 88,
                    height: 88,
                    fit: BoxFit.cover,
                    errorBuilder: (context, error, stackTrace) {
                      return Container(
                        width: 88,
                        height: 88,
                        color: colors.primaryContainer,
                        child: Icon(
                          Icons.home_repair_service_rounded,
                          size: 40,
                          color: colors.onPrimaryContainer,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  AppConstants.appName,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  'Version ${AppConstants.appVersion}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  AppConstants.appTagline,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          const SizedBox(height: UiConstants.sectionGap),
          const SectionHeader(title: 'Privacy'),
          const SizedBox(height: UiConstants.itemGap),
          AppCard(
            child: Text(
              AppConstants.privacySummary,
              style: theme.textTheme.bodyMedium?.copyWith(height: 1.4),
            ),
          ),
          const SizedBox(height: UiConstants.sectionGap),
          const SectionHeader(title: 'Details'),
          const SizedBox(height: UiConstants.itemGap),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.apps_outlined, color: colors.primary),
                  title: const Text('Product'),
                  subtitle: const Text(AppConstants.appName),
                ),
                Divider(
                  height: 1,
                  color: colors.outlineVariant.withValues(alpha: 0.5),
                ),
                ListTile(
                  leading: Icon(Icons.email_outlined, color: colors.primary),
                  title: const Text('Support'),
                  subtitle: const Text(AppConstants.supportEmail),
                  trailing: const Icon(Icons.copy_outlined, size: 20),
                  onTap: () => _copySupportEmail(context),
                ),
                Divider(
                  height: 1,
                  color: colors.outlineVariant.withValues(alpha: 0.5),
                ),
                ListTile(
                  leading: Icon(Icons.storage_outlined, color: colors.primary),
                  title: const Text('Storage'),
                  subtitle: const Text('Local device only (Hive)'),
                ),
              ],
            ),
          ),
          const SizedBox(height: UiConstants.pageBottomPadding),
        ],
      ),
    );
  }
}
