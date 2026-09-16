import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:home_maintenance_app/storage/hive_database.dart';

import 'test_app.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUpAll(() async {
    tempDir = await Directory.systemTemp.createTemp('hml_widget_');
    await HiveDatabase.init(testPath: tempDir.path);
  });

  tearDownAll(() async {
    await HiveDatabase.close();
    await Hive.close();
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  testWidgets('Home dashboard shows empty state with real storage',
      (WidgetTester tester) async {
    await tester.pumpWidget(buildTestApp());
    await tester.pumpAndSettle();

    expect(find.byType(NavigationBar), findsOneWidget);
    expect(find.text('My Home'), findsOneWidget);
    expect(find.text('What needs my attention right now?'), findsOneWidget);
    expect(find.text('Home Health'), findsOneWidget);
    expect(
      find.text('Add your first asset to start measuring home health.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Assets').last);
    await tester.pumpAndSettle();
    expect(find.text('No assets yet'), findsOneWidget);

    // Labels use onlyShowSelected — tap the maintenance icon destination.
    await tester.tap(find.byIcon(Icons.build_outlined));
    await tester.pumpAndSettle();
    expect(find.text('No maintenance yet'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pumpAndSettle();
    expect(find.text('Reminders'), findsOneWidget);
  });
}
