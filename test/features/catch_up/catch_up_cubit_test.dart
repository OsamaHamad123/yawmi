import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/features/catch_up/domain/catch_up_plan.dart';
import 'package:yawmi/features/catch_up/presentation/catch_up_cubit.dart';

import '../today/today_test_harness.dart';

void main() {
  setUpAll(TodayFixture.registerFallbacks);

  // Thursday 21:30 (a default gym day). Fixed times: Isha 18:30.
  final dec10 = DateTime(2026, 12, 10);
  late TodayFixture f;

  setUp(() async {
    f = TodayFixture(now: DateTime(2026, 12, 10, 21, 30));
    f.put(DayLog.empty('u', dec10).copyWith(fajr: true, dhuhr: true, asr: true, mainTask: 'CV'));
    // Recent mornings: usual wake 06:30, usual Quran 3 pages.
    for (var i = 1; i <= 3; i++) {
      f.put(
        DayLog.empty('u', DateTime(2026, 12, 10 - i)).copyWith(wakeAt: '06:30:00', quranPages: 3),
      );
    }
    await f.cubit.load();
  });

  test('pending = what is still unlogged on the logical day', () {
    expect(pendingCatchUp(f.cubit), const [
      CatchUpPrayer(Prayer.maghrib),
      CatchUpPrayer(Prayer.isha),
      CatchUpQuran(3),
      CatchUpGym(),
      CatchUpWake(390),
      CatchUpMainTask('CV'),
    ]);
  });

  test('answers write through the Today cubit; back undoes the last one', () async {
    final c = CatchUpCubit(f.cubit);
    await c.answer(CatchUpChoice.late); // Maghrib, late
    await c.answer(CatchUpChoice.no); // Isha missed: nothing written
    await c.answer(CatchUpChoice.yes); // Quran +3
    await c.answer(CatchUpChoice.yes); // gym
    await c.answer(CatchUpChoice.yes); // wake 06:30
    var day = f.cubit.dayOn(dec10);
    expect(day.maghrib, isTrue);
    expect(day.latePrayers, contains('maghrib'));
    expect(day.isha, isFalse);
    expect(day.quranPages, 3);
    expect(day.gym, isTrue);
    expect(day.wakeAt, '06:30:00');
    expect(c.state.saved, 4);

    await c.back();
    expect(f.cubit.dayOn(dec10).wakeAt, isNull);
    expect(c.state.current, const CatchUpWake(390));

    await c.answerWake(7, 10);
    await c.answer(CatchUpChoice.yes); // main task done
    day = f.cubit.dayOn(dec10);
    expect(day.wakeAt, '07:10:00');
    expect(day.mainTaskDone, isTrue);
    expect(c.state.done, isTrue);
    await c.close();
  });

  test('a logged day has nothing to catch up', () async {
    f.put(
      DayLog.empty('u', dec10).copyWith(
        fajr: true,
        dhuhr: true,
        asr: true,
        maghrib: true,
        isha: true,
        quranPages: 2,
        gym: true,
        wakeAt: '06:00:00',
      ),
    );
    await f.cubit.refresh();
    expect(pendingCatchUp(f.cubit), isEmpty);
  });
}
