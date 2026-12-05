import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/core/program/areas_repository.dart';
import 'package:yawmi/core/time/clock.dart';
import 'package:yawmi/core/time/day_clock.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/today/domain/day_repository.dart';
import 'package:yawmi/features/today/domain/expense_repository.dart';
import 'package:yawmi/features/today/presentation/today_cubit.dart';

class _MockDays extends Mock implements DayRepository {}

class _MockExpenses extends Mock implements ExpenseRepository {}

class _MockProfile extends Mock implements ProfileRepository {}

class _MockAreas extends Mock implements AreasRepository {}

class _MockNotifications extends Mock implements NotificationScheduler {}

/// Today must follow the day when the app stays open over night or is
/// resumed the next morning (it used to keep showing and editing yesterday).
void main() {
  late DateTime now;
  late _MockDays days;
  late _MockExpenses expenses;
  late DayClock dayClock;

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    days = _MockDays();
    expenses = _MockExpenses();
    when(() => days.cachedDay(any()))
        .thenAnswer((i) => DayLog.empty('u', i.positionalArguments.first as DateTime));
    when(() => days.fetchDay(any()))
        .thenAnswer((i) async => DayLog.empty('u', i.positionalArguments.first as DateTime));
    when(() => expenses.cachedForDate(any())).thenReturn(const []);
    when(() => expenses.fetchForDate(any())).thenAnswer((_) async => const []);
    dayClock = DayClock(clock: FunctionClock(() => now), listenToLifecycle: false);
    addTearDown(dayClock.dispose);
  });

  TodayCubit build() => TodayCubit(
        days: days,
        expenses: expenses,
        profile: _profile(),
        areas: _areas(),
        prayers: PrayerTimesService(),
        notifications: _MockNotifications(),
        clock: () => now,
        dayClock: dayClock,
      );

  test('open over midnight: stays on last night until 05:00, then moves', () async {
    now = DateTime(2026, 12, 9, 23, 50);
    final cubit = build();
    await cubit.load();
    expect(cubit.state.date, DateTime(2026, 12, 9));

    now = DateTime(2026, 12, 10, 0, 30);
    dayClock.check();
    await pumpEventQueue();
    expect(cubit.state.date, DateTime(2026, 12, 9), reason: '00:30 is still last night');
    expect(cubit.state.today, DateTime(2026, 12, 10), reason: 'but you can go to Dec 10');

    now = DateTime(2026, 12, 10, 5, 1);
    dayClock.check();
    await pumpEventQueue();
    expect(cubit.state.date, DateTime(2026, 12, 10));
    verify(() => days.fetchDay(DateTime(2026, 12, 10))).called(1);
    await cubit.close();
  });

  test('resume the next morning moves to the new day (also via tick)', () async {
    now = DateTime(2026, 12, 9, 22);
    final cubit = build();
    await cubit.load();
    now = DateTime(2026, 12, 10, 8);
    cubit.tick();
    await pumpEventQueue();
    expect(cubit.state.date, DateTime(2026, 12, 10));
    expect(cubit.state.today, DateTime(2026, 12, 10));
    await cubit.close();
  });

  test('a past date the user navigated to is left alone', () async {
    now = DateTime(2026, 12, 9, 14);
    final cubit = build();
    await cubit.load();
    await cubit.changeDate(-2); // Dec 7
    now = DateTime(2026, 12, 10, 8);
    dayClock.check();
    await pumpEventQueue();
    expect(cubit.state.date, DateTime(2026, 12, 7));
    expect(cubit.state.today, DateTime(2026, 12, 10));
    await cubit.close();
  });

  test('cold start at 02:30 still opens on the calendar date', () async {
    now = DateTime(2026, 12, 10, 2, 30);
    final cubit = build();
    await cubit.load();
    now = DateTime(2026, 12, 10, 5, 30);
    dayClock.check();
    await pumpEventQueue();
    expect(cubit.state.date, DateTime(2026, 12, 10));
    await cubit.close();
  });
}

ProfileRepository _profile() {
  final p = _MockProfile();
  when(p.current).thenReturn(Profile(userId: 'u', programStart: DateTime(2026, 12, 6)));
  return p;
}

AreasRepository _areas() {
  final a = _MockAreas();
  when(a.cached).thenReturn(const []);
  return a;
}
