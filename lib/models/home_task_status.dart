import '../core/utils/date_utils.dart';

/// Due-status for an active home task.
enum HomeTaskStatus {
  overdue,
  dueToday,
  dueSoon,
  upToDate,
  inactive,
}

extension HomeTaskStatusX on HomeTaskStatus {
  String get label => switch (this) {
        HomeTaskStatus.overdue => 'Overdue',
        HomeTaskStatus.dueToday => 'Due Today',
        HomeTaskStatus.dueSoon => 'Due Soon',
        HomeTaskStatus.upToDate => 'Up to Date',
        HomeTaskStatus.inactive => 'Inactive',
      };
}

/// Shared due-window helpers for home tasks.
class HomeTaskStatusUtils {
  HomeTaskStatusUtils._();

  /// Days treated as "due soon" for household chores.
  static const int dueSoonDays = 7;

  static HomeTaskStatus fromTask({
    required bool isActive,
    required DateTime nextDueDate,
    int dueSoonDays = dueSoonDays,
  }) {
    if (!isActive) return HomeTaskStatus.inactive;
    final days = AppDateUtils.daysUntil(nextDueDate);
    if (days < 0) return HomeTaskStatus.overdue;
    if (days == 0) return HomeTaskStatus.dueToday;
    if (days <= dueSoonDays) return HomeTaskStatus.dueSoon;
    return HomeTaskStatus.upToDate;
  }
}
