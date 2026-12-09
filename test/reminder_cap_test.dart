import 'package:flutter_test/flutter_test.dart';
import 'package:home_maintenance_app/services/reminder_scheduler.dart';

ReminderCandidate _c(int id, DateTime when) =>
    ReminderCandidate(id: id, title: 't$id', body: 'b$id', when: when);

void main() {
  final now = DateTime(2026, 12, 9, 12);

  test('drops past and current fire times', () {
    final selected = ReminderScheduler.selectForScheduling([
      _c(1, now.subtract(const Duration(minutes: 1))),
      _c(2, now),
      _c(3, now.add(const Duration(minutes: 1))),
    ], now: now);
    expect(selected.map((c) => c.id), [3]);
  });

  test('sorts by fire time, then id', () {
    final t = now.add(const Duration(days: 1));
    final selected = ReminderScheduler.selectForScheduling([
      _c(9, now.add(const Duration(days: 3))),
      _c(5, t),
      _c(4, t),
      _c(7, now.add(const Duration(days: 2))),
    ], now: now);
    expect(selected.map((c) => c.id), [4, 5, 7, 9]);
  });

  test('keeps only the soonest 60', () {
    final candidates = [
      for (var i = 0; i < 150; i++)
        _c(i, now.add(Duration(hours: 150 - i))), // reverse order
    ];
    final selected = ReminderScheduler.selectForScheduling(
      candidates,
      now: now,
    );
    expect(ReminderScheduler.maxPendingReminders, 60);
    expect(selected.length, 60);
    expect(selected.first.id, 149); // soonest
    expect(selected.last.id, 90);
  });

  test('fewer than the cap are all kept; fields pass through unchanged', () {
    final c = ReminderCandidate(
      id: 42,
      title: 'Home Task Due Soon',
      body: '"Test" is due in 7 days.',
      when: now.add(const Duration(days: 7)),
      payload: 'task:x:soon:7',
    );
    final selected = ReminderScheduler.selectForScheduling([c], now: now);
    expect(identical(selected.single, c), isTrue);
    expect(ReminderScheduler.selectForScheduling(const [], now: now), isEmpty);
  });

  test('custom cap', () {
    final selected = ReminderScheduler.selectForScheduling(
      [for (var i = 0; i < 10; i++) _c(i, now.add(Duration(days: i + 1)))],
      now: now,
      cap: 3,
    );
    expect(selected.map((c) => c.id), [0, 1, 2]);
  });
}
