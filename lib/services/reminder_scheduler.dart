import '../models/asset.dart';
import '../models/home_task.dart';
import '../models/maintenance_record.dart';
import 'notification_service.dart';
import 'storage_service.dart';

/// One notification [ReminderScheduler] may schedule. Plain data.
class ReminderCandidate {
  /// Creates a candidate with the same fields passed to
  /// [NotificationService.schedule].
  const ReminderCandidate({
    required this.id,
    required this.title,
    required this.body,
    required this.when,
    this.payload,
  });

  final int id;
  final String title;
  final String body;
  final DateTime when;
  final String? payload;
}

/// Domain scheduler for maintenance, home-task, and warranty reminders.
///
/// Always [resyncAll] after create/update/delete so pending notifications
/// match stored dates and duplicates are cleared first.
class ReminderScheduler {
  ReminderScheduler({
    required this.notifications,
    required this.storage,
  });

  final NotificationService notifications;
  final StorageService storage;

  /// Hour of day (local) when reminders fire.
  static const int reminderHour = 9;

  /// Days before due/expiry for "due soon" / "expiring soon" alerts.
  static const List<int> dueSoonLeadDays = [7, 1];

  /// Fire overdue alerts this many days after the due date.
  static const int overdueDaysAfter = 1;

  /// Most notifications kept pending at once, on every platform. iOS allows
  /// 64 pending local notifications; 60 leaves headroom.
  static const int maxPendingReminders = 60;

  /// Pure selection: drops candidates whose fire time is not after [now],
  /// sorts by fire time (then id, for a stable order) and keeps the soonest
  /// [cap]. Later ones are scheduled by a future resync as these pass.
  static List<ReminderCandidate> selectForScheduling(
    Iterable<ReminderCandidate> candidates, {
    required DateTime now,
    int cap = maxPendingReminders,
  }) {
    final future = candidates.where((c) => c.when.isAfter(now)).toList()
      ..sort((a, b) {
        final byTime = a.when.compareTo(b.when);
        return byTime != 0 ? byTime : a.id.compareTo(b.id);
      });
    return future.take(cap).toList(growable: false);
  }

  /// Cancels all pending reminders, then schedules the soonest
  /// [maxPendingReminders] from current local data.
  Future<void> resyncAll() async {
    await notifications.cancelAll();
    final candidates = <ReminderCandidate>[];

    final assets = await storage.getAllAssets();
    final records = await storage.getAllMaintenanceRecords();
    final tasks = await storage.getAllHomeTasks();
    final assetById = {for (final asset in assets) asset.id: asset};

    for (final asset in assets) {
      _scheduleWarrantyReminders(asset, candidates);
    }

    // One maintenance schedule per asset (soonest next due) avoids duplicates.
    final soonestByAsset = <String, MaintenanceRecord>{};
    for (final record in records) {
      final due = record.nextMaintenanceDate;
      if (due == null) continue;
      final existing = soonestByAsset[record.assetId];
      final existingDue = existing?.nextMaintenanceDate;
      if (existing == null ||
          existingDue == null ||
          due.isBefore(existingDue)) {
        soonestByAsset[record.assetId] = record;
      }
    }

    for (final entry in soonestByAsset.entries) {
      final asset = assetById[entry.key];
      if (asset == null) continue;
      _scheduleMaintenanceReminders(asset, entry.value, candidates);
    }

    for (final task in tasks) {
      if (!task.isActive) continue;
      _scheduleHomeTaskReminders(task, candidates);
    }

    final selected = selectForScheduling(candidates, now: DateTime.now());
    for (final reminder in selected) {
      await notifications.schedule(
        id: reminder.id,
        title: reminder.title,
        body: reminder.body,
        when: reminder.when,
        payload: reminder.payload,
      );
    }
  }

  void _scheduleWarrantyReminders(
    Asset asset,
    List<ReminderCandidate> out,
  ) {
    final expiry = asset.warrantyExpiryDate;
    if (expiry == null) return;

    final label = assetLabel(asset);

    for (final days in dueSoonLeadDays) {
      final fireAt = fireDate(expiry, daysBefore: days);
      if (fireAt == null) continue;

      out.add(ReminderCandidate(
        id: notificationId('warranty', asset.id, days),
        title: 'Warranty Expiring Soon',
        body: warrantyBody(label, days),
        when: fireAt,
        payload: 'warranty:${asset.id}:$days',
      ));
    }
  }

  void _scheduleMaintenanceReminders(
    Asset asset,
    MaintenanceRecord record,
    List<ReminderCandidate> out,
  ) {
    final due = record.nextMaintenanceDate;
    if (due == null) return;

    final label = assetLabel(asset);
    final type = maintenanceTypeLabel(record.maintenanceType);

    for (final days in dueSoonLeadDays) {
      final fireAt = fireDate(due, daysBefore: days);
      if (fireAt == null) continue;

      out.add(ReminderCandidate(
        id: notificationId('maint_soon', record.id, days),
        title: '$type Due Soon',
        body: maintenanceDueSoonBody(label, days),
        when: fireAt,
        payload: 'maintenance:${record.id}:soon:$days',
      ));
    }

    final overdueAt = fireDate(due, daysBefore: -overdueDaysAfter);
    if (overdueAt != null) {
      out.add(ReminderCandidate(
        id: notificationId('maint_overdue', record.id, overdueDaysAfter),
        title: '$type Overdue',
        body: maintenanceOverdueBody(label),
        when: overdueAt,
        payload: 'maintenance:${record.id}:overdue',
      ));
    }
  }

  void _scheduleHomeTaskReminders(
    HomeTask task,
    List<ReminderCandidate> out,
  ) {
    final due = task.nextDueDate;
    final title = task.title.trim().isEmpty ? 'Home Task' : task.title.trim();

    for (final days in dueSoonLeadDays) {
      final fireAt = fireDate(due, daysBefore: days);
      if (fireAt == null) continue;

      out.add(ReminderCandidate(
        id: notificationId('task_soon', task.id, days),
        title: 'Home Task Due Soon',
        body: homeTaskDueSoonBody(title, days),
        when: fireAt,
        payload: 'task:${task.id}:soon:$days',
      ));
    }

    final overdueAt = fireDate(due, daysBefore: -overdueDaysAfter);
    if (overdueAt != null) {
      out.add(ReminderCandidate(
        id: notificationId('task_overdue', task.id, overdueDaysAfter),
        title: 'Home Task Overdue',
        body: homeTaskOverdueBody(title),
        when: overdueAt,
        payload: 'task:${task.id}:overdue',
      ));
    }
  }

  /// Human label used in notification copy.
  static String assetLabel(Asset asset) {
    final location = asset.location?.trim();
    if (location != null && location.isNotEmpty) {
      return '$location ${asset.name}'.trim();
    }
    return asset.displayTitle;
  }

  static String maintenanceTypeLabel(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Maintenance';
    return trimmed;
  }

  static String maintenanceDueSoonBody(String assetLabel, int days) {
    if (days <= 0) {
      return 'Your $assetLabel is due for maintenance today.';
    }
    if (days == 1) {
      return 'Your $assetLabel is due for maintenance in 1 day.';
    }
    return 'Your $assetLabel is due for maintenance in $days days.';
  }

  static String maintenanceOverdueBody(String assetLabel) {
    return 'Your $assetLabel maintenance is overdue.';
  }

  /// Legacy helper kept for older tests / call sites.
  static String maintenanceBody(String assetLabel, String type, int days) {
    if (days < 0) return maintenanceOverdueBody(assetLabel);
    return maintenanceDueSoonBody(assetLabel, days);
  }

  static String homeTaskDueSoonBody(String taskTitle, int days) {
    if (days <= 0) {
      return '"$taskTitle" is due today.';
    }
    if (days == 1) {
      return '"$taskTitle" is due in 1 day.';
    }
    return '"$taskTitle" is due in $days days.';
  }

  static String homeTaskOverdueBody(String taskTitle) {
    return '"$taskTitle" is overdue.';
  }

  static String warrantyBody(String assetLabel, int days) {
    if (days <= 0) {
      return 'Your $assetLabel warranty expires today.';
    }
    if (days == 1) {
      return 'Your $assetLabel warranty expires in 1 day.';
    }
    return 'Your $assetLabel warranty expires in $days days.';
  }

  /// Stable positive notification id derived from a reminder key.
  static int notificationId(String kind, String entityId, int days) {
    return '$kind|$entityId|$days'.hashCode & 0x7fffffff;
  }

  /// Local 9:00 AM relative to [dueDate].
  ///
  /// [daysBefore] > 0 → before due, 0 → on due day, negative → after due
  /// (used for overdue). Returns null when that moment is already past.
  static DateTime? fireDate(
    DateTime dueDate, {
    required int daysBefore,
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    final dueDay = DateTime(dueDate.year, dueDate.month, dueDate.day);
    final fireDay = dueDay.subtract(Duration(days: daysBefore));
    final when = DateTime(
      fireDay.year,
      fireDay.month,
      fireDay.day,
      reminderHour,
    );
    if (!when.isAfter(clock)) return null;
    return when;
  }

  /// Backward-compatible name used by older tests.
  static DateTime? fireDateForTest(
    DateTime dueDate, {
    required int daysBefore,
    DateTime? now,
  }) =>
      fireDate(dueDate, daysBefore: daysBefore, now: now);
}
