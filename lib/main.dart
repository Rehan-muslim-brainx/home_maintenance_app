import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'core/constants/app_constants.dart';
import 'core/theme/app_theme.dart';
import 'navigation/app_tab_controller.dart';
import 'providers/assets_provider.dart';
import 'providers/dashboard_provider.dart';
import 'providers/home_tasks_provider.dart';
import 'providers/spending_provider.dart';
import 'screens/main/main_navigation_screen.dart';
import 'screens/setup/home_setup_screen.dart';
import 'services/expense_service.dart';
import 'services/home_setup_planner.dart';
import 'services/maintenance_plan_service.dart';
import 'services/notification_service.dart';
import 'services/reminder_scheduler.dart';
import 'services/storage_service.dart';
import 'storage/app_settings_service.dart';
import 'storage/hive_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await HiveDatabase.init();

  final storage = StorageService();
  final appSettings = AppSettingsService();
  final showHomeSetup = await _resolveHomeSetupGate(appSettings);
  // Runs before the resync below, so promoted plan tasks get reminders.
  await _refreshMaintenancePlan(storage, appSettings);
  final notifications = NotificationService();
  final reminderScheduler = ReminderScheduler(
    notifications: notifications,
    storage: storage,
  );

  // Best-effort init — unit/widget tests may lack native plugins.
  try {
    await notifications.init();
    await reminderScheduler.resyncAll();
  } catch (error, stackTrace) {
    debugPrint('Notification init skipped: $error\n$stackTrace');
  }

  runApp(
    HomeMaintenanceApp(
      storage: storage,
      notifications: notifications,
      reminderScheduler: reminderScheduler,
      appSettings: appSettings,
      showHomeSetup: showHomeSetup,
    ),
  );
}

/// Promotes pending plan items that entered the 90-day window.
///
/// Only when setup was completed. Bounded by a short timeout and any failure
/// is ignored, so it can never block startup.
Future<void> _refreshMaintenancePlan(
  StorageService storage,
  AppSettingsService settings,
) async {
  try {
    if (settings.setupStatus != HomeSetupStatus.completed) return;
    await MaintenancePlanService(
      storage: storage,
      settings: settings,
    ).refresh().timeout(const Duration(seconds: 3));
  } catch (error) {
    debugPrint('Plan refresh at launch skipped: $error');
  }
}

/// Decides whether the home setup flow is the first screen.
///
/// Reads one key and box lengths only, so it does not slow startup. Any
/// failure falls back to the dashboard so setup can never block the app.
Future<bool> _resolveHomeSetupGate(AppSettingsService settings) async {
  try {
    final decision = HomeSetupPlanner.gateDecision(
      storedStatus: settings.setupStatus,
      hasExistingData: settings.hasExistingUserData(),
    );
    if (decision == SetupGateDecision.markExistingUserSkipped) {
      await settings.setSetupStatus(HomeSetupStatus.skippedExistingUser);
    }
    return decision == SetupGateDecision.showSetup;
  } catch (error) {
    debugPrint('Home setup gate skipped: $error');
    return false;
  }
}

class HomeMaintenanceApp extends StatelessWidget {
  const HomeMaintenanceApp({
    super.key,
    required this.storage,
    required this.notifications,
    required this.reminderScheduler,
    this.appSettings,
    this.showHomeSetup = false,
  });

  final StorageService storage;
  final NotificationService notifications;
  final ReminderScheduler reminderScheduler;

  /// Settings store; created on demand when not supplied (e.g. in tests).
  final AppSettingsService? appSettings;

  /// True to show [HomeSetupScreen] before the dashboard (new installs).
  final bool showHomeSetup;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<StorageService>.value(value: storage),
        Provider<NotificationService>.value(value: notifications),
        Provider<ReminderScheduler>.value(value: reminderScheduler),
        Provider<AppSettingsService>(
          create: (_) => appSettings ?? AppSettingsService(),
        ),
        ChangeNotifierProvider<AppTabController>(
          create: (_) => AppTabController(),
        ),
        ChangeNotifierProvider<DashboardProvider>(
          create: (_) => DashboardProvider(storage),
        ),
        ChangeNotifierProvider<AssetsProvider>(
          create: (_) => AssetsProvider(
            storage,
            reminderScheduler: reminderScheduler,
          ),
        ),
        ChangeNotifierProvider<HomeTasksProvider>(
          create: (_) => HomeTasksProvider(
            storage,
            reminderScheduler: reminderScheduler,
          ),
        ),
        Provider<ExpenseService>(
          create: (_) => ExpenseService(storage),
        ),
        ChangeNotifierProvider<SpendingProvider>(
          create: (context) => SpendingProvider(
            expenseService: context.read<ExpenseService>(),
            storage: storage,
          ),
        ),
      ],
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        themeMode: ThemeMode.light,
        home: showHomeSetup
            ? const HomeSetupScreen(isFirstRun: true)
            : const MainNavigationScreen(),
      ),
    );
  }
}
