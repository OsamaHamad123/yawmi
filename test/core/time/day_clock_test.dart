import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/time/clock.dart';
import 'package:yawmi/core/time/day_clock.dart';
import 'package:yawmi/core/time/local_date.dart';

void main() {
  test('emits when the calendar day and then the logical day change', () async {
    var now = DateTime(2026, 12, 9, 23, 50);
    final dc = DayClock(clock: FunctionClock(() => now), listenToLifecycle: false);
    addTearDown(dc.dispose);
    final events = <DayInfo>[];
    dc.changes.listen(events.add);

    now = DateTime(2026, 12, 10, 0, 1);
    dc.check();
    await pumpEventQueue();
    expect(events.single.calendar, LocalDate(2026, 12, 10));
    expect(events.single.logical, LocalDate(2026, 12, 9));

    now = DateTime(2026, 12, 10, 5, 1);
    dc.check();
    now = DateTime(2026, 12, 10, 17);
    dc.check(); // same day: nothing
    await pumpEventQueue();
    expect(events, hasLength(2));
    expect(events.last.logical, LocalDate(2026, 12, 10));
  });

  test('check() after a long sleep emits once with the latest day', () async {
    var now = DateTime(2026, 12, 9, 14);
    final dc = DayClock(clock: FunctionClock(() => now), listenToLifecycle: false);
    addTearDown(dc.dispose);
    final events = <DayInfo>[];
    dc.changes.listen(events.add);
    // The phone slept two days; timers did not fire.
    now = DateTime(2026, 12, 11, 9);
    dc.check();
    dc.check();
    await pumpEventQueue();
    expect(events.single, DayInfo.at(now));
  });

  group('nextEdge (when the timer fires)', () {
    test('before 05:00 → 05:00 today', () {
      expect(DayClock.nextEdge(DateTime(2026, 12, 10, 1), 5), DateTime(2026, 12, 10, 5));
    });

    test('after 05:00 → next midnight', () {
      expect(DayClock.nextEdge(DateTime(2026, 12, 10, 5), 5), DateTime(2026, 12, 11));
      expect(DayClock.nextEdge(DateTime(2026, 12, 10, 23, 59), 5), DateTime(2026, 12, 11));
    });

    test('month and year ends', () {
      expect(DayClock.nextEdge(DateTime(2026, 12, 31, 22), 5), DateTime(2027));
      expect(DayClock.nextEdge(DateTime(2027, 2, 28, 12), 5), DateTime(2027, 3));
    });
  });
}
