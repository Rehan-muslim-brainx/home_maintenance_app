import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:home_maintenance_app/models/asset_category.dart';
import 'package:home_maintenance_app/models/expense_entry.dart';
import 'package:home_maintenance_app/models/expense_filters.dart';
import 'package:home_maintenance_app/models/repair_status.dart';
import 'package:home_maintenance_app/providers/spending_provider.dart';
import 'package:home_maintenance_app/services/expense_service.dart';
import 'package:home_maintenance_app/services/storage_service.dart';
import 'package:home_maintenance_app/storage/hive_database.dart';

void main() {
  late Directory tempDir;
  late StorageService storage;
  late ExpenseService expenses;
  late DateTime now;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hml_spend_');
    await HiveDatabase.close();
    await Hive.close();
    await HiveDatabase.init(testPath: tempDir.path);
    storage = StorageService();
    expenses = ExpenseService(storage);
    now = DateTime.now();
  });

  tearDown(() async {
    await HiveDatabase.close();
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  DateTime d(int yearOffset, int month, int day) =>
      DateTime(now.year + yearOffset, month, day);

  Future<({String acId, String washerId, String panelId})> seedRealisticHome() async {
    final ac = await storage.addAsset(
      name: 'Central AC',
      category: AssetCategory.hvacAc.value,
      brand: 'Carrier',
    );
    final washer = await storage.addAsset(
      name: 'Washer',
      category: AssetCategory.appliance.value,
      brand: 'LG',
    );
    final panel = await storage.addAsset(
      name: 'Breaker Panel',
      category: AssetCategory.electrical.value,
    );

    // This month — maintenance
    await storage.addMaintenanceRecord(
      assetId: ac.id,
      maintenanceType: 'Routine Service',
      serviceDate: DateTime(now.year, now.month, 5),
      cost: 180,
    );
    // This month — repair
    await storage.addRepairRecord(
      assetId: washer.id,
      issue: 'Drum not spinning',
      reportedDate: DateTime(now.year, now.month, 8),
      status: RepairStatus.completed,
      completedDate: DateTime(now.year, now.month, 10),
      cost: 220,
    );

    // Earlier this year (or previous month if January)
    final earlierMonth = now.month == 1 ? 1 : 3;
    final earlierDay = now.month == 1 ? 2 : 12;
    await storage.addMaintenanceRecord(
      assetId: washer.id,
      maintenanceType: 'Cleaning',
      serviceDate: DateTime(now.year, earlierMonth, earlierDay),
      cost: 65,
    );
    await storage.addRepairRecord(
      assetId: panel.id,
      issue: 'Tripping breaker',
      reportedDate: DateTime(now.year, 1, 20),
      status: RepairStatus.completed,
      completedDate: DateTime(now.year, 1, 22),
      cost: 350,
    );

    // Prior year
    await storage.addMaintenanceRecord(
      assetId: ac.id,
      maintenanceType: 'Inspection',
      serviceDate: d(-1, 11, 2),
      cost: 95,
    );

    // Null / zero cost — excluded from expense lines
    await storage.addMaintenanceRecord(
      assetId: panel.id,
      maintenanceType: 'Inspection',
      serviceDate: DateTime(now.year, now.month, 1),
    );
    await storage.addRepairRecord(
      assetId: ac.id,
      issue: 'Warranty check',
      reportedDate: DateTime(now.year, now.month, 2),
      status: RepairStatus.reported,
      cost: 0,
    );

    return (acId: ac.id, washerId: washer.id, panelId: panel.id);
  }

  test('calculates maintenance, repair, total, month, and year spend', () async {
    await seedRealisticHome();

    final summary = await expenses.loadSummary(now: now);

    expect(summary.totalMaintenance, 340);
    expect(summary.totalRepair, 570);
    expect(summary.total, 910);

    // Sep-style month window: 180 + 220. If earlierMonth coincides with
    // current month (January), cleaning ($65) is also in current month.
    final expectedMonth = now.month == 1 ? 180 + 220 + 65 + 350 : 400;
    expect(summary.currentMonth, expectedMonth);
    expect(summary.currentYear, 815);
  });

  test('filters by month, year, asset, and category', () async {
    final ids = await seedRealisticHome();
    final entries = await expenses.loadEntries();
    expect(entries, hasLength(5));

    final thisMonth = ExpenseService.applyFilters(
      entries,
      ExpenseFilters(month: now.month, year: now.year),
    );
    expect(thisMonth.isNotEmpty, isTrue);
    expect(
      thisMonth.every(
        (e) => e.date.month == now.month && e.date.year == now.year,
      ),
      isTrue,
    );

    final priorYear = ExpenseService.applyFilters(
      entries,
      ExpenseFilters(year: now.year - 1),
    );
    expect(priorYear, hasLength(1));
    expect(priorYear.first.amount, 95);

    final byAsset = ExpenseService.applyFilters(
      entries,
      ExpenseFilters(assetId: ids.washerId),
    );
    expect(byAsset, hasLength(2));
    expect(
      byAsset.fold<double>(0, (sum, e) => sum + e.amount),
      285,
    );

    final hvac = ExpenseService.applyFilters(
      entries,
      ExpenseFilters(category: AssetCategory.hvacAc.value),
    );
    expect(hvac, hasLength(2));
    expect(
      hvac.every((e) => e.category == AssetCategory.hvacAc.value),
      isTrue,
    );
  });

  test('expense types and recent order', () async {
    await seedRealisticHome();
    final entries = await expenses.loadEntries();

    for (var i = 0; i < entries.length - 1; i++) {
      expect(
        entries[i].date.isBefore(entries[i + 1].date),
        isFalse,
      );
    }
    expect(
      entries.where((e) => e.type == ExpenseType.maintenance),
      hasLength(3),
    );
    expect(
      entries.where((e) => e.type == ExpenseType.repair),
      hasLength(2),
    );
  });

  test('SpendingProvider applies filters without hardcoding totals', () async {
    await seedRealisticHome();
    final provider = SpendingProvider(
      expenseService: expenses,
      storage: storage,
    );
    await provider.load();

    expect(provider.summary.total, 910);
    expect(provider.summary.currentYear, 815);
    expect(provider.entries, hasLength(5));

    provider.setFilters(ExpenseFilters(year: now.year, month: now.month));
    expect(
      provider.entries.every(
        (e) => e.date.year == now.year && e.date.month == now.month,
      ),
      isTrue,
    );
    expect(provider.filteredSummary.total, provider.summary.currentMonth);

    provider.clearFilters();
    expect(provider.filters.isEmpty, isTrue);
    expect(provider.entries, hasLength(5));
  });

  test('matches storage home spend for positive costs', () async {
    await seedRealisticHome();
    final summary = await expenses.loadSummary(now: now);
    expect(await storage.getTotalHomeSpend(), summary.total);
    expect(await storage.getTotalMaintenanceCost(), summary.totalMaintenance);
  });
}
