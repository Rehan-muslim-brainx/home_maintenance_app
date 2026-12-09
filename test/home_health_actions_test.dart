import 'package:flutter_test/flutter_test.dart';
import 'package:home_maintenance_app/models/asset.dart';
import 'package:home_maintenance_app/models/asset_category.dart';
import 'package:home_maintenance_app/models/home_task.dart';
import 'package:home_maintenance_app/models/maintenance_record.dart';
import 'package:home_maintenance_app/models/repair_record.dart';
import 'package:home_maintenance_app/models/repair_status.dart';
import 'package:home_maintenance_app/services/home_health_actions.dart';
import 'package:home_maintenance_app/services/home_setup_planner.dart';

final _today = DateTime(2026, 12, 9);

HomeTask _task(String id, int dueInDays, {bool active = true}) => HomeTask(
  id: id,
  title: 'Task $id',
  nextDueDate: _today.add(Duration(days: dueInDays)),
  isActive: active,
  createdAt: DateTime(2026, 1, 1),
);

Asset _asset(String id, {int? warrantyInDays}) => Asset(
  id: id,
  name: 'Asset $id',
  category: AssetCategory.appliance.value,
  warrantyExpiryDate: warrantyInDays == null
      ? null
      : _today.add(Duration(days: warrantyInDays)),
  createdAt: DateTime(2026, 1, 1),
);

RepairRecord _repair(
  String id,
  String assetId,
  RepairStatus status, {
  int reportedDaysAgo = 1,
}) => RepairRecord(
  id: id,
  assetId: assetId,
  issue: 'Leak',
  status: status,
  reportedDate: _today.subtract(Duration(days: reportedDaysAgo)),
  createdAt: DateTime(2026, 1, 1),
);

MaintenanceRecord _record(String id, String assetId, int nextInDays) =>
    MaintenanceRecord(
      id: id,
      assetId: assetId,
      maintenanceType: 'Service',
      serviceDate: _today.subtract(const Duration(days: 100)),
      nextMaintenanceDate: _today.add(Duration(days: nextInDays)),
    );

List<HealthAction> _build({
  List<MaintenanceRecord> maintenance = const [],
  List<HomeTask> tasks = const [],
  List<Asset> assets = const [],
  List<RepairRecord> repairs = const [],
  HomeSetupStatus? status = HomeSetupStatus.completed,
  bool hasPlan = true,
}) => HomeHealthActions.build(
  tasks: tasks,
  assets: assets,
  repairs: repairs,
  maintenance: maintenance,
  setupStatus: status,
  hasPlan: hasPlan,
  today: _today,
);

void main() {
  test('orders overdue, due soon, warranty, repair', () {
    final actions = _build(
      tasks: [
        _task('soon5', 5),
        _task('late1', -1),
        _task('soon0', 0),
        _task('late9', -9),
        _task('far', 30), // not listed
        _task('paused', -3, active: false), // not listed
      ],
      assets: [
        _asset('w10', warrantyInDays: 10),
        _asset('w90', warrantyInDays: 90), // outside 60 days
        _asset('expired', warrantyInDays: -5), // already expired
      ],
      repairs: [
        _repair('r1', 'w10', RepairStatus.values.firstWhere((s) => s.isActive)),
      ],
    );
    expect(actions.map((a) => (a.kind, a.targetId)), [
      (HealthActionKind.overdueTask, 'late9'),
      (HealthActionKind.overdueTask, 'late1'),
      (HealthActionKind.taskDueSoon, 'soon0'),
      (HealthActionKind.taskDueSoon, 'soon5'),
      (HealthActionKind.warrantyExpiring, 'w10'),
    ]);
    expect(actions.first.text, 'Task late9 is 9 days overdue');
    expect(actions[2].text, 'Task soon0 is due today');
  });

  test('caps the list at 5 rows without a nudge', () {
    final actions = _build(
      tasks: [for (var i = 1; i <= 8; i++) _task('t$i', -i)],
      status: null,
    );
    expect(actions.length, HomeHealthActions.maxRows);
    expect(
      actions.every((a) => a.kind == HealthActionKind.overdueTask),
      isTrue,
    );
  });

  test('reserves the last row for the nudge: 4 urgent + nudge', () {
    final actions = _build(
      tasks: [for (var i = 1; i <= 8; i++) _task('t$i', -i)],
      status: HomeSetupStatus.skipped,
      hasPlan: false,
    );
    expect(actions.length, HomeHealthActions.maxRows);
    expect(actions.map((a) => a.targetId).take(4), ['t8', 't7', 't6', 't5']);
    expect(actions.last.kind, HealthActionKind.buildPlan);
  });

  test('overdue tasks and maintenance are merged, most overdue first', () {
    final actions = _build(
      tasks: [_task('t3', -3), _task('t10', -10)],
      assets: [_asset('ac'), _asset('gen')],
      maintenance: [
        _record('m-ac-old', 'ac', -6), // soonest for ac: overdue 6 days
        _record('m-ac-new', 'ac', 40),
        _record('m-gen', 'gen', 5), // not overdue
        _record('m-gone', 'deleted', -30), // asset no longer exists
      ],
      status: null,
    );
    expect(actions.map((a) => (a.kind, a.targetId)), [
      (HealthActionKind.overdueTask, 't10'),
      (HealthActionKind.overdueMaintenance, 'm-ac-old'),
      (HealthActionKind.overdueTask, 't3'),
    ]);
    expect(actions[1].text, 'Asset ac maintenance is 6 days overdue');
  });

  test('repairs come after warranties; completed repairs are ignored', () {
    final active = RepairStatus.values.firstWhere((s) => s.isActive);
    final done = RepairStatus.values.firstWhere((s) => !s.isActive);
    final actions = _build(
      status: null, // no setup nudge in this test
      assets: [_asset('a', warrantyInDays: 59)],
      repairs: [
        _repair('new', 'a', active, reportedDaysAgo: 1),
        _repair('old', 'a', active, reportedDaysAgo: 10),
        _repair('done', 'a', done),
      ],
    );
    expect(actions.map((a) => a.targetId), ['a', 'old', 'new']);
    expect(actions[1].text, 'Finish the repair on Asset a');
  });

  group('setup nudges', () {
    test('build plan when skipped and no plan exists', () {
      for (final status in [
        HomeSetupStatus.skipped,
        HomeSetupStatus.skippedExistingUser,
      ]) {
        final actions = _build(status: status, hasPlan: false);
        expect(actions.single.kind, HealthActionKind.buildPlan);
      }
    });

    test('no build-plan nudge when a plan exists or status is unknown', () {
      expect(_build(status: HomeSetupStatus.skipped, hasPlan: true), isEmpty);
      expect(_build(status: null, hasPlan: false), isEmpty);
    });

    test('view plan when setup completed but there are no active tasks', () {
      expect(
        _build(status: HomeSetupStatus.completed).single.kind,
        HealthActionKind.viewPlan,
      );
      expect(
        _build(
          status: HomeSetupStatus.completed,
          tasks: [_task('paused', 3, active: false)],
        ).single.kind,
        HealthActionKind.viewPlan,
      );
      expect(
        _build(status: HomeSetupStatus.completed, tasks: [_task('t', 30)]),
        isEmpty,
      );
    });

    test('nudge comes after urgent items', () {
      final actions = _build(
        tasks: [_task('late', -2)],
        status: HomeSetupStatus.skippedExistingUser,
        hasPlan: false,
      );
      expect(actions.map((a) => a.kind), [
        HealthActionKind.overdueTask,
        HealthActionKind.buildPlan,
      ]);
    });
  });

  test('empty when nothing needs attention', () {
    expect(
      _build(
        tasks: [_task('later', 20)],
        assets: [_asset('a', warrantyInDays: 200)],
      ),
      isEmpty,
    );
  });

  test('counts and summary line', () {
    final active = RepairStatus.values.firstWhere((s) => s.isActive);
    final counts = HomeHealthActions.counts(
      tasks: [_task('a', -1), _task('b', -4), _task('c', 7), _task('d', 8)],
      maintenance: [_record('m', 'x', -2), _record('n', 'y', 3)],
      assets: [
        _asset('x', warrantyInDays: 60),
        _asset('y', warrantyInDays: 61),
      ],
      repairs: [_repair('r', 'x', active)],
      today: _today,
    );
    expect(
      (
        counts.overdueTasks,
        counts.overdueMaintenance,
        counts.overdue,
        counts.dueThisWeek,
        counts.warrantiesExpiring,
        counts.activeRepairs,
      ),
      (2, 1, 3, 1, 1, 1),
    );
    expect(
      HomeHealthActions.summaryLine(counts),
      '3 overdue items, 1 task due this week, 1 warranty expiring, '
      '1 active repair.',
    );
    expect(
      HomeHealthActions.summaryLine(
        const HomeHealthCounts(
          overdueTasks: 0,
          overdueMaintenance: 0,
          dueThisWeek: 0,
          warrantiesExpiring: 0,
          activeRepairs: 0,
        ),
      ),
      'Nothing needs attention right now.',
    );
  });

  test('score labels follow the card color thresholds', () {
    expect(HomeHealthActions.scoreLabel(100), 'In good shape');
    expect(HomeHealthActions.scoreLabel(80), 'In good shape');
    expect(HomeHealthActions.scoreLabel(79), 'Needs some attention');
    expect(HomeHealthActions.scoreLabel(55), 'Needs some attention');
    expect(HomeHealthActions.scoreLabel(54), 'Needs attention soon');
  });
}
