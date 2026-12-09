import 'package:flutter_test/flutter_test.dart';
import 'package:home_maintenance_app/core/constants/maintenance_template_catalog.dart';
import 'package:home_maintenance_app/models/asset.dart';
import 'package:home_maintenance_app/models/asset_category.dart';
import 'package:home_maintenance_app/models/home_system_type.dart';
import 'package:home_maintenance_app/models/home_type.dart';
import 'package:home_maintenance_app/models/maintenance_template.dart';
import 'package:home_maintenance_app/models/task_frequency.dart';
import 'package:home_maintenance_app/services/maintenance_planner.dart';

final _today = DateTime(2026, 12, 9);

Asset _asset(
  String id,
  String name,
  AssetCategory category, {
  DateTime? createdAt,
}) => Asset(
  id: id,
  name: name,
  category: category.value,
  createdAt: createdAt ?? DateTime(2026, 1, 1),
);

MaintenanceTemplate _t(String id) => MaintenanceTemplateCatalog.byId(id)!;

void main() {
  group('interval conversion', () {
    test('months to intervalDays uses round(months * 30.4375)', () {
      expect(MaintenancePlanner.intervalDaysFor(1), 30);
      expect(MaintenancePlanner.intervalDaysFor(3), 91);
      expect(MaintenancePlanner.intervalDaysFor(6), 183);
      expect(MaintenancePlanner.intervalDaysFor(12), 365);
      expect(MaintenancePlanner.intervalDaysFor(24), 731);
      expect(MaintenancePlanner.intervalDaysFor(36), 1096);
    });

    test('calendar presets for 1/3/6/12 months, custom otherwise', () {
      expect(MaintenancePlanner.frequencyFor(1), TaskFrequency.monthly);
      expect(MaintenancePlanner.frequencyFor(3), TaskFrequency.quarterly);
      expect(MaintenancePlanner.frequencyFor(6), TaskFrequency.everySixMonths);
      expect(MaintenancePlanner.frequencyFor(12), TaskFrequency.yearly);
      expect(MaintenancePlanner.frequencyFor(24), TaskFrequency.custom);
    });
  });

  group('first due date', () {
    test('seasonal: future season lands in its first month, days 1-14', () {
      // Spring (Mar-May) seen from December -> March next year.
      final due = MaintenancePlanner.firstDueDate(
        _t('ac_clean_outdoor_unit'),
        _today,
      );
      expect(due.year, 2027);
      expect(due.month, 3);
      expect(due.day, inInclusiveRange(1, 14));

      // Autumn (Sep-Nov) from December -> September next year.
      final autumn = MaintenancePlanner.firstDueDate(
        _t('hvac_heating_service'),
        _today,
      );
      expect((autumn.year, autumn.month), (2027, 9));
    });

    test('seasonal: current season is due this month, not in the past', () {
      // Winter includes December.
      final due = MaintenancePlanner.firstDueDate(
        _t('garden_trim_trees'),
        _today,
      );
      expect((due.year, due.month), (2026, 12));
      expect(due.day, inInclusiveRange(9, 15));

      final lateMonth = MaintenancePlanner.firstDueDate(
        _t('garden_trim_trees'),
        DateTime(2026, 12, 30),
      );
      expect((lateMonth.month, lateMonth.day >= 30), (12, true));
      expect(lateMonth.day, lessThanOrEqualTo(31));
    });

    test('non-seasonal high priority: due within 1-14 days', () {
      for (final template in MaintenanceTemplateCatalog.all) {
        if (template.isSeasonal) continue;
        if (template.priority != TemplatePriority.high) continue;
        final days = MaintenancePlanner.firstDueDate(
          template,
          _today,
        ).difference(_today).inDays;
        expect(days, inInclusiveRange(1, 14), reason: template.id);
      }
    });

    test('non-seasonal medium/low: spread across interval, max 365 days', () {
      var beyond90 = 0;
      for (final template in MaintenanceTemplateCatalog.all) {
        if (template.isSeasonal) continue;
        if (template.priority == TemplatePriority.high) continue;
        final interval = MaintenancePlanner.intervalDaysFor(
          template.frequencyMonths,
        );
        final span = interval < 365 ? interval : 365;
        final days = MaintenancePlanner.firstDueDate(
          template,
          _today,
        ).difference(_today).inDays;
        expect(days, inInclusiveRange(1, span), reason: template.id);
        expect(
          days,
          1 + MaintenancePlanner.stableHash(template.id) % span,
          reason: template.id,
        );
        if (days > 90) beyond90++;
      }
      // The spread actually pushes some first due dates past the window.
      expect(beyond90, greaterThan(0));
    });

    test('a 24-month interval is capped at 365 days', () {
      final t = _t('wh_inspect_anode_rod'); // medium, 24 months
      final days = MaintenancePlanner.firstDueDate(
        t,
        _today,
      ).difference(_today).inDays;
      expect(days, inInclusiveRange(1, 365));
    });

    test('stagger is deterministic and spreads tasks', () {
      expect(MaintenancePlanner.stableHash(''), 0x811c9dc5);
      expect(
        MaintenancePlanner.stableHash('gen_test_run'),
        MaintenancePlanner.stableHash('gen_test_run'),
      );
      for (final template in MaintenanceTemplateCatalog.all) {
        expect(
          MaintenancePlanner.firstDueDate(template, _today),
          MaintenancePlanner.firstDueDate(template, _today),
          reason: template.id,
        );
      }
      final highDays = {
        for (final t in MaintenanceTemplateCatalog.all)
          if (!t.isSeasonal && t.priority == TemplatePriority.high)
            MaintenancePlanner.firstDueDate(t, _today),
      };
      expect(highDays.length, greaterThan(1));
    });
  });

  group('asset matching', () {
    test('matches category and default name, case-insensitive', () {
      final assets = [
        _asset('wrongCat', 'Generator', AssetCategory.other),
        _asset('ok', '  GENERATOR ', AssetCategory.generator),
        _asset('otherName', 'Honda', AssetCategory.generator),
      ];
      expect(
        MaintenancePlanner.matchAsset(HomeSystemType.generator, assets)?.id,
        'ok',
      );
    });

    test('oldest wins when several match; null when none', () {
      final assets = [
        _asset(
          'new',
          'Generator',
          AssetCategory.generator,
          createdAt: DateTime(2026, 6, 1),
        ),
        _asset(
          'old',
          'Generator',
          AssetCategory.generator,
          createdAt: DateTime(2025, 6, 1),
        ),
      ];
      expect(
        MaintenancePlanner.matchAsset(HomeSystemType.generator, assets)?.id,
        'old',
      );
      expect(
        MaintenancePlanner.matchAsset(HomeSystemType.pool, assets),
        isNull,
      );
    });

    test('systems without a matching asset produce no tasks', () {
      final planned = MaintenancePlanner.plan(
        homeType: HomeType.house,
        systems: const [HomeSystemType.generator, HomeSystemType.pool],
        assets: [_asset('g', 'Generator', AssetCategory.generator)],
        ledger: const {},
        today: _today,
      );
      expect(planned, isNotEmpty);
      expect(
        planned.every((p) => p.template.systemType == HomeSystemType.generator),
        isTrue,
      );
      expect(planned.every((p) => p.assetId == 'g'), isTrue);
    });
  });

  group('plan and ledger', () {
    final assets = [
      _asset('ac', 'Air Conditioner', AssetCategory.hvacAc),
      _asset('roof', 'Roof & Gutters', AssetCategory.other),
    ];
    const systems = [HomeSystemType.airConditioner, HomeSystemType.roof];

    test('one task per template with ledger keys and intervals', () {
      final planned = MaintenancePlanner.plan(
        homeType: HomeType.house,
        systems: systems,
        assets: assets,
        ledger: const {},
        today: _today,
      );
      final expected = MaintenanceTemplateCatalog.templatesFor(
        systems: systems,
        homeType: HomeType.house,
      );
      expect(planned.map((p) => p.template.id), expected.map((t) => t.id));
      final pro = planned.firstWhere(
        (p) => p.template.id == 'roof_professional_inspection',
      );
      expect(pro.ledgerKey, 'roof|roof_professional_inspection');
      expect(pro.frequency, TaskFrequency.custom);
      expect(pro.customIntervalDays, 731);
      final monthly = planned.firstWhere(
        (p) => p.template.id == 'ac_clean_filters',
      );
      expect(monthly.customIntervalDays, isNull);
    });

    test('home type filters templates', () {
      final planned = MaintenancePlanner.plan(
        homeType: HomeType.apartment,
        systems: const [HomeSystemType.roof],
        assets: assets,
        ledger: const {},
        today: _today,
      );
      expect(planned.map((p) => p.template.id), ['roof_check_ceiling_stains']);
    });

    /// Simulates the service: created items get a task id, the rest pending.
    Map<String, String> apply(
      List<PlannedTask> planned,
      Map<String, String> ledger,
    ) {
      final next = {...ledger};
      for (final p in planned) {
        next[p.ledgerKey] = p.createTask
            ? 'task-${p.ledgerKey}'
            : MaintenancePlanner.pendingMarker;
      }
      return next;
    }

    test('second run creates nothing', () {
      final first = MaintenancePlanner.plan(
        homeType: HomeType.house,
        systems: systems,
        assets: assets,
        ledger: const {},
        today: _today,
      );
      final ledger = apply(first, const {});
      final second = MaintenancePlanner.plan(
        homeType: HomeType.house,
        systems: systems,
        assets: assets,
        ledger: ledger,
        today: _today,
      );
      expect(second, isEmpty);
    });

    test('a deleted task is never recreated', () {
      // The ledger keeps the task id even after the user deletes the task;
      // the planner never sees tasks, only ledger entries.
      final ledger = apply(
        MaintenancePlanner.plan(
          homeType: HomeType.house,
          systems: systems,
          assets: assets,
          ledger: const {},
          today: _today,
        ),
        const {},
      );
      expect(ledger['ac|ac_clean_filters'], startsWith('task-'));
      for (final days in [0, 40, 200, 400]) {
        final again = MaintenancePlanner.plan(
          homeType: HomeType.house,
          systems: systems,
          assets: assets,
          ledger: ledger,
          today: _today.add(Duration(days: days)),
        );
        expect(
          again.map((p) => p.ledgerKey),
          isNot(contains('ac|ac_clean_filters')),
        );
      }
    });

    test(
      'only items due within 90 days create tasks; the rest are pending',
      () {
        final planned = MaintenancePlanner.plan(
          homeType: HomeType.house,
          systems: HomeSystemType.values,
          assets: [
            for (final s in HomeSystemType.values)
              _asset(s.name, s.defaultAssetName, s.assetCategory),
          ],
          ledger: const {},
          today: _today,
        );
        expect(planned.length, MaintenanceTemplateCatalog.all.length);
        for (final p in planned) {
          final days = p.firstDueDate.difference(_today).inDays;
          expect(p.createTask, days <= 90, reason: p.template.id);
          if (!p.template.isSeasonal &&
              p.template.priority == TemplatePriority.high) {
            expect(p.createTask, isTrue, reason: p.template.id);
          }
        }
        // Autumn templates from December are ~9 months out: pending.
        final autumn = planned.firstWhere(
          (p) => p.template.id == 'hvac_heating_service',
        );
        expect(autumn.createTask, isFalse);
        expect(
          planned.where((p) => p.createTask).length,
          lessThan(planned.length),
        );
      },
    );

    test('window boundary is inclusive at 90 days', () {
      expect(
        MaintenancePlanner.isWithinWindow(DateTime(2027, 3, 9), _today),
        isTrue,
      );
      expect(
        MaintenancePlanner.isWithinWindow(DateTime(2027, 3, 10), _today),
        isFalse,
      );
    });

    test('pending items stay pending, then are promoted inside the window', () {
      const key = 'ac|ac_professional_service'; // spring, from December
      final first = MaintenancePlanner.plan(
        homeType: HomeType.house,
        systems: const [HomeSystemType.airConditioner],
        assets: assets,
        ledger: const {},
        today: DateTime(2026, 9, 1), // spring is ~6 months away
      );
      final item = first.firstWhere((p) => p.ledgerKey == key);
      expect(item.createTask, isFalse);
      final ledger = apply(first, const {});
      expect(ledger[key], MaintenancePlanner.pendingMarker);

      // Still outside the window: nothing to do for that key.
      final stillPending = MaintenancePlanner.plan(
        homeType: HomeType.house,
        systems: const [HomeSystemType.airConditioner],
        assets: assets,
        ledger: ledger,
        today: DateTime(2026, 10, 1),
      );
      expect(stillPending.map((p) => p.ledgerKey), isNot(contains(key)));

      // Inside the window: promoted once.
      final promoted = MaintenancePlanner.plan(
        homeType: HomeType.house,
        systems: const [HomeSystemType.airConditioner],
        assets: assets,
        ledger: ledger,
        today: DateTime(2027, 1, 15),
      );
      final promotedItem = promoted.singleWhere((p) => p.ledgerKey == key);
      expect(promotedItem.createTask, isTrue);
      expect(
        (promotedItem.firstDueDate.year, promotedItem.firstDueDate.month),
        (2027, 3),
      );

      final afterPromotion = apply(promoted, ledger);
      expect(afterPromotion[key], startsWith('task-'));
      expect(
        MaintenancePlanner.plan(
          homeType: HomeType.house,
          systems: const [HomeSystemType.airConditioner],
          assets: assets,
          ledger: afterPromotion,
          today: DateTime(2027, 1, 15),
        ),
        isEmpty,
      );
    });

    test('pending items of a deselected system stay pending', () {
      final ledger = {'ac|ac_professional_service': 'pending'};
      final deselected = MaintenancePlanner.plan(
        homeType: HomeType.house,
        systems: const [HomeSystemType.roof],
        assets: assets,
        ledger: ledger,
        today: DateTime(2027, 2, 1),
      );
      expect(
        deselected.map((p) => p.ledgerKey),
        isNot(contains('ac|ac_professional_service')),
      );

      // Re-selected later: promoted as normal.
      final reselected = MaintenancePlanner.plan(
        homeType: HomeType.house,
        systems: const [HomeSystemType.airConditioner],
        assets: assets,
        ledger: ledger,
        today: DateTime(2027, 2, 1),
      );
      expect(
        reselected
            .where((p) => p.ledgerKey == 'ac|ac_professional_service')
            .single
            .createTask,
        isTrue,
      );
    });

    test('pending items for a deleted asset are ignored', () {
      final promoted = MaintenancePlanner.plan(
        homeType: HomeType.house,
        systems: const [HomeSystemType.airConditioner],
        assets: const [],
        ledger: const {'gone|ac_professional_service': 'pending'},
        today: DateTime(2027, 2, 1),
      );
      expect(promoted, isEmpty);
    });

    test('key helpers', () {
      expect(MaintenancePlanner.assetIdFromKey('a|b'), 'a');
      expect(MaintenancePlanner.assetIdFromKey('bad'), isNull);
    });

    test('templateIdFromKey', () {
      expect(MaintenancePlanner.templateIdFromKey('a|b'), 'b');
      expect(MaintenancePlanner.templateIdFromKey('bad'), isNull);
      expect(MaintenancePlanner.templateIdFromKey('a|'), isNull);
    });
  });

  group('sections', () {
    PlanSection section(DateTime due, {bool seasonal = false}) =>
        MaintenancePlanner.sectionFor(
          dueDate: due,
          isSeasonal: seasonal,
          today: _today,
        );

    test('overdue, this month, seasonal, upcoming', () {
      expect(section(DateTime(2026, 12, 8)), PlanSection.overdue);
      expect(
        section(DateTime(2026, 11, 30), seasonal: true),
        PlanSection.overdue,
      );
      expect(section(DateTime(2026, 12, 9)), PlanSection.thisMonth);
      expect(
        section(DateTime(2026, 12, 31), seasonal: true),
        PlanSection.thisMonth,
      );
      expect(
        section(DateTime(2027, 1, 1), seasonal: true),
        PlanSection.seasonal,
      );
      expect(section(DateTime(2027, 1, 1)), PlanSection.upcoming);
    });

    test('time of day on the due date does not make it overdue', () {
      expect(
        MaintenancePlanner.sectionFor(
          dueDate: DateTime(2026, 12, 9),
          isSeasonal: false,
          today: DateTime(2026, 12, 9, 23, 59),
        ),
        PlanSection.thisMonth,
      );
    });
  });

  group('weekly cap', () {
    final allAssets = [
      for (final s in HomeSystemType.values)
        _asset(s.name, s.defaultAssetName, s.assetCategory),
    ];

    List<PlannedTask> fullHouse({
      List<DateTime> existing = const [],
      Iterable<HomeSystemType> systems = HomeSystemType.values,
    }) => MaintenancePlanner.plan(
      homeType: HomeType.house,
      systems: systems,
      assets: allAssets,
      ledger: const {},
      today: _today,
      existingPlanDueDates: existing,
    );

    Map<DateTime, int> perWeek(Iterable<DateTime> dates) {
      final counts = <DateTime, int>{};
      for (final d in dates) {
        final w = MaintenancePlanner.weekStart(d);
        counts[w] = (counts[w] ?? 0) + 1;
      }
      return counts;
    }

    PlannedTask item(String templateId, DateTime due) {
      final t = _t(templateId);
      return PlannedTask(
        ledgerKey: 'a|$templateId',
        assetId: 'a',
        template: t,
        frequency: MaintenancePlanner.frequencyFor(t.frequencyMonths),
        customIntervalDays: null,
        firstDueDate: due,
        createTask: true,
      );
    }

    test('weeks start on Monday', () {
      expect(MaintenancePlanner.weekStart(_today), DateTime.utc(2026, 12, 7));
      expect(
        MaintenancePlanner.weekStart(DateTime(2026, 12, 13)),
        DateTime.utc(2026, 12, 7),
      );
      expect(
        MaintenancePlanner.weekStart(DateTime(2026, 12, 14)),
        DateTime.utc(2026, 12, 14),
      );
    });

    test('no week has more than 3 created tasks (full house)', () {
      final created = fullHouse().where((p) => p.createTask);
      final counts = perWeek(created.map((p) => p.firstDueDate));
      expect(counts.values.every((n) => n <= 3), isTrue, reason: '$counts');
      for (final p in created) {
        expect(
          MaintenancePlanner.isWithinWindow(p.firstDueDate, _today),
          isTrue,
        );
      }
    });

    test('deterministic and independent of input order', () {
      String sig(List<PlannedTask> ps) =>
          (ps
                  .map(
                    (p) => '${p.ledgerKey}:${p.firstDueDate}:${p.createTask}',
                  )
                  .toList()
                ..sort())
              .join(',');
      expect(sig(fullHouse()), sig(fullHouse()));
      expect(
        sig(fullHouse(systems: HomeSystemType.values.reversed)),
        sig(fullHouse()),
      );
    });

    test('overflow order: priority first, then template-id hash', () {
      final due = DateTime(2026, 12, 10);
      final next = DateTime(2026, 12, 17);
      // Two lows and two highs in one week; only 3 fit.
      final placed = MaintenancePlanner.applyWeeklyCap(
        [
          item('plumb_clear_slow_drains', due), // low
          item('gen_test_run', due), // high
          item('wash_clean_drum', due), // low
          item('smoke_test_alarms', due), // high
        ],
        const [],
        _today,
      );
      final byId = {for (final p in placed) p.template.id: p.firstDueDate};
      expect(byId['gen_test_run'], due);
      expect(byId['smoke_test_alarms'], due);
      // Of the two lows, the smaller hash keeps the last slot.
      final lows = ['plumb_clear_slow_drains', 'wash_clean_drum']
        ..sort(
          (a, b) =>
              MaintenancePlanner.stableHash(a)
                  .compareTo(MaintenancePlanner.stableHash(b)),
        );
      expect(byId[lows.first], due);
      expect(byId[lows.last], next);
    });

    test('existing ledger tasks count toward the cap', () {
      final due = DateTime(2026, 12, 10);
      final placed = MaintenancePlanner.applyWeeklyCap(
        [item('gen_test_run', due)],
        [DateTime(2026, 12, 7), DateTime(2026, 12, 9), DateTime(2026, 12, 13)],
        _today,
      );
      expect(placed.single.firstDueDate, DateTime(2026, 12, 17));
      expect(placed.single.createTask, isTrue);
    });

    test('items pushed past 90 days become pending', () {
      // Fill every week of the window with 3 existing tasks.
      final existing = [
        for (var d = 0; d <= 100; d += 7)
          for (var k = 0; k < 3; k++) _today.add(Duration(days: d)),
      ];
      final placed = MaintenancePlanner.applyWeeklyCap(
        [item('gen_test_run', DateTime(2026, 12, 10))],
        existing,
        _today,
      );
      expect(placed.single.createTask, isFalse);
      expect(
        MaintenancePlanner.isWithinWindow(placed.single.firstDueDate, _today),
        isFalse,
      );
    });

    test('seasonal items never leave their season', () {
      final existing = [
        for (var d = 0; d <= 100; d += 7)
          for (var k = 0; k < 3; k++) _today.add(Duration(days: d)),
      ];
      final original = DateTime(2026, 12, 11); // winter
      final placed = MaintenancePlanner.applyWeeklyCap(
        [item('garden_trim_trees', original)],
        existing,
        _today,
      );
      // No in-season week has room: it keeps its original date.
      expect(placed.single.firstDueDate, original);
      expect(placed.single.createTask, isTrue);
    });

    test('pending items pass through and are not counted', () {
      final pending = PlannedTask(
        ledgerKey: 'a|hvac_heating_service',
        assetId: 'a',
        template: _t('hvac_heating_service'),
        frequency: TaskFrequency.yearly,
        customIntervalDays: null,
        firstDueDate: DateTime(2027, 9, 3),
        createTask: false,
      );
      final placed = MaintenancePlanner.applyWeeklyCap(
        [pending],
        const [],
        _today,
      );
      expect(identical(placed.single.template, pending.template), isTrue);
      expect(placed.single.firstDueDate, pending.firstDueDate);
      expect(placed.single.createTask, isFalse);
    });

    test('forAsset plans only that asset and system', () {
      final planned = MaintenancePlanner.plan(
        homeType: null,
        systems: const [],
        assets: const [],
        ledger: const {'other|ac_clean_filters': 'task-1'},
        today: _today,
        forAsset: (assetId: 'new-ac', system: HomeSystemType.airConditioner),
      );
      expect(planned.map((p) => p.ledgerKey).toSet(), {
        for (final t in MaintenanceTemplateCatalog.templatesForSystem(
          HomeSystemType.airConditioner,
        ))
          'new-ac|${t.id}',
      });
    });
  });
}
