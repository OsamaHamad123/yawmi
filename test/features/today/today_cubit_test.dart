import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/models/expense.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/core/program/area.dart';
import 'package:yawmi/core/program/areas_repository.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/today/domain/day_repository.dart';
import 'package:yawmi/features/today/domain/english_check.dart';
import 'package:yawmi/features/today/domain/expense_repository.dart';
import 'package:yawmi/features/today/domain/now_suggestion.dart';
import 'package:yawmi/features/today/domain/prayer_status.dart';
import 'package:yawmi/features/today/presentation/today_cubit.dart';
import 'package:yawmi/features/today/presentation/today_state.dart';

import 'domain/fixed_times.dart';

class _MockDays extends Mock implements DayRepository {}

class _MockExpenses extends Mock implements ExpenseRepository {}

class _MockProfile extends Mock implements ProfileRepository {}

class _MockAreas extends Mock implements AreasRepository {}

class _MockNotifications extends Mock implements NotificationScheduler {}

const _uid = 'u1';
final _dec10 = DateTime(2026, 12, 10);
final _dec9 = DateTime(2026, 12, 9);

Expense _expense(String id, {double amount = 50, Currency c = Currency.egp, int minute = 0}) =>
    Expense(
      id: id,
      userId: _uid,
      date: _dec10,
      createdAt: DateTime(2026, 12, 10, 12, minute),
      amount: amount,
      currency: c,
      category: ExpenseCategory.food,
    );

void main() {
  late _MockDays days;
  late _MockExpenses expenses;
  late _MockProfile profile;
  late _MockAreas areas;
  late _MockNotifications notifications;
  late DateTime now;
  late DayLog cachedDay;

  setUpAll(() {
    registerFallbackValue(DayLog.empty(_uid, DateTime(2026)));
    registerFallbackValue(_expense('fallback'));
    registerFallbackValue(DateTime(2026));
  });

  setUp(() {
    days = _MockDays();
    expenses = _MockExpenses();
    profile = _MockProfile();
    areas = _MockAreas();
    notifications = _MockNotifications();
    now = DateTime(2026, 12, 10, 14);
    cachedDay = DayLog.empty(_uid, _dec10).copyWith(fajr: true, quranPages: 2);

    when(() => profile.current())
        .thenReturn(Profile(userId: _uid, programStart: DateTime(2026, 12, 6)));
    when(() => areas.cached()).thenReturn(const []);
    when(() => days.cachedDay(any())).thenAnswer((i) {
      final d = i.positionalArguments.first as DateTime;
      return d == _dec10 ? cachedDay : DayLog.empty(_uid, d);
    });
    when(() => days.fetchDay(any()))
        .thenAnswer((i) async => days.cachedDay(i.positionalArguments.first as DateTime));
    when(() => days.saveDay(any())).thenAnswer((_) async {});
    when(days.migrateLegacyLateMarks).thenAnswer((_) async => 0);
    when(() => expenses.cachedForDate(any())).thenReturn([_expense('e1')]);
    when(() => expenses.fetchForDate(any())).thenAnswer((_) async => [_expense('e1')]);
    when(() => expenses.add(any())).thenAnswer((_) async {});
    when(() => expenses.delete(any())).thenAnswer((_) async {});
    when(() => expenses.restore(any())).thenAnswer((_) async {});
    when(() => notifications.onDayLogged(any())).thenAnswer((_) async {});
  });

  TodayCubit build() => TodayCubit(
    days: days,
    expenses: expenses,
    profile: profile,
    areas: areas,
    prayers: FixedPrayerTimes(),
    notifications: notifications,
    clock: () => now,
  );

  /// A cubit that already went through load() (cache + refresh).
  Future<TodayCubit> loaded() async {
    final cubit = build();
    await cubit.load();
    return cubit;
  }

  group('load', () {
    test('first emit comes from cache synchronously', () {
      final cubit = build();
      // Not awaited on purpose: the cache emit must already be there.
      final pending = cubit.load();
      expect(cubit.state.loaded, isTrue);
      expect(cubit.state.date, _dec10);
      expect(cubit.state.day.fajr, isTrue);
      expect(cubit.state.expenses.single.id, 'e1');
      expect(cubit.state.prayerTimes, isNotNull);
      expect(cubit.state.week, 1);
      expect(cubit.state.phase, 1);
      return pending.whenComplete(cubit.close);
    });

    blocTest<TodayCubit, TodayState>(
      'refreshes from network after the cache emit',
      build: build,
      act: (c) => c.load(),
      expect: () => [
        isA<TodayState>().having((s) => s.loaded, 'loaded', true),
        isA<TodayState>().having((s) => s.refreshing, 'refreshing', true),
        isA<TodayState>().having((s) => s.refreshing, 'refreshing', false),
      ],
      verify: (_) {
        verify(() => days.fetchDay(_dec10)).called(1);
        verify(() => expenses.fetchForDate(_dec10)).called(1);
      },
    );

    test('next prayer is highlighted only on today', () async {
      final cubit = await loaded();
      expect(cubit.state.nextPrayer, isNotNull); // 14:00 → Asr or Dhuhr is next
      await cubit.changeDate(-1);
      expect(cubit.state.date, _dec9);
      expect(cubit.state.nextPrayer, isNull);
      await cubit.close();
    });

    test('focus/english steppers follow area phase (fallback phase 2)', () async {
      var cubit = await loaded();
      expect(cubit.state.showFocus, isFalse);
      expect(cubit.state.showEnglish, isFalse);
      await cubit.close();

      // Week 6 → phase 2: discipline (phase 1) and english (fallback 2) active.
      now = DateTime(2027, 1, 12, 10);
      when(() => areas.cached())
          .thenReturn(const [Area(id: 'discipline', nameAr: 'الانضباط', sort: 4, phaseStart: 1)]);
      cubit = await loaded();
      expect(cubit.state.phase, 2);
      expect(cubit.state.showFocus, isTrue);
      expect(cubit.state.showEnglish, isTrue);
      await cubit.close();
    });
  });

  group('day log', () {
    test('togglePrayer is optimistic and saves + notifies', () async {
      final cubit = await loaded();
      final future = cubit.togglePrayer(Prayer.dhuhr);
      expect(cubit.state.day.dhuhr, isTrue); // before saveDay resolves
      await future;
      final saved = verify(() => days.saveDay(captureAny())).captured.single as DayLog;
      expect(saved.dhuhr, isTrue);
      expect(saved.fajr, isTrue);
      verify(() => notifications.onDayLogged(_dec10)).called(1);
      await cubit.close();
    });

    test('quran pages never go below 0', () async {
      cachedDay = DayLog.empty(_uid, _dec10);
      final cubit = await loaded();
      await cubit.decrementQuran();
      expect(cubit.state.day.quranPages, 0);
      verifyNever(() => days.saveDay(any()));
      await cubit.incrementQuran();
      await cubit.decrementQuran();
      expect(cubit.state.day.quranPages, 0);
      await cubit.close();
    });

    test('english checks toggle, stay normalized, keep minutes untouched', () async {
      cachedDay = cachedDay.copyWith(englishMinutes: 20);
      final cubit = await loaded();
      await cubit.toggleEnglishCheck(EnglishCheck.writing);
      await cubit.toggleEnglishCheck(EnglishCheck.shadowing);
      expect(cubit.state.day.englishChecks, ['shadowing', 'writing']);
      await cubit.setEnglishCheck(EnglishCheck.shadowing, done: true);
      expect(cubit.state.day.englishChecks, ['shadowing', 'writing']);
      await cubit.toggleEnglishCheck(EnglishCheck.writing);
      expect(cubit.state.day.englishChecks, ['shadowing']);
      expect(cubit.state.day.englishMinutes, 20, reason: 'history column is never written');
      await cubit.close();
    });

    test('sleepNow before 05:00 writes sleep_at on the previous date', () async {
      now = DateTime(2026, 12, 10, 2, 30);
      final cubit = build();
      // Before 05:00 the selected date is still the calendar today (Dec 10).
      await cubit.load();
      final target = await cubit.sleepNow();
      expect(target, _dec9);
      final saved = verify(() => days.saveDay(captureAny())).captured.single as DayLog;
      expect(saved.date, _dec9);
      expect(saved.sleepAt, '02:30:00');
      expect(cubit.state.day.sleepAt, isNull); // Dec 10 on screen is untouched
      verify(() => notifications.onDayLogged(_dec9)).called(1);
      await cubit.close();
    });

    test('sleepNow at night writes on the same date and updates the screen', () async {
      now = DateTime(2026, 12, 10, 23, 15);
      final cubit = await loaded();
      final target = await cubit.sleepNow();
      expect(target, _dec10);
      expect(cubit.state.day.sleepAt, '23:15:00');
      await cubit.close();
    });

    test('wakeNow writes on the calendar date', () async {
      now = DateTime(2026, 12, 10, 4, 10);
      final cubit = await loaded();
      final target = await cubit.wakeNow();
      expect(target, _dec10);
      expect(cubit.state.day.wakeAt, '04:10:00');
      await cubit.close();
    });

    test('setSleepAt from the picker edits the shown date', () async {
      final cubit = await loaded();
      await cubit.setSleepAt(23, 5);
      expect(cubit.state.day.sleepAt, '23:05:00');
      await cubit.close();
    });

    test('cannot go into the future', () async {
      final cubit = await loaded();
      await cubit.changeDate(1);
      expect(cubit.state.date, _dec10);
      expect(cubit.state.canGoNext, isFalse);
      await cubit.changeDate(-1);
      expect(cubit.state.canGoNext, isTrue);
      await cubit.close();
    });
  });

  group('expenses', () {
    test('addExpense prepends optimistically and saves', () async {
      final cubit = await loaded();
      final saved = await cubit.addExpense(
        amount: 12.5,
        currency: Currency.usd,
        category: ExpenseCategory.coffee,
        note: '  ',
      );
      expect(saved, isNotNull);
      expect(cubit.state.expenses.first.amount, 12.5);
      expect(cubit.state.expenses.first.note, isNull);
      expect(cubit.state.totals, {Currency.egp: 50, Currency.usd: 12.5});
      final added = verify(() => expenses.add(captureAny())).captured.single as Expense;
      expect(added.date, _dec10);
      expect(added.category, ExpenseCategory.coffee);
      await cubit.close();
    });

    test('addExpense rejects a non-positive amount', () async {
      final cubit = await loaded();
      final saved = await cubit.addExpense(
        amount: 0,
        currency: Currency.egp,
        category: ExpenseCategory.food,
      );
      expect(saved, isNull);
      verifyNever(() => expenses.add(any()));
      await cubit.close();
    });

    test('deleteExpense removes it, restoreExpense brings it back', () async {
      final cubit = await loaded();
      final removed = await cubit.deleteExpense('e1');
      expect(removed?.id, 'e1');
      expect(cubit.state.expenses, isEmpty);
      verify(() => expenses.delete('e1')).called(1);

      await cubit.restoreExpense(removed!);
      expect(cubit.state.expenses.single.id, 'e1');
      verify(() => expenses.restore(removed)).called(1);
      await cubit.close();
    });

    test('deleting an unknown id does nothing', () async {
      final cubit = await loaded();
      expect(await cubit.deleteExpense('nope'), isNull);
      verifyNever(() => expenses.delete(any()));
      await cubit.close();
    });
  });

  group('v2: prayer timing, NowCard, external updates', () {
    test('a tap logs on time, even a catch-up; isCatchUp tells them apart', () async {
      cachedDay = DayLog.empty(_uid, _dec10);
      final cubit = await loaded(); // 14:00: Dhuhr window is 12:00-15:00
      expect(cubit.isCatchUp(Prayer.dhuhr), isFalse);
      expect(cubit.isCatchUp(Prayer.fajr), isTrue); // Fajr's window closed at 12:00
      await cubit.togglePrayer(Prayer.dhuhr);
      expect(cubit.state.statuses[Prayer.dhuhr], PrayerStatus.doneOnTime);
      await cubit.togglePrayer(Prayer.fajr);
      expect(cubit.state.statuses[Prayer.fajr], PrayerStatus.doneOnTime);
      expect(cubit.state.statuses[Prayer.asr], PrayerStatus.upcoming);
      // Unlogging clears the late mark too.
      await cubit.togglePrayer(Prayer.fajr);
      expect(cubit.state.statuses[Prayer.fajr], PrayerStatus.missed);
      await cubit.close();
    });

    test('the prayer sheet can override late / on time', () async {
      cachedDay = DayLog.empty(_uid, _dec10);
      final cubit = await loaded();
      await cubit.setPrayer(Prayer.dhuhr, done: true, late: true);
      expect(cubit.state.statuses[Prayer.dhuhr], PrayerStatus.doneLate);
      await cubit.setPrayer(Prayer.dhuhr, done: true);
      expect(cubit.state.statuses[Prayer.dhuhr], PrayerStatus.doneOnTime);
      await cubit.close();
    });

    test('a late mark is stored in the day row (late_prayers)', () async {
      cachedDay = DayLog.empty(_uid, _dec10);
      final cubit = await loaded();
      await cubit.setPrayer(Prayer.fajr, done: true, late: true); // "كانت متأخرة؟"
      final saved = verify(() => days.saveDay(captureAny())).captured.single as DayLog;
      expect(saved.fajr, isTrue);
      expect(saved.latePrayers, ['fajr']);
      expect(saved.toJson()['late_prayers'], ['fajr']);
      await cubit.close();
    });

    test('unmarking a prayer, or marking it on time, clears its late mark', () async {
      cachedDay = DayLog.empty(
        _uid,
        _dec10,
      ).copyWith(fajr: true, isha: true, latePrayers: ['fajr', 'isha']);
      final cubit = await loaded();
      expect(cubit.state.statuses[Prayer.fajr], PrayerStatus.doneLate);
      await cubit.togglePrayer(Prayer.fajr); // unlog
      expect(cubit.state.day.latePrayers, ['isha']);
      expect(cubit.state.day.fajr, isFalse);
      await cubit.setPrayer(Prayer.isha, done: true);
      expect(cubit.state.day.latePrayers, isEmpty);
      expect(cubit.state.statuses[Prayer.isha], PrayerStatus.doneOnTime);
      await cubit.close();
    });

    test('late marks are read from the cached row on load', () async {
      cachedDay = DayLog.empty(_uid, _dec10).copyWith(fajr: true, latePrayers: ['fajr']);
      final cubit = await loaded();
      expect(cubit.state.statuses[Prayer.fajr], PrayerStatus.doneLate);
      await cubit.close();
    });

    test('load folds legacy late marks, then re-reads the cache', () async {
      cachedDay = DayLog.empty(_uid, _dec10).copyWith(fajr: true);
      when(days.migrateLegacyLateMarks).thenAnswer((_) async {
        cachedDay = cachedDay.copyWith(latePrayers: ['fajr']);
        return 1;
      });
      when(() => days.fetchDay(any())).thenAnswer((_) => Completer<DayLog>().future);
      final cubit = build();
      unawaited(cubit.load());
      expect(cubit.state.statuses[Prayer.fajr], PrayerStatus.doneOnTime);
      await pumpEventQueue();
      verify(days.migrateLegacyLateMarks).called(1);
      expect(cubit.state.statuses[Prayer.fajr], PrayerStatus.doneLate);
      await cubit.close();
    });

    test('a failing legacy migration never blocks the refresh', () async {
      when(days.migrateLegacyLateMarks).thenThrow(StateError('disk'));
      final cubit = await loaded();
      verify(() => days.fetchDay(_dec10)).called(1);
      await cubit.close();
    });

    test('NowCard: 14:00 with Dhuhr unlogged suggests Dhuhr; past days have none', () async {
      cachedDay = DayLog.empty(_uid, _dec10).copyWith(wakeAt: '06:00:00');
      final cubit = await loaded();
      expect(cubit.state.live, isTrue);
      final s = cubit.state.suggestion;
      expect(s, isA<NowPrayer>());
      expect((s! as NowPrayer).window.prayer, Prayer.dhuhr);
      await cubit.changeDate(-1);
      expect(cubit.state.live, isFalse);
      expect(cubit.state.suggestion, isNull);
      expect(cubit.state.sleepWake, SleepWakeSlot.both);
      await cubit.close();
    });

    test('logPrayerNow at 00:30 logs Isha on the previous date', () async {
      now = DateTime(2026, 12, 11, 0, 30);
      final cubit = await loaded(); // cold start: on Dec 11
      final r = await cubit.logPrayerNow();
      expect(r.window.prayer, Prayer.isha);
      expect(r.window.date, _dec10);
      expect(r.alreadyLogged, isFalse);
      final saved = verify(() => days.saveDay(captureAny())).captured.single as DayLog;
      expect(saved.date, _dec10);
      expect(saved.isha, isTrue);
      expect(saved.fajr, isTrue, reason: 'keeps the rest of Dec 10');
      await cubit.close();
    });

    test('logPrayerNow on an already logged prayer does not write', () async {
      cachedDay = DayLog.empty(_uid, _dec10).copyWith(dhuhr: true);
      final cubit = await loaded();
      final r = await cubit.logPrayerNow(Prayer.dhuhr);
      expect(r.alreadyLogged, isTrue);
      verifyNever(() => days.saveDay(any()));
      await cubit.close();
    });

    test('quick logs write on the live date, even with a past day on screen', () async {
      final cubit = await loaded();
      await cubit.changeDate(-1);
      expect(cubit.liveDate, _dec10);
      await cubit.addQuran(1, on: cubit.liveDate);
      final saved = verify(() => days.saveDay(captureAny())).captured.single as DayLog;
      expect(saved.date, _dec10);
      expect(saved.quranPages, 3);
      expect(cubit.state.date, _dec9, reason: 'the screen stays where it was');
      await cubit.close();
    });

    test('an expense on another date does not join the list on screen', () async {
      final cubit = await loaded();
      await cubit.changeDate(-1);
      final before = cubit.state.expenses.length;
      final e = await cubit.addExpense(
        amount: 30,
        currency: Currency.egp,
        category: ExpenseCategory.food,
        on: _dec10,
      );
      expect(e!.date, _dec10);
      expect(cubit.state.expenses.length, before);
      await cubit.close();
    });

    test('a notification "صلّيت ✓" reloads the shown day', () async {
      final updates = StreamController<DateTime>.broadcast();
      addTearDown(updates.close);
      final cubit = TodayCubit(
        days: days,
        expenses: expenses,
        profile: profile,
        areas: areas,
        prayers: FixedPrayerTimes(),
        notifications: notifications,
        clock: () => now,
        dayUpdates: updates.stream,
      );
      await cubit.load();
      expect(cubit.state.day.asr, isFalse);
      cachedDay = cachedDay.copyWith(asr: true); // the handler wrote the cache
      updates.add(_dec10);
      await pumpEventQueue();
      expect(cubit.state.day.asr, isTrue);
      await cubit.close();
    });

    test('tick turns a due prayer into missed when the next adhan comes', () async {
      cachedDay = DayLog.empty(_uid, _dec10);
      final cubit = await loaded();
      expect(cubit.state.statuses[Prayer.dhuhr], PrayerStatus.due);
      now = DateTime(2026, 12, 10, 15, 1);
      cubit.tick();
      expect(cubit.state.statuses[Prayer.dhuhr], PrayerStatus.missed);
      expect(cubit.state.statuses[Prayer.asr], PrayerStatus.due);
      await cubit.close();
    });
  });
}
