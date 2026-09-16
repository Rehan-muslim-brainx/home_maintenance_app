import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:home_maintenance_app/models/asset_category.dart';
import 'package:home_maintenance_app/models/asset_document_type.dart';
import 'package:home_maintenance_app/models/task_frequency.dart';
import 'package:home_maintenance_app/services/asset_document_file_service.dart';
import 'package:home_maintenance_app/services/storage_service.dart';
import 'package:home_maintenance_app/storage/hive_database.dart';
import 'package:home_maintenance_app/storage/storage_exception.dart';

void main() {
  late Directory tempDir;
  late StorageService storage;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hml_hive_');
    await HiveDatabase.close();
    await Hive.close();
    await HiveDatabase.init(testPath: tempDir.path);
    storage = StorageService(
      documentFiles: AssetDocumentFileService(
        documentsRoot: Directory('${tempDir.path}/app_docs')..createSync(),
      ),
    );
  });

  tearDown(() async {
    await HiveDatabase.close();
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  test('empty database returns empty lists', () async {
    expect(await storage.getAllAssets(), isEmpty);
    expect(await storage.getAllMaintenanceRecords(), isEmpty);
    expect(await storage.getAllMaintenanceSchedules(), isEmpty);
    expect(await storage.getAllHomeTasks(), isEmpty);
    expect(await storage.getMaintenanceHistory('missing'), isEmpty);
    expect(await storage.getAssetById('missing'), isNull);
  });

  test('asset CRUD works', () async {
    final created = await storage.addAsset(
      name: 'Refrigerator',
      category: AssetCategory.appliance.value,
      location: 'Kitchen',
      purchasePrice: 899.0,
      warrantyProvider: 'StoreCare',
    );

    expect(created.id, isNotEmpty);
    expect(created.purchasePrice, 899.0);
    expect(created.warrantyProvider, 'StoreCare');
    expect(await storage.getAllAssets(), hasLength(1));
    expect(await storage.getAssetById(created.id), isNotNull);

    final updated = created.copyWith(brand: 'Samsung');
    await storage.updateAsset(updated);
    expect((await storage.getAssetById(created.id))!.brand, 'Samsung');

    await storage.deleteAsset(created.id);
    expect(await storage.getAllAssets(), isEmpty);
  });

  test('maintenance history and cascade delete', () async {
    final asset = await storage.addAsset(
      name: 'AC',
      category: AssetCategory.hvacAc.value,
    );

    final record = await storage.addMaintenanceRecord(
      assetId: asset.id,
      maintenanceType: 'Filter change',
      serviceDate: DateTime(2026, 1, 15),
      cost: 40,
    );

    expect(await storage.getMaintenanceHistory(asset.id), hasLength(1));
    expect(record.repairStatus, isNull);

    await storage.deleteMaintenanceRecord(record.id);
    expect(await storage.getMaintenanceHistory(asset.id), isEmpty);

    final again = await storage.addMaintenanceRecord(
      assetId: asset.id,
      maintenanceType: 'Annual service',
      serviceDate: DateTime(2026, 3, 1),
    );
    expect(again.id, isNotEmpty);

    await storage.deleteAsset(asset.id);
    expect(await storage.getMaintenanceHistory(asset.id), isEmpty);
  });

  test('repair-type legacy label stores as Other without repairStatus', () async {
    final asset = await storage.addAsset(
      name: 'Washer',
      category: AssetCategory.appliance.value,
    );

    final repair = await storage.addMaintenanceRecord(
      assetId: asset.id,
      maintenanceType: 'Repair',
      serviceDate: DateTime(2026, 4, 1),
      cost: 120,
    );

    expect(repair.maintenanceType, 'Other');
    expect(repair.repairStatus, isNull);
  });

  test('schedules and home tasks persist separately', () async {
    final asset = await storage.addAsset(
      name: 'Furnace',
      category: AssetCategory.hvacAc.value,
    );

    final schedule = await storage.addMaintenanceSchedule(
      assetId: asset.id,
      title: 'Filter change',
      intervalDays: 90,
      nextDueDate: DateTime(2026, 6, 1),
    );
    expect(schedule.assetId, asset.id);
    expect(await storage.getSchedulesForAsset(asset.id), hasLength(1));

    final task = await storage.addHomeTask(
      title: 'Test smoke alarms',
      category: 'Safety',
      frequency: TaskFrequency.everySixMonths,
      nextDueDate: DateTime(2026, 7, 1),
      assetId: asset.id,
    );
    expect(task.isRecurring, isTrue);
    expect(await storage.getAllHomeTasks(), hasLength(1));

    await storage.deleteAsset(asset.id);
    expect(await storage.getSchedulesForAsset(asset.id), isEmpty);
    final remainingTasks = await storage.getAllHomeTasks();
    expect(remainingTasks, hasLength(1));
    expect(remainingTasks.first.assetId, isNull);
  });

  test('asset documents store local paths and cascade on delete', () async {
    final asset = await storage.addAsset(
      name: 'Dryer',
      category: AssetCategory.appliance.value,
      warrantyStartDate: DateTime(2025, 1, 1),
      warrantyExpiryDate: DateTime(2027, 1, 1),
    );

    final picksDir = await Directory('${tempDir.path}/picks').create();
    final source = File('${picksDir.path}/receipt.txt');
    await source.writeAsString('paid');

    final document = await storage.addAssetDocument(
      assetId: asset.id,
      type: AssetDocumentType.purchaseReceipt,
      sourcePath: source.path,
      fileName: 'receipt.txt',
      mimeType: 'text/plain',
    );

    expect(document.filePath, isNot(source.path));
    expect(document.filePath, contains('asset_documents'));
    expect(await File(document.filePath).exists(), isTrue);
    expect(await storage.getDocumentsForAsset(asset.id), hasLength(1));
    expect(asset.warrantyStartDate, DateTime(2025, 1, 1));

    await storage.deleteAsset(asset.id);
    expect(await storage.getDocumentsForAsset(asset.id), isEmpty);
  });

  test('update missing asset throws StorageException', () async {
    final ghost = (await storage.addAsset(
      name: 'Temp',
      category: AssetCategory.other.value,
    )).copyWith(id: 'does-not-exist');

    await storage.deleteAsset(
      (await storage.getAllAssets()).first.id,
    );

    expect(
      () => storage.updateAsset(ghost),
      throwsA(isA<StorageException>()),
    );
  });
}
