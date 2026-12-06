import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/features/habits/domain/custom_habit.dart';
import 'package:yawmi/features/habits/domain/habit_week.dart';

import 'habits_test_fakes.dart';

void main() {
  final today = DateTime(2026, 12, 10);

  group('CustomHabit.cleanTitle', () {
    test('trims and squeezes spaces', () {
      expect(CustomHabit.cleanTitle('  أذكار   الصباح '), 'أذكار الصباح');
    });

    test('refuses empty and over 40 characters', () {
      expect(CustomHabit.cleanTitle('   '), isNull);
      expect(CustomHabit.cleanTitle('a' * 40), 'a' * 40);
      expect(CustomHabit.cleanTitle('a' * 41), isNull);
    });
  });

  group('HabitWeek.lastSevenDays', () {
    test('counts only this habit, only the 7 days ending today', () {
      final checks = [
        check('a', DateTime(2026, 12, 10)),
        check('a', DateTime(2026, 12, 4)), // first of the 7
        check('a', DateTime(2026, 12, 3)), // 8 days ago: out
        check('b', DateTime(2026, 12, 9)),
      ];
      expect(HabitWeek.lastSeven(habit('a'), checks, today), (done: 2, due: 7));
      expect(HabitWeek.lastSeven(habit('b'), checks, today), (done: 1, due: 7));
      expect(HabitWeek.lastSeven(habit('c'), checks, today), (done: 0, due: 7));
    });

    test('only due days count (Friday al-Kahf: 1 of 1)', () {
      // 2026-12-10 is a Thursday; the 7 days hold one Friday (Dec 4).
      final kahf = habit('k', weekdays: CustomHabit.weekdayBit(DateTime(2026, 12, 4)));
      expect(kahf.weekdays, 32);
      final checks = [check('k', DateTime(2026, 12, 4))];
      expect(HabitWeek.lastSeven(kahf, checks, today), (done: 1, due: 1));
    });

    test('a count habit is done only at its target', () {
      final pages = habit('p', target: 10);
      final checks = [
        check('p', DateTime(2026, 12, 10), count: 4),
        check('p', DateTime(2026, 12, 9), count: 10),
        check('p', DateTime(2026, 12, 8)), // row from before the count column
      ];
      expect(HabitWeek.lastSeven(pages, checks, today), (done: 2, due: 7));
      expect(pages.isDone(checks.first), isFalse);
      expect(pages.isDone(null), isFalse);
    });
  });

  group('CustomHabit schedule', () {
    test('weekday bits follow Postgres dow (Sunday = 1)', () {
      expect(CustomHabit.weekdayBit(DateTime(2026, 12, 6)), 1); // Sunday
      expect(CustomHabit.weekdayBit(DateTime(2026, 12, 12)), 64); // Saturday
      final fridays = habit('f', weekdays: 32);
      expect(fridays.dueOn(DateTime(2026, 12, 11)), isTrue);
      expect(fridays.dueOn(DateTime(2026, 12, 10)), isFalse);
      expect(habit('x').hasSchedule, isFalse);
      expect(fridays.hasSchedule, isTrue);
    });

    test('old cached rows (no weekdays/target keys) mean every day, yes/no', () {
      final json = habit('a').toJson()
        ..remove('weekdays')
        ..remove('target');
      final h = CustomHabit.fromJson(json);
      expect(h.weekdays, CustomHabit.everyDay);
      expect(h.target, isNull);
    });
  });

  group('HabitWeek.flags / strength', () {
    test('start at creation day; today counts only when done', () {
      final h = habit('a', createdAt: DateTime(2026, 12, 8, 9));
      final checks = [check('a', DateTime(2026, 12, 8)), check('a', DateTime(2026, 12, 9))];
      expect(HabitWeek.flags(h, checks, today), [true, true, false]);
      final s = HabitWeek.strength(h, checks, today);
      expect(s.chain, 2);
      expect(s.missedLastDay, isFalse);
      expect(s.trackedDays, 2); // today not finished yet
    });

    test('an older check (restore) moves the start back', () {
      final h = habit('a', createdAt: DateTime(2026, 12, 10));
      final flags = HabitWeek.flags(h, [check('a', DateTime(2026, 12, 7))], today);
      expect(flags, [true, false, false, false]);
    });

    test('off days are skipped: neither done nor missed', () {
      // Fridays only, created Sunday Nov 29; today Thursday Dec 10.
      final h = habit('k', weekdays: 32, createdAt: DateTime(2026, 11, 29));
      final checks = [check('k', DateTime(2026, 12, 4))];
      expect(HabitWeek.flags(h, checks, today), [true]); // only Dec 4 is due
      final s = HabitWeek.strength(h, checks, today);
      expect(s.chain, 1);
      expect(s.missedLastDay, isFalse);
      expect(s.trackedDays, 1);
    });

    test('a missed due day still shows on an off day', () {
      final h = habit('k', weekdays: 32, createdAt: DateTime(2026, 11, 29));
      final s = HabitWeek.strength(h, const [], today);
      expect(s.missedLastDay, isTrue);
      expect(s.trackedDays, 1);
    });

    test('a habit created later than today has no flags', () {
      final h = habit('a', createdAt: DateTime(2026, 12, 12));
      expect(HabitWeek.flags(h, const [], today), isEmpty);
    });
  });
}
