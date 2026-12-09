import '../models/asset.dart';
import '../models/home_task.dart';
import '../models/repair_record.dart';
import 'home_setup_planner.dart';

/// What a "Needs attention" row is about, and so where it opens.
enum HealthActionKind {
  /// Opens the task detail ([HealthAction.targetId] is the task id).
  overdueTask,

  /// Opens the task detail ([HealthAction.targetId] is the task id).
  taskDueSoon,

  /// Opens the asset detail ([HealthAction.targetId] is the asset id).
  warrantyExpiring,

  /// Opens the repair detail ([HealthAction.targetId] is the repair id).
  activeRepair,

  /// Opens Home setup.
  buildPlan,

  /// Opens the maintenance plan.
  viewPlan,
}

/// One "Needs attention" row: one line of text and a tap target.
class HealthAction {
  /// Creates an action.
  const HealthAction({required this.kind, required this.text, this.targetId});

  /// Row type and navigation target.
  final HealthActionKind kind;

  /// One line of plain text.
  final String text;

  /// Task, asset or repair id; null for setup and plan rows.
  final String? targetId;
}

/// Counts shared by the hero summary, the action list and the tiles.
class HomeHealthCounts {
  /// Creates counts.
  const HomeHealthCounts({
    required this.overdueTasks,
    required this.dueThisWeek,
    required this.warrantiesExpiring,
    required this.activeRepairs,
  });

  /// Active tasks whose due date is before today.
  final int overdueTasks;

  /// Active tasks due today through 7 days from today.
  final int dueThisWeek;

  /// Warranties expiring today through 60 days from today.
  final int warrantiesExpiring;

  /// Repairs not yet completed.
  final int activeRepairs;
}

/// Pure logic for the Home Health dashboard section. No Flutter or Hive.
class HomeHealthActions {
  HomeHealthActions._();

  /// Maximum rows in the "Needs attention" list.
  static const int maxRows = 5;

  /// Tasks due within this many days count as "due this week".
  static const int dueSoonDays = 7;

  /// Warranties expiring within this many days are listed.
  static const int warrantyWindowDays = 60;

  /// Counts from current data, relative to [today].
  static HomeHealthCounts counts({
    required List<HomeTask> tasks,
    required List<Asset> assets,
    required List<RepairRecord> repairs,
    required DateTime today,
  }) {
    return HomeHealthCounts(
      overdueTasks: _overdue(tasks, today).length,
      dueThisWeek: _dueSoon(tasks, today).length,
      warrantiesExpiring: _expiring(assets, today).length,
      activeRepairs: repairs.where((r) => r.isActive).length,
    );
  }

  /// "Needs attention" rows, most urgent first, at most [maxRows].
  ///
  /// Order: overdue tasks (most overdue first), tasks due within 7 days
  /// (soonest first), warranties expiring within 60 days (soonest first),
  /// active repairs (oldest first), then one setup nudge:
  /// - "Build your maintenance plan" when setup was skipped (either skip
  ///   status) and [hasPlan] is false;
  /// - "View your maintenance plan" when setup is completed but there are
  ///   no active tasks.
  static List<HealthAction> build({
    required List<HomeTask> tasks,
    required List<Asset> assets,
    required List<RepairRecord> repairs,
    required HomeSetupStatus? setupStatus,
    required bool hasPlan,
    required DateTime today,
  }) {
    final rows = <HealthAction>[];

    for (final task in _overdue(tasks, today)) {
      final days = -_daysUntil(task.nextDueDate, today);
      rows.add(
        HealthAction(
          kind: HealthActionKind.overdueTask,
          text: '${task.title} is $days ${days == 1 ? 'day' : 'days'} overdue',
          targetId: task.id,
        ),
      );
    }

    for (final task in _dueSoon(tasks, today)) {
      rows.add(
        HealthAction(
          kind: HealthActionKind.taskDueSoon,
          text:
              '${task.title} is due ${_inDays(_daysUntil(task.nextDueDate, today))}',
          targetId: task.id,
        ),
      );
    }

    for (final asset in _expiring(assets, today)) {
      rows.add(
        HealthAction(
          kind: HealthActionKind.warrantyExpiring,
          text:
              '${asset.displayTitle} warranty expires ${_inDays(_daysUntil(asset.warrantyExpiryDate!, today))}',
          targetId: asset.id,
        ),
      );
    }

    final assetNames = {for (final a in assets) a.id: a.displayTitle};
    final active = repairs.where((r) => r.isActive).toList()
      ..sort((a, b) => a.reportedDate.compareTo(b.reportedDate));
    for (final repair in active) {
      final name = assetNames[repair.assetId] ?? 'an asset';
      rows.add(
        HealthAction(
          kind: HealthActionKind.activeRepair,
          text: 'Finish the repair on $name',
          targetId: repair.id,
        ),
      );
    }

    final skipped =
        setupStatus == HomeSetupStatus.skipped ||
        setupStatus == HomeSetupStatus.skippedExistingUser;
    if (skipped && !hasPlan) {
      rows.add(
        const HealthAction(
          kind: HealthActionKind.buildPlan,
          text: 'Build your maintenance plan',
        ),
      );
    } else if (setupStatus == HomeSetupStatus.completed &&
        !tasks.any((t) => t.isActive)) {
      rows.add(
        const HealthAction(
          kind: HealthActionKind.viewPlan,
          text: 'View your maintenance plan',
        ),
      );
    }

    return rows.take(maxRows).toList(growable: false);
  }

  /// Plain label for a 0–100 score. Thresholds match the score card colors.
  static String scoreLabel(int score) {
    if (score >= 80) return 'In good shape';
    if (score >= 55) return 'Needs some attention';
    return 'Needs attention soon';
  }

  /// One-line summary from real counts.
  static String summaryLine(HomeHealthCounts counts) {
    String plural(int n, String one, String many) =>
        '$n ${n == 1 ? one : many}';
    final parts = [
      if (counts.overdueTasks > 0)
        plural(counts.overdueTasks, 'overdue task', 'overdue tasks'),
      if (counts.dueThisWeek > 0)
        '${plural(counts.dueThisWeek, 'task', 'tasks')} due this week',
      if (counts.warrantiesExpiring > 0)
        plural(
          counts.warrantiesExpiring,
          'warranty expiring',
          'warranties expiring',
        ),
      if (counts.activeRepairs > 0)
        plural(counts.activeRepairs, 'active repair', 'active repairs'),
    ];
    if (parts.isEmpty) return 'Nothing needs attention right now.';
    return '${parts.join(', ')}.';
  }

  static List<HomeTask> _overdue(List<HomeTask> tasks, DateTime today) =>
      tasks
          .where((t) => t.isActive && _daysUntil(t.nextDueDate, today) < 0)
          .toList()
        ..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));

  static List<HomeTask> _dueSoon(List<HomeTask> tasks, DateTime today) =>
      tasks.where((t) {
        if (!t.isActive) return false;
        final days = _daysUntil(t.nextDueDate, today);
        return days >= 0 && days <= dueSoonDays;
      }).toList()..sort((a, b) => a.nextDueDate.compareTo(b.nextDueDate));

  static List<Asset> _expiring(List<Asset> assets, DateTime today) =>
      assets.where((a) {
        final expiry = a.warrantyExpiryDate;
        if (expiry == null) return false;
        final days = _daysUntil(expiry, today);
        return days >= 0 && days <= warrantyWindowDays;
      }).toList()..sort(
        (a, b) => a.warrantyExpiryDate!.compareTo(b.warrantyExpiryDate!),
      );

  /// Whole calendar days from [today] to [date] (DST-safe).
  static int _daysUntil(DateTime date, DateTime today) => DateTime.utc(
    date.year,
    date.month,
    date.day,
  ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;

  static String _inDays(int days) => switch (days) {
    0 => 'today',
    1 => 'tomorrow',
    _ => 'in $days days',
  };
}
