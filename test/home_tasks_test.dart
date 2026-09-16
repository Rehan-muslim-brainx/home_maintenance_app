import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive/hive.dart';
import 'package:home_maintenance_app/models/home_task_category.dart';
import 'package:home_maintenance_app/models/home_task_status.dart';
import 'package:home_maintenance_app/models/task_frequency.dart';
import 'package:home_maintenance_app/providers/home_tasks_provider.dart';
import 'package:home_maintenance_app/services/storage_service.dart';
import 'package:home_maintenance_app/storage/hive_database.dart';

void main() {
  late Directory tempDir;
  late StorageService storage;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('hml_tasks_');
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

  test('add, edit, complete rolls next due and history', () async {
    final created = await storage.addHomeTask(
      title: 'Clean AC filters',
      category: HomeTaskCategory.cleaning.value,
      description: 'All indoor units',
      frequency: TaskFrequency.monthly,
      nextDueDate: DateTime(2026, 9, 1),
      notes: 'Use soft brush',
    );

    expect(created.category, 'Cleaning');
    expect(created.frequency, TaskFrequency.monthly);
    expect(created.isActive, isTrue);

    final edited = await storage.updateHomeTask(
      created.copyWith(
        title: 'Clean AC filters (all)',
        frequency: TaskFrequency.quarterly,
        intervalDays: TaskFrequency.quarterly.presetIntervalDays,
      ),
    );
    expect(edited.title, 'Clean AC filters (all)');
    expect(edited.frequency, TaskFrequency.quarterly);

    final completedOn = DateTime(2026, 9, 14);
    final completed = await storage.completeHomeTask(
      edited.id,
      completedOn: completedOn,
    );

    expect(completed.lastCompletedDate, DateTime(2026, 9, 14));
    expect(completed.nextDueDate, DateTime(2026, 12, 14));
    expect(completed.completionHistory, hasLength(1));
    expect(completed.completionHistory.first, DateTime(2026, 9, 14));
  });

  test('custom frequency and yearly calendar math', () async {
    final custom = await storage.addHomeTask(
      title: 'Pest control',
      category: HomeTaskCategory.pestControl.value,
      frequency: TaskFrequency.custom,
      customIntervalDays: 45,
      nextDueDate: DateTime(2026, 1, 1),
    );
    final afterCustom = custom.completed(completedOn: DateTime(2026, 1, 1));
    expect(afterCustom.nextDueDate, DateTime(2026, 2, 15));

    final yearly = await storage.addHomeTask(
      title: 'Renew home insurance',
      category: HomeTaskCategory.insurance.value,
      frequency: TaskFrequency.yearly,
      nextDueDate: DateTime(2026, 3, 31),
    );
    final afterYear = yearly.completed(completedOn: DateTime(2026, 3, 31));
    expect(afterYear.nextDueDate, DateTime(2027, 3, 31));
  });

  test('deactivate and delete', () async {
    final task = await storage.addHomeTask(
      title: 'Check plumbing',
      category: HomeTaskCategory.plumbing.value,
      frequency: TaskFrequency.everySixMonths,
      nextDueDate: DateTime(2026, 10, 1),
    );

    final inactive = await storage.setHomeTaskActive(task.id, false);
    expect(inactive.isActive, isFalse);
    expect(inactive.status, HomeTaskStatus.inactive);

    final activeOnly = await storage.getAllHomeTasks(activeOnly: true);
    expect(activeOnly, isEmpty);

    await storage.deleteHomeTask(task.id);
    expect(await storage.getHomeTaskById(task.id), isNull);
  });

  test('overdue and due-soon status', () async {
    final overdue = await storage.addHomeTask(
      title: 'Generator inspection',
      category: HomeTaskCategory.generator.value,
      frequency: TaskFrequency.yearly,
      nextDueDate: DateTime.now().subtract(const Duration(days: 3)),
    );
    expect(overdue.status, HomeTaskStatus.overdue);

    final soon = await storage.addHomeTask(
      title: 'Clean water tank',
      category: HomeTaskCategory.water.value,
      frequency: TaskFrequency.yearly,
      nextDueDate: DateTime.now().add(const Duration(days: 3)),
    );
    expect(soon.status, HomeTaskStatus.dueSoon);
  });

  test('HomeTasksProvider complete flow', () async {
    final provider = HomeTasksProvider(storage);
    final task = await provider.addTask(
      title: 'Check smoke detectors',
      category: HomeTaskCategory.safety.value,
      frequency: TaskFrequency.monthly,
      nextDueDate: DateTime.now().subtract(const Duration(days: 1)),
    );
    expect(task, isNotNull);
    await provider.load();
    expect(provider.overdueCount, 1);

    final done = await provider.completeTask(task!.id);
    expect(done, isNotNull);
    expect(done!.completionHistory, isNotEmpty);
    expect(done.nextDueDate.isAfter(DateTime.now()), isTrue);
  });

  test('legacy intervalDays maps to frequency', () async {
    final task = await storage.addHomeTask(
      title: 'Legacy style',
      frequency: TaskFrequencyX.fromIntervalDays(7),
      intervalDays: 7,
      nextDueDate: DateTime(2026, 5, 1),
    );
    expect(task.frequency, TaskFrequency.weekly);
    expect(task.frequencyLabel, 'Weekly');
  });
}
