import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/features/notifications/domain/notification_ids.dart';
import 'package:yawmi/features/notifications/domain/notification_plan.dart';
import 'package:yawmi/features/notifications/domain/notification_prefs.dart';

DayPrayerTimes _times(DateTime day) {
  DateTime at(int h, int m) => DateTime(day.year, day.month, day.day, h, m);
  return DayPrayerTimes(day, {
    Prayer.fajr: at(4, 58),
    Prayer.dhuhr: at(12, 8),
    Prayer.asr: at(15, 20),
    Prayer.maghrib: at(17, 52),
    Prayer.isha: at(19, 10),
  });
}

List<PlannedNotification> _plan({
  required DateTime now,
  bool Function(DateTime)? isRamadan,
  Duration? suhoorBefore = const Duration(minutes: 45),
}) => NotificationPlanner.plan(
  NotificationPlanInput(
    now: now,
    prefs: NotificationPrefs.defaults,
    prayerTimes: _times,
    dayLog: (_) => null,
    isRamadan: isRamadan ?? (_) => true,
    suhoorBefore: suhoorBefore,
  ),
);

void main() {
  // 2027-02-20 13:00, in Ramadan.
  final now = DateTime(2027, 2, 20, 13);

  test('suhoor reminder 45 min before each Fajr, ids 8000 + offset', () {
    final plan = _plan(now: now);
    final suhoor = plan.where((n) => n.id >= 8000 && n.id < 8100).toList();
    // Today's Fajr is past: tomorrow .. day 6.
    expect(suhoor.map((n) => n.id), [for (var i = 1; i < 7; i++) NotificationIds.suhoor(i)]);
    expect(suhoor.first.at, DateTime(2027, 2, 21, 4, 13));
    expect(suhoor.first.title, 'وقت السحور');
    expect(suhoor.first.body, contains('٤:٥٨'));
    expect(plan.map((n) => n.id).toSet().length, plan.length);
  });

  test('Maghrib is announced as iftar on Ramadan days only', () {
    final plan = _plan(now: now, isRamadan: (d) => d.day == 20);
    final today = plan.firstWhere((n) => n.id == NotificationIds.prayer(0, Prayer.maghrib));
    final tomorrow = plan.firstWhere((n) => n.id == NotificationIds.prayer(1, Prayer.maghrib));
    expect(today.title, 'المغرب · وقت الفطار');
    expect(tomorrow.title, isNot(contains('الفطار')));
    // Suhoor only on Ramadan days (tomorrow isn't one here).
    expect(plan.any((n) => n.id == NotificationIds.suhoor(1)), isFalse);
  });

  test('no suhoor when the reminder is off or outside Ramadan', () {
    bool hasSuhoor(List<PlannedNotification> p) => p.any((n) => n.id >= 8000 && n.id < 8100);
    expect(hasSuhoor(_plan(now: now, suhoorBefore: null)), isFalse);
    expect(hasSuhoor(_plan(now: now, isRamadan: (_) => false)), isFalse);
  });

  test('the Ramadan range does not collide and is rebuilt daily', () {
    for (var i = 0; i < 7; i++) {
      final id = NotificationIds.suhoor(i);
      expect(NotificationIds.keepOnReschedule(id), isFalse);
      expect(NotificationIds.isReceivable(id), isFalse);
      expect(id, isNot(anyOf(NotificationIds.focusRunning, NotificationIds.focusDone)));
      expect(id, inInclusiveRange(8000, 8099));
    }
  });
}
