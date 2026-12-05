import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/features/milestones/domain/milestone_detector.dart';

DayLog day(DateTime d, {bool fajr = false, bool all = false, int quran = 0, bool gym = false}) =>
    DayLog(
      userId: 'u',
      date: d,
      fajr: fajr || all,
      dhuhr: all,
      asr: all,
      maghrib: all,
      isha: all,
      quranPages: quran,
      gym: gym,
    );

DateTime d(int day) => DateTime(2026, 12, day);

List<ReachedMilestone> detect(
  List<DayLog> days, {
  List<DateTime> expenses = const [],
  DateTime? today,
  int gymTarget = 3,
}) => MilestoneDetector.detect(
  days: days,
  expenseDates: expenses,
  today: today ?? DateTime(2027, 2),
  gymTarget: gymTarget,
);

void main() {
  test('nothing logged, nothing reached', () {
    expect(detect(const []), isEmpty);
  });

  group('7-day chains', () {
    test('first full Fajr week is reached on its 7th day', () {
      final r = detect([for (var i = 1; i <= 7; i++) day(d(i), fajr: true)]);
      expect(r, [ReachedMilestone(MilestoneId.fajrWeek, d(7))]);
    });

    test('a missing day (no row) or a missed Fajr resets the chain', () {
      final gap = detect([
        for (var i = 1; i <= 7; i++)
          if (i != 4) day(d(i), fajr: true),
      ]);
      expect(gap, isEmpty);
      final missed = detect([for (var i = 1; i <= 7; i++) day(d(i), fajr: i != 3)]);
      expect(missed, isEmpty);
    });

    test('all five prayers also count as Fajr; first chain wins', () {
      final r = detect([for (var i = 1; i <= 9; i++) day(d(i), all: true)]);
      expect(r.map((m) => (m.id, m.reachedOn)), [
        (MilestoneId.fajrWeek, d(7)),
        (MilestoneId.prayersWeek, d(7)),
      ]);
    });

    test('7 gym days in a row', () {
      final r = detect([for (var i = 6; i <= 12; i++) day(d(i), gym: true)], gymTarget: 0);
      expect(r, [ReachedMilestone(MilestoneId.gymChain7, d(12))]);
    });
  });

  test('30 days with Quran, not necessarily in a row', () {
    final days = [
      for (var i = 0; i < 40; i++) day(DateTime(2026, 12, 1 + i), quran: i.isEven ? 2 : 0),
    ];
    // Even offsets: the 30th Quran day is offset 58, beyond the data.
    expect(detect(days).where((m) => m.id == MilestoneId.quran30), isEmpty);
    final every = [for (var i = 0; i < 30; i++) day(DateTime(2026, 12, 1 + i), quran: 1)];
    expect(
      detect(every).where((m) => m.id == MilestoneId.quran30).single.reachedOn,
      DateTime(2026, 12, 30),
    );
    // 30 touched days also give "30 days logged".
    expect(detect(every).map((m) => m.id), contains(MilestoneId.logged30));
  });

  test('gym week: the target within one Sunday-based week', () {
    // Dec 6 2026 is a Sunday. Sat 12 + Sun 13 are in different weeks.
    final split = detect([day(d(11), gym: true), day(d(12), gym: true), day(d(13), gym: true)]);
    expect(split.where((m) => m.id == MilestoneId.gymWeek), isEmpty);
    final r = detect([day(d(6), gym: true), day(d(8), gym: true), day(d(10), gym: true)]);
    expect(r, [ReachedMilestone(MilestoneId.gymWeek, d(10))]);
    // A smaller personal target is respected.
    final two = detect([day(d(6), gym: true), day(d(8), gym: true)], gymTarget: 2);
    expect(two.single.id, MilestoneId.gymWeek);
  });

  group('money month', () {
    List<DateTime> spread(int month, int days) => [
      for (var i = 1; i <= days; i++) DateTime(2026, month, i),
      DateTime(2026, month), // duplicates don't count twice
    ];

    test('a finished month with expenses on 20+ days', () {
      final r = detect(const [], expenses: spread(11, 20), today: d(1));
      expect(r, [ReachedMilestone(MilestoneId.moneyMonth, DateTime(2026, 11, 30))]);
    });

    test('19 days is not yet a full month; the current month never counts', () {
      expect(detect(const [], expenses: spread(11, 19), today: d(1)), isEmpty);
      expect(detect(const [], expenses: spread(12, 25), today: d(30)), isEmpty);
    });
  });

  test('days after today are ignored; results are oldest first', () {
    final r = detect(
      [
        for (var i = 1; i <= 7; i++) day(d(i), fajr: true),
        for (var i = 8; i <= 14; i++) day(d(i), gym: true),
      ],
      today: d(10),
    );
    expect(r.map((m) => m.id), [MilestoneId.fajrWeek, MilestoneId.gymWeek]);
  });
}
