/// Urgency / completion status for dashboard maintenance cards.
enum MaintenanceStatus {
  overdue,
  dueSoon,
  completed,
}

extension MaintenanceStatusX on MaintenanceStatus {
  String get label => switch (this) {
        MaintenanceStatus.overdue => 'Overdue',
        MaintenanceStatus.dueSoon => 'Due Soon',
        MaintenanceStatus.completed => 'Completed',
      };
}
