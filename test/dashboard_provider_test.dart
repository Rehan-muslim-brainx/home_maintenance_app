import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:home_maintenance_app/models/asset_category.dart';
import 'package:home_maintenance_app/models/dashboard_item.dart';
import 'package:home_maintenance_app/models/home_task_category.dart';
import 'package:home_maintenance_app/models/repair_status.dart';
import 'package:home_maintenance_app/models/task_frequency.dart';
import 'package:home_maintenance_app/providers/dashboard_provider.dart';
import 'package:home_maintenance_app/services/storage_service.dart';
import 'package:home_maintenance_app/storage/hive_database.dart';

void main() {
  late Directory tempDir;
  late StorageService storage;
  late DashboardProvider dashboard;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hml_dash_');
    await HiveDatabase.close();
    await Hive.close();
    await HiveDatabase.init(testPath: tempDir.path);
    storage = StorageService();
    dashboard = DashboardProvider(storage);
  });

  tearDown(() async {
    dashboard.dispose();
    await HiveDatabase.close();
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('empty storage shows empty dashboard', () async {
    await dashboard.load();

    expect(dashboard.isEmpty, isTrue);
    expect(dashboard.totalAssets, 0);
    expect(dashboard.maintenanceDueCount, 0);
    expect(dashboard.overdueItemsCount, 0);
    expect(dashboard.warrantyExpiringCount, 0);
    expect(dashboard.activeRepairsCount, 0);
    expect(dashboard.attentionItems, isEmpty);
    expect(dashboard.upcomingItems, isEmpty);
    expect(dashboard.spendingSummary.hasAnySpend, isFalse);
  });

  test('aggregates overview, attention, upcoming, and spending', () async {
    final ac = await storage.addAsset(
      name: 'AC',
      category: AssetCategory.hvacAc.value,
      location: 'Living Room',
      warrantyExpiryDate: DateTime.now().add(const Duration(days: 10)),
    );
    final washer = await storage.addAsset(
      name: 'Washer',
      category: AssetCategory.appliance.value,
      warrantyExpiryDate: DateTime.now().add(const Duration(days: 3)),
    );

    await storage.addMaintenanceRecord(
      assetId: ac.id,
      maintenanceType: 'Routine Service',
      serviceDate: DateTime.now().subtract(const Duration(days: 90)),
      nextMaintenanceDate: DateTime.now().subtract(const Duration(days: 2)),
      cost: 120,
    );
    await storage.addMaintenanceRecord(
      assetId: washer.id,
      maintenanceType: 'Cleaning',
      serviceDate: DateTime.now().subtract(const Duration(days: 20)),
      nextMaintenanceDate: DateTime.now().add(const Duration(days: 5)),
      cost: 40,
    );

    await storage.addRepairRecord(
      assetId: washer.id,
      issue: 'Leaking hose',
      reportedDate: DateTime.now().subtract(const Duration(days: 1)),
      status: RepairStatus.inProgress,
      cost: 85,
    );

    await storage.addHomeTask(
      title: 'Check smoke detectors',
      category: HomeTaskCategory.safety.value,
      frequency: TaskFrequency.monthly,
      nextDueDate: DateTime.now().subtract(const Duration(days: 1)),
    );
    await storage.addHomeTask(
      title: 'Replace water filter',
      category: HomeTaskCategory.water.value,
      frequency: TaskFrequency.everySixMonths,
      nextDueDate: DateTime.now().add(const Duration(days: 4)),
    );

    await dashboard.load();

    expect(dashboard.isEmpty, isFalse);
    expect(dashboard.totalAssets, 2);
    expect(dashboard.maintenanceDueCount, 2); // overdue + due soon
    expect(dashboard.overdueItemsCount, 2); // overdue maint + overdue task
    expect(dashboard.warrantyExpiringCount, 2);
    expect(dashboard.activeRepairsCount, 1);

    expect(
      dashboard.attentionItems.any(
        (i) => i.kind == DashboardItemKind.overdueMaintenance,
      ),
      isTrue,
    );
    expect(
      dashboard.attentionItems.any(
        (i) => i.kind == DashboardItemKind.overdueTask,
      ),
      isTrue,
    );
    expect(
      dashboard.attentionItems.any(
        (i) => i.kind == DashboardItemKind.activeRepair,
      ),
      isTrue,
    );
    expect(
      dashboard.attentionItems.any(
        (i) => i.kind == DashboardItemKind.warrantyExpiring,
      ),
      isTrue,
    );

    // Overdue maintenance should rank ahead of softer items.
    expect(
      dashboard.attentionItems.first.kind,
      DashboardItemKind.overdueMaintenance,
    );

    expect(
      dashboard.upcomingItems.any(
        (i) => i.kind == DashboardItemKind.upcomingMaintenance,
      ),
      isTrue,
    );
    expect(
      dashboard.upcomingItems.any(
        (i) => i.kind == DashboardItemKind.upcomingTask,
      ),
      isTrue,
    );

    expect(dashboard.spendingSummary.totalMaintenance, 160);
    expect(dashboard.spendingSummary.totalRepair, 85);
    expect(dashboard.spendingSummary.total, 245);
    expect(dashboard.spendingSummary.currentMonth, greaterThan(0));

    expect(dashboard.healthScore.overall, inInclusiveRange(0, 100));
    expect(dashboard.healthScore.maintenancePercent, lessThan(100));
    expect(dashboard.healthScore.recommendations, isNotEmpty);
  });

  test('does not hardcode counts — reflects storage', () async {
    await dashboard.load();
    expect(dashboard.totalAssets, 0);

    await storage.addAsset(
      name: 'Generator',
      category: AssetCategory.generator.value,
    );
    await dashboard.load(showLoading: false);
    expect(dashboard.totalAssets, 1);
    expect(dashboard.activeRepairsCount, 0);
  });
}
