import 'package:flutter_test/flutter_test.dart';
import 'package:home_maintenance_app/models/asset.dart';
import 'package:home_maintenance_app/models/asset_category.dart';
import 'package:home_maintenance_app/models/asset_status.dart';
import 'package:home_maintenance_app/models/home_task.dart';
import 'package:home_maintenance_app/models/home_task_category.dart';
import 'package:home_maintenance_app/models/maintenance_record.dart';
import 'package:home_maintenance_app/models/repair_record.dart';
import 'package:home_maintenance_app/models/repair_status.dart';
import 'package:home_maintenance_app/models/task_frequency.dart';
import 'package:home_maintenance_app/services/home_health_score_service.dart';

void main() {
  final service = HomeHealthScoreService();
  // The service measures due dates against the real clock, so fixtures must
  // be relative to today. A fixed date made "healthy" data go overdue.
  final clock = DateTime.now();
  final now = DateTime(clock.year, clock.month, clock.day);

  Asset asset({
    required String id,
    required String name,
    String? brand,
    String? model,
    String? serial,
    String? location,
    DateTime? purchaseDate,
    String? imagePath,
    DateTime? warrantyExpiry,
  }) {
    return Asset(
      id: id,
      name: name,
      category: AssetCategory.appliance.value,
      brand: brand,
      model: model,
      serialNumber: serial,
      location: location,
      purchaseDate: purchaseDate,
      imagePath: imagePath,
      warrantyExpiryDate: warrantyExpiry,
      status: AssetStatus.active,
      createdAt: now,
    );
  }

  test('healthy home scores near 100', () {
    final fridge = asset(
      id: '1',
      name: 'Refrigerator',
      brand: 'Samsung',
      model: 'RF28',
      serial: 'SN-1',
      location: 'Kitchen',
      purchaseDate: DateTime(2024, 1, 1),
      imagePath: '/tmp/fridge.jpg',
      warrantyExpiry: now.add(const Duration(days: 400)),
    );

    final score = service.calculate(
      assets: [fridge],
      maintenance: [
        MaintenanceRecord(
          id: 'm1',
          assetId: '1',
          maintenanceType: 'Cleaning',
          serviceDate: now.subtract(const Duration(days: 30)),
          nextMaintenanceDate: now.add(const Duration(days: 60)),
        ),
      ],
      repairs: const [],
      tasks: [
        HomeTask(
          id: 't1',
          title: 'Check smoke detectors',
          category: HomeTaskCategory.safety.value,
          frequency: TaskFrequency.monthly,
          nextDueDate: now.add(const Duration(days: 20)),
          createdAt: now,
        ),
      ],
    );

    expect(score.overall, greaterThanOrEqualTo(85));
    expect(score.maintenancePercent, greaterThanOrEqualTo(80));
    expect(score.tasksPercent, 100);
    expect(score.repairsPercent, 100);
    expect(score.warrantyPercent, 100);
    expect(score.informationPercent, 100);
  });

  test('overdue maintenance and tasks lower score with recommendations', () {
    final ac = asset(id: 'ac', name: 'AC', location: 'Living Room');

    final score = service.calculate(
      assets: [ac],
      maintenance: [
        MaintenanceRecord(
          id: 'm1',
          assetId: 'ac',
          maintenanceType: 'Routine Service',
          serviceDate: now.subtract(const Duration(days: 120)),
          nextMaintenanceDate: now.subtract(const Duration(days: 5)),
        ),
      ],
      repairs: const [],
      tasks: [
        HomeTask(
          id: 't1',
          title: 'Clean AC filters',
          category: HomeTaskCategory.cleaning.value,
          frequency: TaskFrequency.monthly,
          nextDueDate: now.subtract(const Duration(days: 2)),
          createdAt: now,
        ),
      ],
    );

    expect(score.overall, lessThan(70));
    expect(score.maintenancePercent, lessThan(85));
    expect(score.tasksPercent, lessThan(100));
    expect(
      score.recommendations.any((r) => r.message.contains('overdue')),
      isTrue,
    );
  });

  test('active repairs and missing warranty produce actionable tips', () {
    final fridge = asset(id: 'f1', name: 'Refrigerator');
    final ac = asset(
      id: 'a1',
      name: 'AC',
      warrantyExpiry: now.add(const Duration(days: 200)),
    );

    final score = service.calculate(
      assets: [fridge, ac],
      maintenance: const [],
      repairs: [
        RepairRecord(
          id: 'r1',
          assetId: 'a1',
          issue: 'Not cooling',
          reportedDate: now,
          status: RepairStatus.inProgress,
          createdAt: now,
        ),
      ],
      tasks: const [],
    );

    expect(score.repairsPercent, lessThan(100));
    expect(
      score.recommendations.any(
        (r) => r.message.contains('Complete the active repair'),
      ),
      isTrue,
    );
    expect(
      score.recommendations.any(
        (r) => r.message.contains('warranty information for your Refrigerator'),
      ),
      isTrue,
    );
  });

  test('score change explanation compares to previous overall', () {
    final assets = [asset(id: '1', name: 'Washer')];
    final first = service.calculate(
      assets: assets,
      maintenance: const [],
      repairs: const [],
      tasks: const [],
    );

    final worse = service.calculate(
      assets: assets,
      maintenance: [
        MaintenanceRecord(
          id: 'm1',
          assetId: '1',
          maintenanceType: 'Inspection',
          serviceDate: now,
          nextMaintenanceDate: now.subtract(const Duration(days: 10)),
        ),
      ],
      repairs: [
        RepairRecord(
          id: 'r1',
          assetId: '1',
          issue: 'Drum stuck',
          reportedDate: now,
          status: RepairStatus.reported,
          createdAt: now,
        ),
      ],
      tasks: [
        HomeTask(
          id: 't1',
          title: 'Clean lint trap',
          category: HomeTaskCategory.cleaning.value,
          frequency: TaskFrequency.monthly,
          nextDueDate: now.subtract(const Duration(days: 3)),
          createdAt: now,
        ),
      ],
      previousOverall: first.overall,
    );

    expect(worse.previousOverall, first.overall);
    expect(worse.overall, lessThan(first.overall));
    expect(worse.changeExplanation, isNotNull);
    expect(worse.changeExplanation!.toLowerCase(), contains('dropped'));
  });

  test('overall is weighted from area scores, not hardcoded', () {
    final score = service.calculate(
      assets: [asset(id: '1', name: 'Panel')],
      maintenance: const [],
      repairs: const [],
      tasks: const [],
    );

    final expected = ((score.maintenancePercent * 30) +
            (score.tasksPercent * 20) +
            (score.repairsPercent * 20) +
            (score.warrantyPercent * 15) +
            (score.informationPercent * 15)) /
        100;

    expect(score.overall, expected.round());
  });
}
