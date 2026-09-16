import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:home_maintenance_app/models/asset_category.dart';
import 'package:home_maintenance_app/models/asset_status.dart';
import 'package:home_maintenance_app/models/repair_status.dart';
import 'package:home_maintenance_app/providers/asset_detail_provider.dart';
import 'package:home_maintenance_app/services/storage_service.dart';
import 'package:home_maintenance_app/storage/hive_database.dart';

void main() {
  late Directory tempDir;
  late StorageService storage;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hml_repair_');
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

  test('active repair marks asset Needs Repair and contributes to spend',
      () async {
    final asset = await storage.addAsset(
      name: 'AC',
      category: AssetCategory.hvacAc.value,
    );

    final repair = await storage.addRepairRecord(
      assetId: asset.id,
      issue: 'Not cooling',
      reportedDate: DateTime(2026, 9, 1),
      status: RepairStatus.reported,
      cost: 150,
    );

    expect(repair.isActive, isTrue);
    expect(
      (await storage.getAssetById(asset.id))!.status,
      AssetStatus.needsRepair,
    );
    expect(await storage.getTotalSpendForAsset(asset.id), 150);
    expect(await storage.getTotalHomeSpend(), 150);

    final detail = AssetDetailProvider(storage, asset.id);
    await detail.load();
    expect(detail.hasActiveRepair, isTrue);
    expect(detail.displayStatus, AssetStatus.needsRepair);
    expect(detail.totalRepairCost, 150);

    await storage.updateRepairRecord(
      repair.copyWith(
        status: RepairStatus.completed,
        completedDate: DateTime(2026, 9, 5),
      ),
    );

    expect(
      (await storage.getAssetById(asset.id))!.status,
      AssetStatus.active,
    );
    expect((await storage.getRepairsForAsset(asset.id)).first.isCompleted, isTrue);
  });

  test('delete repair cascades with asset and clears status', () async {
    final asset = await storage.addAsset(
      name: 'Washer',
      category: AssetCategory.appliance.value,
    );
    await storage.addRepairRecord(
      assetId: asset.id,
      issue: 'Leaking',
      reportedDate: DateTime(2026, 9, 2),
      status: RepairStatus.inProgress,
    );

    await storage.deleteAsset(asset.id);
    expect(await storage.getAllRepairRecords(), isEmpty);
  });
}
