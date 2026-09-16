import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:home_maintenance_app/core/utils/maintenance_status_utils.dart';
import 'package:home_maintenance_app/models/asset_category.dart';
import 'package:home_maintenance_app/models/asset_maintenance_status.dart';
import 'package:home_maintenance_app/models/maintenance_type.dart';
import 'package:home_maintenance_app/providers/asset_detail_provider.dart';
import 'package:home_maintenance_app/services/storage_service.dart';
import 'package:home_maintenance_app/storage/hive_database.dart';

void main() {
  late Directory tempDir;
  late StorageService storage;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hml_maint_');
    await HiveDatabase.close();
    await Hive.close();
    await HiveDatabase.init(testPath: tempDir.path);
    storage = StorageService();
  });

  tearDown(() async {
    await HiveDatabase.close();
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('MaintenanceType calculates next reminder', () {
    final serviceDate = DateTime(2026, 1, 1);
    expect(
      MaintenanceType.routineService.nextReminderFrom(serviceDate),
      DateTime(2026, 6, 30),
    );
    expect(
      MaintenanceType.cleaning.nextReminderFrom(serviceDate),
      DateTime(2026, 4, 1),
    );
  });

  test('legacy maintenance types normalize', () {
    expect(MaintenanceType.normalize('Service'), 'Routine Service');
    expect(MaintenanceType.normalize('Repair'), 'Other');
    expect(MaintenanceType.fromLabel('Service')?.value, 'Routine Service');
  });

  test('maintenance status includes due today', () {
    final today = DateTime.now();
    final dueToday = DateTime(today.year, today.month, today.day);
    expect(
      MaintenanceStatusUtils.fromDueDate(dueToday),
      AssetMaintenanceStatus.dueToday,
    );
    expect(
      MaintenanceStatusUtils.fromDueDate(null),
      AssetMaintenanceStatus.none,
    );
  });

  test('history sort latest and highest cost with cost totals', () async {
    final asset = await storage.addAsset(
      name: 'AC',
      category: AssetCategory.hvacAc.value,
    );

    await storage.addMaintenanceRecord(
      assetId: asset.id,
      maintenanceType: MaintenanceType.routineService.value,
      serviceDate: DateTime(2026, 1, 10),
      cost: 50,
      nextMaintenanceDate: DateTime(2026, 7, 10),
    );
    await storage.addMaintenanceRecord(
      assetId: asset.id,
      maintenanceType: MaintenanceType.cleaning.value,
      serviceDate: DateTime(2026, 2, 1),
      cost: 200,
      nextMaintenanceDate: DateTime(2026, 5, 1),
    );

    final detail = AssetDetailProvider(storage, asset.id);
    await detail.load();

    detail.setHistorySort(MaintenanceHistorySort.latest);
    expect(
      detail.history.first.maintenanceType,
      MaintenanceType.cleaning.value,
    );

    detail.setHistorySort(MaintenanceHistorySort.highestCost);
    expect(detail.history.first.cost, 200);
    expect(detail.nextMaintenanceDate, DateTime(2026, 5, 1));
    expect(detail.totalMaintenanceCost, 250);
    expect(await storage.getMaintenanceCostForAsset(asset.id), 250);
  });

  test('update and delete maintenance record', () async {
    final asset = await storage.addAsset(
      name: 'Washer',
      category: AssetCategory.appliance.value,
    );
    final created = await storage.addMaintenanceRecord(
      assetId: asset.id,
      maintenanceType: MaintenanceType.inspection.value,
      serviceDate: DateTime(2026, 3, 1),
      cost: 40,
      notes: 'Filter check',
    );

    final updated = await storage.updateMaintenanceRecord(
      created.copyWith(cost: 55, notes: 'Filter replaced'),
    );
    expect(updated.cost, 55);
    expect(
      (await storage.getMaintenanceRecordById(created.id))!.notes,
      'Filter replaced',
    );

    await storage.deleteMaintenanceRecord(created.id);
    expect(await storage.getMaintenanceRecordById(created.id), isNull);
    expect(await storage.getMaintenanceCostForAsset(asset.id), 0);
  });
}
