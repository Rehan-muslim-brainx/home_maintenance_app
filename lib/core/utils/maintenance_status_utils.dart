import '../../models/asset_maintenance_status.dart';
import 'date_utils.dart';

/// Shared helpers for deriving maintenance urgency from a due date.
class MaintenanceStatusUtils {
  MaintenanceStatusUtils._();

  /// Default window (days) treated as "due soon".
  static const int dueSoonDays = 30;

  /// Computes status from [nextDue]. Missing date → [AssetMaintenanceStatus.none].
  static AssetMaintenanceStatus fromDueDate(
    DateTime? nextDue, {
    int dueSoonDays = dueSoonDays,
  }) {
    if (nextDue == null) return AssetMaintenanceStatus.none;
    final days = AppDateUtils.daysUntil(nextDue);
    if (days < 0) return AssetMaintenanceStatus.overdue;
    if (days == 0) return AssetMaintenanceStatus.dueToday;
    if (days <= dueSoonDays) return AssetMaintenanceStatus.dueSoon;
    return AssetMaintenanceStatus.upToDate;
  }

  /// Soonest non-null next-maintenance date from a list of optional dates.
  static DateTime? soonestDue(Iterable<DateTime?> dates) {
    final valid = dates.whereType<DateTime>().toList();
    if (valid.isEmpty) return null;
    valid.sort();
    return valid.first;
  }
}
