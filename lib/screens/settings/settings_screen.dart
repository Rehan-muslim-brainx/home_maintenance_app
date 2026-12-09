import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_constants.dart';
import '../../core/constants/ui_constants.dart';
import '../../services/notification_service.dart';
import '../../services/reminder_scheduler.dart';
import '../../widgets/common/app_card.dart';
import '../../widgets/common/app_snack_bar.dart';
import '../../widgets/common/section_header.dart';
import '../plan/maintenance_plan_screen.dart';
import '../setup/home_setup_screen.dart';
import 'about_screen.dart';
import 'privacy_screen.dart';

/// Settings tab — reminders permission + app preferences.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool? _notificationsEnabled;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshStatus());
  }

  Future<void> _refreshStatus() async {
    try {
      final enabled =
          await context.read<NotificationService>().areNotificationsEnabled();
      if (!mounted) return;
      setState(() => _notificationsEnabled = enabled);
    } catch (_) {
      if (!mounted) return;
      setState(() => _notificationsEnabled = false);
    }
  }

  Future<void> _enableReminders() async {
    setState(() => _busy = true);
    final notifications = context.read<NotificationService>();
    final scheduler = context.read<ReminderScheduler>();

    try {
      final granted = await notifications.requestPermissions();
      if (granted) {
        await scheduler.resyncAll();
      }
      if (!mounted) return;
      setState(() => _notificationsEnabled = granted);
      AppSnackBar.show(
        context,
        granted
            ? 'Reminders enabled. Maintenance, task, and warranty alerts will be scheduled.'
            : 'Notification permission was not granted.',
        isError: !granted,
      );
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.show(
        context,
        'Could not enable reminders on this device.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openPrivacyPolicy() async {
    final uri = Uri.parse(AppConstants.privacyPolicyUrl);
    try {
      final launched = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        AppSnackBar.show(
          context,
          'Could not open the Privacy Policy.',
          isError: true,
        );
      }
    } catch (_) {
      if (!mounted) return;
      AppSnackBar.show(
        context,
        'Could not open the Privacy Policy.',
        isError: true,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final statusLabel = switch (_notificationsEnabled) {
      true => 'On',
      false => 'Off',
      null => 'Checking…',
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(UiConstants.screenPadding),
        children: [
          const SectionHeader(
            title: 'Reminders',
            subtitle: 'Local alerts for maintenance, tasks, and warranties',
          ),
          const SizedBox(height: UiConstants.itemGap),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading:
                      Icon(Icons.notifications_outlined, color: colors.primary),
                  title: const Text('Notification permission'),
                  subtitle: Text('Status: $statusLabel'),
                  trailing: _busy
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : TextButton(
                          onPressed: _enableReminders,
                          child: Text(
                            _notificationsEnabled == true ? 'Resync' : 'Enable',
                          ),
                        ),
                ),
                Divider(
                  height: 1,
                  color: colors.outlineVariant.withValues(alpha: 0.5),
                ),
                ListTile(
                  leading: const Icon(Icons.build_outlined),
                  title: const Text('Maintenance alerts'),
                  subtitle: Text(
                    'Due soon: 7 days and 1 day before · Overdue: day after due',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  isThreeLine: true,
                ),
                Divider(
                  height: 1,
                  color: colors.outlineVariant.withValues(alpha: 0.5),
                ),
                ListTile(
                  leading: const Icon(Icons.checklist_outlined),
                  title: const Text('Home task alerts'),
                  subtitle: Text(
                    'Due soon: 7 days and 1 day before · Overdue: day after due',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  isThreeLine: true,
                ),
                Divider(
                  height: 1,
                  color: colors.outlineVariant.withValues(alpha: 0.5),
                ),
                ListTile(
                  leading: const Icon(Icons.verified_outlined),
                  title: const Text('Warranty alerts'),
                  subtitle: Text(
                    'Expiring soon: 7 days and 1 day before expiry',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                  isThreeLine: true,
                ),
              ],
            ),
          ),
          const SizedBox(height: UiConstants.sectionGap),
          const SectionHeader(title: 'Your home'),
          const SizedBox(height: UiConstants.itemGap),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.home_outlined, color: colors.primary),
                  title: const Text('Home setup'),
                  subtitle:
                      const Text('Your home type and the systems it has'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const HomeSetupScreen(),
                      ),
                    );
                  },
                ),
                Divider(
                  height: 1,
                  color: colors.outlineVariant.withValues(alpha: 0.5),
                ),
                ListTile(
                  leading:
                      Icon(Icons.event_note_outlined, color: colors.primary),
                  title: const Text('Maintenance plan'),
                  subtitle: const Text('What your home needs, and when'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => const MaintenancePlanScreen(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: UiConstants.sectionGap),
          const SectionHeader(title: 'Privacy'),
          const SizedBox(height: UiConstants.itemGap),
          AppCard(
            padding: EdgeInsets.zero,
            child: ListTile(
              leading: Icon(Icons.lock_outline, color: colors.primary),
              title: const Text('Privacy'),
              subtitle: const Text('Your data is stored on this device'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PrivacyScreen()),
                );
              },
            ),
          ),
          const SizedBox(height: UiConstants.sectionGap),
          const SectionHeader(title: 'About'),
          const SizedBox(height: UiConstants.itemGap),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.info_outline, color: colors.primary),
                  title: const Text(AppConstants.appName),
                  subtitle: Text('Version ${AppConstants.appVersion}'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AboutScreen()),
                    );
                  },
                ),
                Divider(
                  height: 1,
                  color: colors.outlineVariant.withValues(alpha: 0.5),
                ),
                ListTile(
                  leading:
                      Icon(Icons.privacy_tip_outlined, color: colors.primary),
                  title: const Text('Privacy Policy'),
                  subtitle: const Text('View in your browser'),
                  trailing: const Icon(Icons.open_in_new),
                  onTap: _openPrivacyPolicy,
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
