import 'package:flutter_test/flutter_test.dart';
import 'package:home_maintenance_app/models/asset.dart';
import 'package:home_maintenance_app/models/asset_category.dart';
import 'package:home_maintenance_app/services/reminder_scheduler.dart';

void main() {
  final now = DateTime(2026, 9, 14, 10, 0);

  test('maintenance and warranty notification copy', () {
    expect(
      ReminderScheduler.maintenanceDueSoonBody('Living Room AC', 7),
      'Your Living Room AC is due for maintenance in 7 days.',
    );
    expect(
      ReminderScheduler.maintenanceOverdueBody('Living Room AC'),
      'Your Living Room AC maintenance is overdue.',
    );
    expect(
      ReminderScheduler.warrantyBody('washing machine', 7),
      'Your washing machine warranty expires in 7 days.',
    );
    expect(
      ReminderScheduler.homeTaskDueSoonBody('Check smoke detectors', 1),
      '"Check smoke detectors" is due in 1 day.',
    );
    expect(
      ReminderScheduler.homeTaskOverdueBody('Clean water tank'),
      '"Clean water tank" is overdue.',
    );
  });

  test('due soon titles use maintenance type', () {
    expect(
      '${ReminderScheduler.maintenanceTypeLabel('AC Service')} Due Soon',
      'AC Service Due Soon',
    );
  });

  test('assetLabel prefers location + name', () {
    final asset = Asset(
      id: '1',
      name: 'AC',
      category: AssetCategory.hvacAc.value,
      brand: 'Samsung',
      location: 'Living Room',
      createdAt: DateTime(2026, 1, 1),
    );

    expect(ReminderScheduler.assetLabel(asset), 'Living Room AC');
  });

  test('notification ids are stable and positive', () {
    final a = ReminderScheduler.notificationId('warranty', 'abc', 7);
    final b = ReminderScheduler.notificationId('warranty', 'abc', 7);
    final c = ReminderScheduler.notificationId('warranty', 'abc', 1);
    expect(a, b);
    expect(a, isNonNegative);
    expect(a == c, isFalse);
  });

  test('fireDate skips past moments and supports overdue offset', () {
    final due = DateTime(2026, 9, 20);

    // 7 days before = Sep 13 09:00 — already past relative to now.
    expect(
      ReminderScheduler.fireDate(due, daysBefore: 7, now: now),
      isNull,
    );

    expect(
      ReminderScheduler.fireDate(due, daysBefore: 1, now: now),
      DateTime(2026, 9, 19, ReminderScheduler.reminderHour),
    );

    expect(
      ReminderScheduler.fireDate(due, daysBefore: -1, now: now),
      DateTime(2026, 9, 21, ReminderScheduler.reminderHour),
    );

    expect(
      ReminderScheduler.fireDate(DateTime(2026, 9, 10), daysBefore: 1, now: now),
      isNull,
    );
  });

  test('legacy maintenanceBody still maps due soon and overdue', () {
    expect(
      ReminderScheduler.maintenanceBody('Living Room AC', 'service', 7),
      'Your Living Room AC is due for maintenance in 7 days.',
    );
    expect(
      ReminderScheduler.maintenanceBody('Living Room AC', 'service', -1),
      'Your Living Room AC maintenance is overdue.',
    );
  });
}
