import 'package:home_maintenance_app/main.dart';
import 'package:home_maintenance_app/services/notification_service.dart';
import 'package:home_maintenance_app/services/reminder_scheduler.dart';
import 'package:home_maintenance_app/services/storage_service.dart';

/// Builds [HomeMaintenanceApp] with in-memory Hive already initialized.
HomeMaintenanceApp buildTestApp({StorageService? storage}) {
  final storageService = storage ?? StorageService();
  final notifications = NotificationService();
  final scheduler = ReminderScheduler(
    notifications: notifications,
    storage: storageService,
  );
  return HomeMaintenanceApp(
    storage: storageService,
    notifications: notifications,
    reminderScheduler: scheduler,
  );
}
