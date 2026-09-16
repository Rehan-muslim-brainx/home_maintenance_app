import '../core/utils/date_utils.dart';

/// Kind of row on the home dashboard attention / upcoming lists.
enum DashboardItemKind {
  overdueMaintenance,
  overdueTask,
  activeRepair,
  warrantyExpiring,
  upcomingMaintenance,
  upcomingTask,
  upcomingWarranty,
}

extension DashboardItemKindX on DashboardItemKind {
  String get typeLabel => switch (this) {
        DashboardItemKind.overdueMaintenance ||
        DashboardItemKind.upcomingMaintenance =>
          'Maintenance',
        DashboardItemKind.overdueTask || DashboardItemKind.upcomingTask =>
          'Home Task',
        DashboardItemKind.activeRepair => 'Repair',
        DashboardItemKind.warrantyExpiring ||
        DashboardItemKind.upcomingWarranty =>
          'Warranty',
      };

  bool get isUrgent => switch (this) {
        DashboardItemKind.overdueMaintenance ||
        DashboardItemKind.overdueTask ||
        DashboardItemKind.activeRepair ||
        DashboardItemKind.warrantyExpiring =>
          true,
        _ => false,
      };
}

/// A single tappable attention or upcoming row derived from local data.
class DashboardItem {
  const DashboardItem({
    required this.kind,
    required this.title,
    required this.subtitle,
    required this.date,
    this.assetId,
    this.detailId,
    this.urgencyRank = 50,
  });

  final DashboardItemKind kind;
  final String title;
  final String subtitle;
  final DateTime date;

  /// Asset to open when relevant.
  final String? assetId;

  /// Maintenance / repair / task id for detail navigation.
  final String? detailId;

  /// Lower = higher priority in Attention Required.
  final int urgencyRank;

  String get relativeDateLabel => AppDateUtils.relativeLabel(date);

  String get dateLabel => AppDateUtils.formatDate(date);
}
