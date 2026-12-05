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
      expect(HabitWeek.lastSevenDays(checks, 'a', today), 2);
      expect(HabitWeek.lastSevenDays(checks, 'b', today), 1);
      expect(HabitWeek.lastSevenDays(checks, 'c', today), 0);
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

    test('a habit created later than today has no flags', () {
      final h = habit('a', createdAt: DateTime(2026, 12, 12));
      expect(HabitWeek.flags(h, const [], today), isEmpty);
    });
  });
}
