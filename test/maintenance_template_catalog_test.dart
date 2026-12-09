import 'package:flutter_test/flutter_test.dart';
import 'package:home_maintenance_app/core/constants/maintenance_template_catalog.dart';
import 'package:home_maintenance_app/models/asset_category.dart';
import 'package:home_maintenance_app/models/home_system_type.dart';
import 'package:home_maintenance_app/models/home_type.dart';
import 'package:home_maintenance_app/models/maintenance_template.dart';

void main() {
  const catalog = MaintenanceTemplateCatalog.all;

  group('catalog integrity', () {
    test('ids are unique and non-empty', () {
      final ids = catalog.map((t) => t.id).toList();
      expect(ids.every((id) => id.trim().isNotEmpty), isTrue);
      expect(ids.toSet().length, ids.length);
    });

    test('size is within 35 to 50 templates', () {
      expect(catalog.length, inInclusiveRange(35, 50));
    });

    test('every system except other has at least 3 templates', () {
      for (final system in HomeSystemType.values) {
        final count =
            MaintenanceTemplateCatalog.templatesForSystem(system).length;
        if (system == HomeSystemType.other) {
          expect(count, 0, reason: 'other');
        } else {
          expect(count, inInclusiveRange(3, 6), reason: system.name);
        }
      }
    });

    test('fields are sane', () {
      for (final t in catalog) {
        expect(t.title.trim(), isNotEmpty, reason: t.id);
        expect(t.shortDescription.trim(), isNotEmpty, reason: t.id);
        expect(t.frequencyMonths, greaterThan(0), reason: t.id);
        if (t.estimatedMinutes != null) {
          expect(t.estimatedMinutes, greaterThan(0), reason: t.id);
        }
      }
    });

    test('every system maps to an existing asset category', () {
      for (final system in HomeSystemType.values) {
        expect(AssetCategory.values, contains(system.assetCategory));
        expect(system.defaultAssetName.trim(), isNotEmpty);
      }
    });
  });

  group('templatesFor', () {
    test('returns only templates for the requested systems', () {
      final result = MaintenanceTemplateCatalog.templatesFor(
        systems: const [HomeSystemType.generator, HomeSystemType.pool],
      );
      expect(result, isNotEmpty);
      expect(
        result.map((t) => t.systemType).toSet(),
        {HomeSystemType.generator, HomeSystemType.pool},
      );
      expect(
        result.length,
        MaintenanceTemplateCatalog.templatesForSystem(HomeSystemType.generator)
                .length +
            MaintenanceTemplateCatalog.templatesForSystem(HomeSystemType.pool)
                .length,
      );
    });

    test('de-duplicates when a system is passed more than once', () {
      final once = MaintenanceTemplateCatalog.templatesFor(
        systems: const [HomeSystemType.roof],
      );
      final twice = MaintenanceTemplateCatalog.templatesFor(
        systems: const [HomeSystemType.roof, HomeSystemType.roof],
      );
      expect(twice.map((t) => t.id), once.map((t) => t.id));
      expect(twice.map((t) => t.id).toSet().length, twice.length);
    });

    test('empty systems returns empty list', () {
      expect(
        MaintenanceTemplateCatalog.templatesFor(systems: const []),
        isEmpty,
      );
      expect(
        MaintenanceTemplateCatalog.templatesFor(
          systems: const [HomeSystemType.other],
        ),
        isEmpty,
      );
    });

    test('home type filter removes non-applicable templates', () {
      final apartment = MaintenanceTemplateCatalog.templatesFor(
        systems: const [HomeSystemType.roof],
        homeType: HomeType.apartment,
      );
      final house = MaintenanceTemplateCatalog.templatesFor(
        systems: const [HomeSystemType.roof],
        homeType: HomeType.house,
      );
      expect(apartment.map((t) => t.id), ['roof_check_ceiling_stains']);
      expect(apartment.length, lessThan(house.length));
      expect(house.map((t) => t.id), contains('roof_clean_gutters'));
    });

    test('sort is priority, then frequency, then id and is deterministic', () {
      final systems = HomeSystemType.values.reversed.toList();
      final a = MaintenanceTemplateCatalog.templatesFor(systems: systems);
      final b = MaintenanceTemplateCatalog.templatesFor(
        systems: HomeSystemType.values,
      );
      expect(a.map((t) => t.id), b.map((t) => t.id));
      expect(a.length, catalog.length);

      for (var i = 1; i < a.length; i++) {
        final prev = a[i - 1];
        final cur = a[i];
        final ok = prev.priority.rank < cur.priority.rank ||
            (prev.priority == cur.priority &&
                (prev.frequencyMonths < cur.frequencyMonths ||
                    (prev.frequencyMonths == cur.frequencyMonths &&
                        prev.id.compareTo(cur.id) < 0)));
        expect(ok, isTrue, reason: '${prev.id} before ${cur.id}');
      }
    });
  });

  group('templatesForHomeType', () {
    test('includes "all home types" templates and excludes others', () {
      final condo = MaintenanceTemplateCatalog.templatesForHomeType(
        HomeType.condo,
      );
      expect(condo.every((t) => t.appliesTo(HomeType.condo)), isTrue);
      expect(condo.map((t) => t.id), contains('smoke_test_alarms'));
      expect(condo.map((t) => t.id), isNot(contains('roof_clean_gutters')));

      final villa = MaintenanceTemplateCatalog.templatesForHomeType(
        HomeType.villa,
      );
      expect(villa.map((t) => t.id), contains('roof_clean_gutters'));
    });
  });

  group('byId', () {
    test('hit', () {
      final t = MaintenanceTemplateCatalog.byId('gen_test_run');
      expect(t, isNotNull);
      expect(t!.systemType, HomeSystemType.generator);
    });

    test('miss', () {
      expect(MaintenanceTemplateCatalog.byId('does_not_exist'), isNull);
      expect(MaintenanceTemplateCatalog.byId(''), isNull);
    });
  });

  group('season to months', () {
    test('northern hemisphere (default)', () {
      expect(
        MaintenanceTemplateCatalog.monthsForSeason(MaintenanceSeason.spring),
        [3, 4, 5],
      );
      expect(
        MaintenanceTemplateCatalog.monthsForSeason(MaintenanceSeason.summer),
        [6, 7, 8],
      );
      expect(
        MaintenanceTemplateCatalog.monthsForSeason(MaintenanceSeason.autumn),
        [9, 10, 11],
      );
      expect(
        MaintenanceTemplateCatalog.monthsForSeason(MaintenanceSeason.winter),
        [12, 1, 2],
      );
    });

    test('southern hemisphere shifts by six months', () {
      List<int> south(MaintenanceSeason s) =>
          MaintenanceTemplateCatalog.monthsForSeason(s,
              southernHemisphere: true);
      expect(south(MaintenanceSeason.spring), [9, 10, 11]);
      expect(south(MaintenanceSeason.summer), [12, 1, 2]);
      expect(south(MaintenanceSeason.autumn), [3, 4, 5]);
      expect(south(MaintenanceSeason.winter), [6, 7, 8]);
    });

    test('anytime is every month in both hemispheres', () {
      final all = List<int>.generate(12, (i) => i + 1);
      expect(
        MaintenanceTemplateCatalog.monthsForSeason(MaintenanceSeason.anytime),
        all,
      );
      expect(
        MaintenanceTemplateCatalog.monthsForSeason(
          MaintenanceSeason.anytime,
          southernHemisphere: true,
        ),
        all,
      );
    });

    test('the four seasons cover all 12 months exactly once', () {
      for (final southern in [false, true]) {
        final months = [
          for (final s in MaintenanceSeason.values)
            if (s != MaintenanceSeason.anytime)
              ...s.months(southernHemisphere: southern),
        ]..sort();
        expect(months, List<int>.generate(12, (i) => i + 1));
      }
    });
  });
}
