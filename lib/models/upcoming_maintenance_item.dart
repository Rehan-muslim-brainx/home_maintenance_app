import 'maintenance_status.dart';

/// A dashboard row combining an asset with a related maintenance record.
class UpcomingMaintenanceItem {
  const UpcomingMaintenanceItem({
    required this.assetId,
    required this.assetName,
    required this.assetLocation,
    required this.maintenanceType,
    required this.dueDate,
    required this.status,
    required this.recordId,
  });

  final String assetId;
  final String assetName;
  final String? assetLocation;
  final String maintenanceType;
  final DateTime dueDate;
  final MaintenanceStatus status;
  final String recordId;

  /// Display title, e.g. "Living Room AC".
  String get displayTitle {
    final location = assetLocation?.trim();
    if (location == null || location.isEmpty) return assetName;
    return '$location $assetName';
  }
}
