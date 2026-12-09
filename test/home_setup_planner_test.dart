import 'package:flutter_test/flutter_test.dart';
import 'package:home_maintenance_app/models/asset.dart';
import 'package:home_maintenance_app/models/asset_category.dart';
import 'package:home_maintenance_app/models/home_system_type.dart';
import 'package:home_maintenance_app/services/home_setup_planner.dart';

Asset _asset(String id, String name, AssetCategory category) => Asset(
  id: id,
  name: name,
  category: category.value,
  createdAt: DateTime(2026, 1, 1),
);

void main() {
  group('gateDecision', () {
    test('fresh install with no data shows setup', () {
      expect(
        HomeSetupPlanner.gateDecision(
          storedStatus: null,
          hasExistingData: false,
        ),
        SetupGateDecision.showSetup,
      );
    });

    test('existing user with data is marked skipped, never shown', () {
      expect(
        HomeSetupPlanner.gateDecision(
          storedStatus: null,
          hasExistingData: true,
        ),
        SetupGateDecision.markExistingUserSkipped,
      );
    });

    test('any stored status proceeds to dashboard', () {
      for (final status in HomeSetupStatus.values) {
        for (final hasData in [true, false]) {
          expect(
            HomeSetupPlanner.gateDecision(
              storedStatus: status,
              hasExistingData: hasData,
            ),
            SetupGateDecision.proceed,
          );
        }
      }
    });

    test('status storage values round-trip and tolerate unknown', () {
      for (final status in HomeSetupStatus.values) {
        expect(HomeSetupStatusX.fromStorage(status.storageValue), status);
      }
      expect(
        HomeSetupStatus.skippedExistingUser.storageValue,
        'skipped_existing_user',
      );
      expect(HomeSetupStatusX.fromStorage('something_new'), isNull);
      expect(HomeSetupStatusX.fromStorage(null), isNull);
      expect(HomeSetupStatusX.fromStorage(42), isNull);
    });
  });

  group('planAssets', () {
    test('maps each selected system to its default name and category', () {
      final plan = HomeSetupPlanner.planAssets(
        selected: const [
          HomeSystemType.airConditioner,
          HomeSystemType.hvac,
          HomeSystemType.generator,
        ],
        existingAssets: const [],
      );
      expect(plan.toCreate, [
        HomeSystemType.airConditioner,
        HomeSystemType.hvac,
        HomeSystemType.generator,
      ]);
      expect(plan.alreadyPresent, isEmpty);
      expect(plan.sameCategoryAssets, isEmpty);
      expect(HomeSystemType.airConditioner.assetCategory, AssetCategory.hvacAc);
      expect(HomeSystemType.generator.defaultAssetName, 'Generator');
    });

    test('empty selection creates nothing', () {
      final plan = HomeSetupPlanner.planAssets(
        selected: const [],
        existingAssets: [_asset('1', 'Generator', AssetCategory.generator)],
      );
      expect(plan.toCreate, isEmpty);
      expect(plan.alreadyPresent, isEmpty);
      expect(plan.sameCategoryAssets, isEmpty);
    });

    test('other never creates an asset', () {
      final plan = HomeSetupPlanner.planAssets(
        selected: const [HomeSystemType.other],
        existingAssets: const [],
      );
      expect(plan.toCreate, isEmpty);
    });

    test(
      'skips only when category AND default name match (case-insensitive)',
      () {
        final plan = HomeSetupPlanner.planAssets(
          selected: const [
            HomeSystemType.airConditioner,
            HomeSystemType.hvac,
            HomeSystemType.generator,
          ],
          existingAssets: [
            _asset('1', '  air CONDITIONER ', AssetCategory.hvacAc),
            // Same name, different category: not a duplicate.
            _asset('2', 'Generator', AssetCategory.other),
          ],
        );
        expect(plan.alreadyPresent, [HomeSystemType.airConditioner]);
        expect(plan.toCreate, [HomeSystemType.hvac, HomeSystemType.generator]);
      },
    );

    test('running twice creates nothing the second time', () {
      const selected = [HomeSystemType.pool, HomeSystemType.roof];
      final first = HomeSetupPlanner.planAssets(
        selected: selected,
        existingAssets: const [],
      );
      final created = [
        for (final s in first.toCreate)
          _asset(s.name, s.defaultAssetName, s.assetCategory),
      ];
      final second = HomeSetupPlanner.planAssets(
        selected: selected,
        existingAssets: created,
      );
      expect(second.toCreate, isEmpty);
      expect(second.alreadyPresent, selected);
      expect(second.sameCategoryAssets, isEmpty);
    });

    test('lists same-category assets that are not exact duplicates', () {
      final daikin = _asset('1', 'Daikin split AC', AssetCategory.hvacAc);
      final ac = _asset('2', 'Air Conditioner', AssetCategory.hvacAc);
      final fridge = _asset('3', 'Fridge', AssetCategory.appliance);
      final plan = HomeSetupPlanner.planAssets(
        selected: const [HomeSystemType.airConditioner],
        existingAssets: [daikin, ac, fridge],
      );
      expect(plan.sameCategoryAssets, [daikin]);
      expect(plan.alreadyPresent, [HomeSystemType.airConditioner]);
    });

    test('legacy "Appliance" label is treated as Appliances', () {
      final plan = HomeSetupPlanner.planAssets(
        selected: const [HomeSystemType.refrigerator],
        existingAssets: [
          Asset(
            id: 'x',
            name: 'Refrigerator',
            category: 'Appliance',
            createdAt: DateTime(2026, 1, 1),
          ),
        ],
      );
      expect(plan.alreadyPresent, [HomeSystemType.refrigerator]);
    });
  });
}
