/// Derived maintenance urgency for an asset (list / detail summaries).
enum AssetMaintenanceStatus {
  overdue,
  dueToday,
  dueSoon,
  upToDate,
  none,
}

extension AssetMaintenanceStatusX on AssetMaintenanceStatus {
  String get label => switch (this) {
        AssetMaintenanceStatus.overdue => 'Overdue',
        AssetMaintenanceStatus.dueToday => 'Due Today',
        AssetMaintenanceStatus.dueSoon => 'Due Soon',
        AssetMaintenanceStatus.upToDate => 'Up to Date',
        AssetMaintenanceStatus.none => 'No Schedule',
      };
}
