import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:home_maintenance_app/models/asset_category.dart';
import 'package:home_maintenance_app/providers/assets_provider.dart';
import 'package:home_maintenance_app/services/storage_service.dart';
import 'package:home_maintenance_app/storage/hive_database.dart';

import 'test_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hml_add_asset_');
    await HiveDatabase.close();
    await Hive.close();
    await HiveDatabase.init(testPath: tempDir.path);
  });

  tearDown(() async {
    await HiveDatabase.close();
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('Add Asset form shows validation errors', (tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Assets').last);
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();

    // The add flow now asks first: common system or manual.
    await tester.tap(find.text('Add manually'));
    await tester.pumpAndSettle();

    expect(find.text('Add asset'), findsWidgets);

    await tester.tap(find.widgetWithText(FilledButton, 'Add asset'));
    await tester.pump();

    expect(find.text('Asset name cannot be empty'), findsOneWidget);
    expect(find.text('Category must be selected'), findsOneWidget);
  });

  test('AssetsProvider persists asset and updates list', () async {
    final storage = StorageService();
    final provider = AssetsProvider(storage);

    final asset = await provider.addAsset(
      name: 'Generator',
      category: AssetCategory.generator.value,
      brand: 'Honda',
      location: 'Garage',
    );

    expect(asset, isNotNull);
    expect(asset!.name, 'Generator');
    expect(provider.assets, hasLength(1));

    final fromDisk = await storage.getAllAssets();
    expect(fromDisk, hasLength(1));
    expect(fromDisk.first.category, AssetCategory.generator.value);
    expect(fromDisk.first.brand, 'Honda');
  });
}
