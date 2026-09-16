import '../models/asset.dart';
import '../models/asset_category.dart';
import '../models/expense_entry.dart';
import '../models/expense_filters.dart';
import '../models/maintenance_record.dart';
import '../models/repair_record.dart';
import '../models/spending_summary.dart';
import 'storage_service.dart';

/// Builds spend totals and line items from maintenance + repair records.
///
/// No separate expense store — all amounts come from local Hive data.
class ExpenseService {
  ExpenseService(this._storage);

  final StorageService _storage;

  /// Loads every expense line that has a recorded cost (> 0).
  Future<List<ExpenseEntry>> loadEntries() async {
    final assets = await _storage.getAllAssets();
    final maintenance = await _storage.getAllMaintenanceRecords();
    final repairs = await _storage.getAllRepairRecords();
    return buildEntries(
      assets: assets,
      maintenance: maintenance,
      repairs: repairs,
    );
  }

  /// Pure mapping — used by tests without going through Hive.
  static List<ExpenseEntry> buildEntries({
    required List<Asset> assets,
    required List<MaintenanceRecord> maintenance,
    required List<RepairRecord> repairs,
  }) {
    final assetById = {for (final asset in assets) asset.id: asset};
    final entries = <ExpenseEntry>[];

    for (final record in maintenance) {
      final amount = record.cost;
      if (amount == null || amount <= 0) continue;
      final asset = assetById[record.assetId];
      entries.add(
        ExpenseEntry(
          id: record.id,
          type: ExpenseType.maintenance,
          assetId: record.assetId,
          assetName: asset?.displayTitle ?? 'Unknown asset',
          category: AssetCategory.normalize(asset?.category ?? 'Other'),
          date: record.serviceDate,
          amount: amount,
          title: record.maintenanceType,
        ),
      );
    }

    for (final record in repairs) {
      final amount = record.cost;
      if (amount == null || amount <= 0) continue;
      final asset = assetById[record.assetId];
      entries.add(
        ExpenseEntry(
          id: record.id,
          type: ExpenseType.repair,
          assetId: record.assetId,
          assetName: asset?.displayTitle ?? 'Unknown asset',
          category: AssetCategory.normalize(asset?.category ?? 'Other'),
          date: record.completedDate ?? record.reportedDate,
          amount: amount,
          title: record.issue,
        ),
      );
    }

    entries.sort((a, b) => b.date.compareTo(a.date));
    return entries;
  }

  static List<ExpenseEntry> applyFilters(
    List<ExpenseEntry> entries,
    ExpenseFilters filters,
  ) {
    return entries.where((entry) {
      if (filters.assetId != null && entry.assetId != filters.assetId) {
        return false;
      }
      if (filters.category != null &&
          entry.category != AssetCategory.normalize(filters.category!)) {
        return false;
      }
      if (filters.year != null && entry.date.year != filters.year) {
        return false;
      }
      if (filters.month != null && entry.date.month != filters.month) {
        return false;
      }
      return true;
    }).toList(growable: false);
  }

  /// Totals for [entries] relative to [now] (month / year windows).
  static SpendingSummary summarize(
    List<ExpenseEntry> entries, {
    DateTime? now,
  }) {
    final reference = now ?? DateTime.now();
    final monthStart = DateTime(reference.year, reference.month);
    final nextMonth = DateTime(reference.year, reference.month + 1);
    final yearStart = DateTime(reference.year);
    final nextYear = DateTime(reference.year + 1);

    var maintenance = 0.0;
    var repair = 0.0;
    var month = 0.0;
    var year = 0.0;

    for (final entry in entries) {
      if (entry.type == ExpenseType.maintenance) {
        maintenance += entry.amount;
      } else {
        repair += entry.amount;
      }

      final date = entry.date;
      if (!date.isBefore(monthStart) && date.isBefore(nextMonth)) {
        month += entry.amount;
      }
      if (!date.isBefore(yearStart) && date.isBefore(nextYear)) {
        year += entry.amount;
      }
    }

    return SpendingSummary(
      totalMaintenance: maintenance,
      totalRepair: repair,
      total: maintenance + repair,
      currentMonth: month,
      currentYear: year,
    );
  }

  /// Full unfiltered summary from the local database.
  Future<SpendingSummary> loadSummary({DateTime? now}) async {
    final entries = await loadEntries();
    return summarize(entries, now: now);
  }
}
