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
import 'services/expense_service.dart';
import 'services/notification_service.dart';
import 'services/reminder_scheduler.dart';
import 'services/storage_service.dart';
import 'storage/hive_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await HiveDatabase.init();

  final storage = StorageService();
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
    ),
  );
}

class HomeMaintenanceApp extends StatelessWidget {
  const HomeMaintenanceApp({
    super.key,
    required this.storage,
    required this.notifications,
    required this.reminderScheduler,
  });

  final StorageService storage;
  final NotificationService notifications;
  final ReminderScheduler reminderScheduler;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<StorageService>.value(value: storage),
        Provider<NotificationService>.value(value: notifications),
        Provider<ReminderScheduler>.value(value: reminderScheduler),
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
        home: const MainNavigationScreen(),
      ),
    );
  }
}
