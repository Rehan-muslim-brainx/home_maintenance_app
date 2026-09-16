import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:home_maintenance_app/models/asset.dart';
import 'package:home_maintenance_app/models/asset_category.dart';
import 'package:home_maintenance_app/providers/asset_detail_provider.dart';
import 'package:home_maintenance_app/providers/assets_provider.dart';
import 'package:home_maintenance_app/services/storage_service.dart';
import 'package:home_maintenance_app/storage/hive_database.dart';

void main() {
  late Directory tempDir;
  late StorageService storage;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hml_detail_');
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

  test('AssetDetailProvider loads asset, warranty and history', () async {
    final asset = await storage.addAsset(
      name: 'AC',
      category: AssetCategory.hvacAc.value,
      brand: 'Samsung',
      location: 'Living Room',
      warrantyExpiryDate: DateTime.now().add(const Duration(days: 90)),
    );

    await storage.addMaintenanceRecord(
      assetId: asset.id,
      maintenanceType: 'AC Service',
      serviceDate: DateTime.now().subtract(const Duration(days: 30)),
      cost: 120,
      nextMaintenanceDate: DateTime.now().add(const Duration(days: 5)),
    );

    final detail = AssetDetailProvider(storage, asset.id);
    await detail.load();

    expect(detail.asset, isNotNull);
    expect(detail.asset!.displayTitle, 'Samsung AC');
    expect(detail.asset!.warrantyStatus, WarrantyStatus.active);
    expect(detail.history, hasLength(1));
    expect(detail.nextMaintenanceDate, isNotNull);
  });

  test('AssetsProvider deletes asset and history', () async {
    final assets = AssetsProvider(storage);
    final asset = await assets.addAsset(
      name: 'Filter',
      category: AssetCategory.waterSystem.value,
    );
    await storage.addMaintenanceRecord(
      assetId: asset!.id,
      maintenanceType: 'Replace filter',
      serviceDate: DateTime.now(),
    );

    final ok = await assets.deleteAsset(asset.id);
    expect(ok, isTrue);
    expect(await storage.getAssetById(asset.id), isNull);
    expect(await storage.getMaintenanceHistory(asset.id), isEmpty);
  });
}
