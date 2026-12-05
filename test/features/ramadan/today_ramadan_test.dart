import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/time/hijri_date.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/ramadan/domain/ramadan_day.dart';
import 'package:yawmi/features/ramadan/domain/ramadan_prefs.dart';
import 'package:yawmi/features/ramadan/presentation/ramadan_card.dart';
import 'package:yawmi/features/today/domain/now_suggestion.dart';
import 'package:yawmi/features/today/presentation/today_cubit.dart';

import '../today/domain/fixed_times.dart';
import '../today/today_test_harness.dart';

void main() {
  setUpAll(TodayFixture.registerFallbacks);

  // Thursday 2026-12-10 = a gym day with the default targets. Prayer
  // times are fixed: Fajr 05:00, Asr 15:00, Maghrib 17:00, Isha 18:30.
  TodayCubit cubitFor(TodayFixture f, RamadanPrefs prefs) => TodayCubit(
    days: f.days,
    expenses: f.expenses,
    profile: f.profile,
    areas: f.areas,
    prayers: FixedPrayerTimes(),
    notifications: NoopNotificationScheduler(),
    clock: () => f.now,
    ramadanPrefs: () => prefs,
  );

  DayLog allPrayed(DateTime d) =>
      DayLog.empty('u', d).copyWith(fajr: true, dhuhr: true, asr: true, maghrib: true, isha: true);

  test('without the feature wired: no Hijri, no Ramadan', () async {
    final f = TodayFixture();
    await f.cubit.load();
    expect(f.cubit.state.hijri, isNull);
    expect(f.cubit.state.ramadan, isNull);
    await f.cubit.close();
  });

  test('Hijri date of the shown day follows the offset', () async {
    final f = TodayFixture();
    final c = cubitFor(f, const RamadanPrefs(hijriAdjust: 1));
    await c.load();
    expect(c.state.hijri, HijriDate.fromDate(DateTime(2026, 12, 10), adjustDays: 1));
    expect(c.state.ramadan, isNull); // auto, and it is Jumada II
    await c.close();
  });

  test('Ramadan on: suhoor/iftar from prayer times, gym moves after iftar', () async {
    final f = TodayFixture(now: DateTime(2026, 12, 10, 15, 30))
      ..put(allPrayed(DateTime(2026, 12, 10)));
    final c = cubitFor(f, const RamadanPrefs(mode: RamadanMode.on));
    await c.load();
    final r = c.state.ramadan!;
    expect(r.suhoorEnds, DateTime(2026, 12, 10, 5));
    expect(r.iftar, DateTime(2026, 12, 10, 17));
    expect(r.gymFrom, DateTime(2026, 12, 10, 18, 30));
    // After Asr but before iftar + 90: no gym nudge while fasting.
    expect(c.state.suggestion, isNot(const NowGym()));
    f.now = DateTime(2026, 12, 10, 18, 40);
    c.tick();
    expect(c.state.suggestion, const NowGym());
    await c.close();
  });

  test('same time without Ramadan: the gym nudge comes after Asr', () async {
    final f = TodayFixture(now: DateTime(2026, 12, 10, 15, 30))
      ..put(allPrayed(DateTime(2026, 12, 10)));
    final c = cubitFor(f, const RamadanPrefs(mode: RamadanMode.off));
    await c.load();
    expect(c.state.ramadan, isNull);
    expect(c.state.suggestion, const NowGym());
    await c.close();
  });

  test('toggleTarawih flips the flag and saves the row', () async {
    final f = TodayFixture();
    final c = cubitFor(f, const RamadanPrefs(mode: RamadanMode.on));
    await c.load();
    await c.toggleTarawih();
    expect(c.state.day.tarawih, isTrue);
    final saved = verify(() => f.days.saveDay(captureAny())).captured.last as DayLog;
    expect(saved.tarawih, isTrue);
    expect(saved.isUntouched, isFalse);
    await c.toggleTarawih();
    expect(c.state.day.tarawih, isFalse);
    await c.close();
  });

  testWidgets('RamadanCard shows the times and toggles tarawih', (tester) async {
    var taps = 0;
    final day = RamadanDay(
      dayOfMonth: 13,
      suhoorEnds: DateTime(2027, 2, 20, 4, 58),
      iftar: DateTime(2027, 2, 20, 17, 52),
      gymFrom: DateTime(2027, 2, 20, 19, 22),
      quranTarget: 10,
    );
    await tester.pumpWidget(
      todayApp(
        Scaffold(
          body: RamadanCard(
            day: day,
            quranPages: 3,
            tarawih: false,
            gymDay: true,
            onTarawih: () => taps++,
          ),
        ),
      ),
    );
    expect(find.text('رمضان · اليوم ١٣'), findsOneWidget);
    expect(find.text('٤:٥٨'), findsOneWidget);
    expect(find.text('٥:٥٢'), findsOneWidget);
    expect(find.text('الورد: ٣ من ١٠ صفحات'), findsOneWidget);
    expect(find.textContaining('٧:٢٢'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tile-tarawih')));
    expect(taps, 1);
  });
}
