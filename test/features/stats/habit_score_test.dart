import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/features/stats/domain/habit_score.dart';

void main() {
  const t = true, f = false;

  group('HabitScore.compute ("never miss twice")', () {
    test('nothing finished yet → empty', () {
      expect(HabitScore.compute(const []), HabitStrength.empty);
      // Today not done yet is not a miss.
      expect(HabitScore.compute(const [f]), HabitStrength.empty);
    });

    test('today not done does not count as a miss', () {
      final s = HabitScore.compute(const [t, t, t, f]);
      expect(s.chain, 3);
      expect(s.missedLastDay, isFalse);
      expect(s.trackedDays, 3);
    });

    test('one missed day keeps the chain and warns', () {
      final s = HabitScore.compute(const [t, t, f, t, t, f, f]);
      // Last finished day (yesterday) missed; the lone gap before is forgiven.
      expect(s.missedLastDay, isTrue);
      expect(s.chain, 4);
    });

    test('two missed days in a row break the chain', () {
      expect(HabitScore.compute(const [t, t, t, f, f, t, t]).chain, 2);
    });

    test('score rises with done days and fades slowly, not to zero', () {
      final strong = HabitScore.compute(List.filled(30, t));
      expect(strong.score, greaterThan(95));
      final oneSlip = HabitScore.compute([...List.filled(30, t), f, f]);
      // A single slip costs ~5%, the second miss more, but it never resets.
      expect(oneSlip.score, inInclusiveRange(65, strong.score - 1));
      final slip = HabitScore.compute([...List.filled(30, t), f, t]);
      expect(slip.score, greaterThan(oneSlip.score));
    });

    test('score is monotonic in done days', () {
      final a = HabitScore.compute(const [t, f, t, f, t, t]);
      final b = HabitScore.compute(const [t, t, t, f, t, t]);
      expect(b.score, greaterThan(a.score));
    });
  });

  group('HabitScore.flags', () {
    DayLog day(int d, {int quran = 0}) =>
        DayLog(userId: 'u', date: DateTime(2026, 12, d), quranPages: quran);

    test('starts at the first logged day; gaps and empty rows are misses', () {
      final flags = HabitScore.flags(
        [day(1), day(3, quran: 2), day(5), day(6, quran: 1)],
        today: DateTime(2026, 12, 7),
        done: (d) => d.quranPages > 0,
      );
      // Dec 1 is untouched (not a start); first touched is Dec 3.
      expect(flags, [t, f, f, t, f]);
    });

    test('no logs at all → no flags', () {
      expect(HabitScore.flags(const [], today: DateTime(2026, 12, 7), done: (_) => true), isEmpty);
    });
  });
}
