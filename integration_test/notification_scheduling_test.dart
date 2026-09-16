import 'package:flutter_test/flutter_test.dart';
import 'package:home_maintenance_app/services/notification_service.dart';
import 'package:home_maintenance_app/services/reminder_scheduler.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('schedules future local notifications and skips past times',
      (tester) async {
    final notifications = NotificationService();
    await notifications.init();
    await notifications.requestPermissions();
    await notifications.cancelAll();

    final futureWhen = DateTime.now().add(const Duration(days: 2));
    final fireAt = DateTime(
      futureWhen.year,
      futureWhen.month,
      futureWhen.day,
      ReminderScheduler.reminderHour,
    );

    const id = 424242;
    await notifications.schedule(
      id: id,
      title: 'AC Service Due Soon',
      body: 'Your Living Room AC is due for maintenance in 7 days.',
      when: fireAt,
      payload: 'smoke:maint',
    );

    // Past moments must be ignored (no throw, no pending entry for this id).
    await notifications.schedule(
      id: 424243,
      title: 'Should Not Schedule',
      body: 'Past',
      when: DateTime.now().subtract(const Duration(hours: 1)),
    );

    final pending = await notifications.pendingNotificationRequests();
    final match = pending.where((p) => p.id == id).toList();
    expect(match, isNotEmpty);
    expect(match.first.title, 'AC Service Due Soon');
    expect(
      pending.any((p) => p.id == 424243),
      isFalse,
    );

    await notifications.cancelAll();
    final afterCancel = await notifications.pendingNotificationRequests();
    expect(afterCancel.where((p) => p.id == id), isEmpty);
  });
}
