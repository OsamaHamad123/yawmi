import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/models/expense.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/core/utils/dates.dart';
import 'package:yawmi/features/insights/domain/insights_engine.dart';
import 'package:yawmi/features/stats/domain/sleep_target.dart';

/// Thursday. "Last week" = Jan 7..13, "the week before" = Dec 31..Jan 6.
final today = DateTime(2027, 1, 14);

DateTime ago(int n) => Dates.addDays(today, -n);

DayLog day(
  int daysAgo, {
  bool fajr = false,
  bool dhuhr = true,
  int quran = 0,
  bool gym = false,
  String? sleepAt,
}) => DayLog(
  userId: 'u',
  date: ago(daysAgo),
  fajr: fajr,
  dhuhr: dhuhr,
  quranPages: quran,
  gym: gym,
  sleepAt: sleepAt,
);

Expense food(
  int daysAgo,
  double amount, {
  ExpenseCategory category = ExpenseCategory.food,
  Currency currency = Currency.egp,
  bool work = false,
}) => Expense(
  id: '$daysAgo-$amount-${category.name}',
  userId: 'u',
  date: ago(daysAgo),
  createdAt: DateTime.utc(2027),
  amount: amount,
  currency: currency,
  category: category,
  isWork: work,
);

List<Insight> run(
  List<DayLog> days, {
  List<Expense> expenses = const [],
  PersonalTargets targets = const PersonalTargets(),
  double? rate,
  DateTime? on,
}) => InsightsEngine.compute(
  days: days,
  expenses: expenses,
  today: on ?? today,
  targets: targets,
  rate: rate,
);

Insight? kind(List<Insight> all, InsightKind k) => all.where((i) => i.kind == k).firstOrNull;

void main() {
  test('no data: says nothing (the card shows "log a few more days")', () {
    expect(run(const []), isEmpty);
  });

  group('sleep → Fajr', () {
    test('on-target nights mostly followed by Fajr: encouraging, tone up', () {
      final days = <DayLog>[
        // Nights 2..7 days ago on target; the mornings after are 1..6 days
        // ago, with Fajr on all but one (6 days ago).
        for (var n = 2; n <= 7; n++) day(n, sleepAt: '23:00', fajr: n != 6),
        day(1, fajr: true),
      ];
      final i = kind(run(days), InsightKind.sleepFajr)!;
      expect(i.tone, InsightTone.up);
      expect(i.text, InsightsStrings.sleepFajr(5, 6));
    });

    test('exact counts: 4 of 5 nights', () {
      final days = [
        day(6, sleepAt: '22:30'),
        day(5, sleepAt: '22:30', fajr: true),
        day(4, sleepAt: '22:30', fajr: true),
        day(3, sleepAt: '22:30'),
        day(2, sleepAt: '22:30', fajr: true),
        day(1, fajr: true),
      ];
      expect(kind(run(days), InsightKind.sleepFajr)!.text, InsightsStrings.sleepFajr(4, 5));
    });

    test('silent with fewer than 4 on-target nights, or when it is mostly not true', () {
      final few = [
        day(3, sleepAt: '22:30'),
        day(2, sleepAt: '22:30', fajr: true),
        day(1, fajr: true),
      ];
      expect(kind(run(few), InsightKind.sleepFajr), isNull);
      final mostlyNot = [for (var n = 2; n <= 6; n++) day(n, sleepAt: '22:30'), day(1, fajr: true)];
      expect(kind(run(mostlyNot), InsightKind.sleepFajr), isNull);
    });

    test('late nights do not count as on target', () {
      final days = [
        for (var n = 2; n <= 7; n++) day(n, sleepAt: '01:30', fajr: true),
        day(1, fajr: true),
      ];
      expect(kind(run(days), InsightKind.sleepFajr), isNull);
      final lateTarget = run(days, targets: const PersonalTargets(sleep: SleepTarget(90)));
      expect(kind(lateTarget, InsightKind.sleepFajr), isNotNull);
    });

    test("today's Fajr not logged yet is not counted as missed", () {
      final days = [
        day(5, sleepAt: '22:30'),
        day(4, sleepAt: '22:30', fajr: true),
        day(3, sleepAt: '22:30', fajr: true),
        day(2, sleepAt: '22:30', fajr: true),
        day(1, sleepAt: '22:30', fajr: true),
        day(0), // today, Fajr not logged (yet)
      ];
      expect(kind(run(days), InsightKind.sleepFajr)!.text, InsightsStrings.sleepFajr(4, 4));
    });
  });

  group('Fajr trend', () {
    List<DayLog> weeks(int recentFajr, int beforeFajr) => [
      for (var n = 1; n <= 7; n++) day(n, fajr: n <= recentFajr),
      for (var n = 8; n <= 14; n++) day(n, fajr: n - 7 <= beforeFajr),
    ];

    test('up by 2+', () {
      final i = kind(run(weeks(5, 2)), InsightKind.fajrTrend)!;
      expect(i.text, InsightsStrings.fajrUp(5));
      expect(i.tone, InsightTone.up);
    });

    test('down by 2+: muted, states both numbers', () {
      final i = kind(run(weeks(2, 5)), InsightKind.fajrTrend)!;
      expect(i.text, InsightsStrings.fajrDown(2, 5));
      expect(i.tone, InsightTone.down);
    });

    test('a change of 1 is noise', () {
      expect(kind(run(weeks(4, 3)), InsightKind.fajrTrend), isNull);
    });

    test('needs 4 logged days in each week', () {
      final sparse = [for (var n = 1; n <= 7; n++) day(n, fajr: true), day(8), day(9), day(10)];
      expect(kind(run(sparse), InsightKind.fajrTrend), isNull);
    });
  });

  group('Quran pace', () {
    List<DayLog> weeks(int recentPerDay, int beforePerDay) => [
      for (var n = 1; n <= 7; n++) day(n, quran: recentPerDay),
      for (var n = 8; n <= 14; n++) day(n, quran: beforePerDay),
    ];

    test('more pages than the week before', () {
      final i = kind(run(weeks(3, 2)), InsightKind.quranPace)!;
      expect(i.text, InsightsStrings.quranUp(21, 7));
      expect(i.tone, InsightTone.up);
    });

    test('fewer pages: muted, no judgement', () {
      final i = kind(run(weeks(1, 3)), InsightKind.quranPace)!;
      expect(i.text, InsightsStrings.quranDown(7, 21));
      expect(i.tone, InsightTone.down);
    });

    test('small changes are noise (absolute and relative)', () {
      // 21 vs 20: below 3 pages.
      final small = [
        for (var n = 1; n <= 7; n++) day(n, quran: 3),
        for (var n = 8; n <= 14; n++) day(n, quran: n == 8 ? 2 : 3),
      ];
      expect(kind(run(small), InsightKind.quranPace), isNull);
      // 74 vs 70: 4 pages but under 20%.
      final relative = [
        for (var n = 1; n <= 7; n++) day(n, quran: n <= 4 ? 11 : 10),
        for (var n = 8; n <= 14; n++) day(n, quran: 10),
      ];
      expect(kind(run(relative), InsightKind.quranPace), isNull);
    });
  });

  test('Quran streak of 3+ days (today not read yet does not break it)', () {
    final days = [day(3, quran: 2), day(2, quran: 1), day(1, quran: 4), day(0)];
    final i = kind(run(days), InsightKind.quranStreak)!;
    expect(i.text, InsightsStrings.quranStreak(3));
    expect(kind(run([day(2, quran: 2), day(1, quran: 1)]), InsightKind.quranStreak), isNull);
  });

  group('eating out', () {
    List<Expense> spend(double recent, double before) => [
      for (var n = 1; n <= 3; n++) food(n, recent / 3),
      for (var n = 8; n <= 10; n++) food(n, before / 3),
    ];

    test('up 30%: a neutral fact, not a red flag', () {
      final i = kind(run(const [], expenses: spend(390, 300)), InsightKind.eatingOut)!;
      expect(i.text, InsightsStrings.eatingOutUp(30));
      expect(i.tone, InsightTone.neutral);
    });

    test('down 25%: good news', () {
      final i = kind(run(const [], expenses: spend(300, 400)), InsightKind.eatingOut)!;
      expect(i.text, InsightsStrings.eatingOutDown(25));
      expect(i.tone, InsightTone.up);
    });

    test('other categories and work expenses do not count, but log the day', () {
      final e = [
        food(1, 100),
        food(2, 0.01, category: ExpenseCategory.coffee),
        food(3, 900, work: true),
        for (var n = 8; n <= 10; n++) food(n, 100),
      ];
      // 100 vs 300 → down 67%.
      expect(
        kind(run(const [], expenses: e), InsightKind.eatingOut)!.text,
        InsightsStrings.eatingOutDown(67),
      );
    });

    test('silent: too few money days, tiny base, small change, USD without rate', () {
      expect(
        kind(
          run(const [], expenses: [food(1, 500), for (var n = 8; n <= 10; n++) food(n, 100)]),
          InsightKind.eatingOut,
        ),
        isNull,
      );
      expect(kind(run(const [], expenses: spend(60, 30)), InsightKind.eatingOut), isNull);
      expect(kind(run(const [], expenses: spend(330, 300)), InsightKind.eatingOut), isNull);
      final usd = [...spend(300, 300), food(2, 10, currency: Currency.usd)];
      expect(kind(run(const [], expenses: usd), InsightKind.eatingOut), isNull);
      // With a rate the USD meal is converted: 300 + 10*50 = 800 vs 300.
      expect(
        kind(run(const [], expenses: usd, rate: 50), InsightKind.eatingOut)!.text,
        InsightsStrings.eatingOutUp(167),
      );
    });
  });

  group('gym vs the weekly target', () {
    // Today is Thursday Jan 14: the week started Sunday Jan 10 (4 days ago).
    test('target reached', () {
      final days = [day(4, gym: true), day(2, gym: true), day(1, gym: true)];
      final i = kind(run(days), InsightKind.gymTarget)!;
      expect(i.text, InsightsStrings.gymDone(3, 3));
      expect(i.tone, InsightTone.up);
    });

    test('behind but reachable: how many left and days left (today included)', () {
      final days = [day(4, gym: true), day(3), day(2)];
      final i = kind(run(days), InsightKind.gymTarget)!;
      expect(i.text, InsightsStrings.gymLeft(2, 3)); // Thu, Fri, Sat
      expect(i.tone, InsightTone.neutral);
    });

    test('silent when out of reach, early in the week, or barely logged', () {
      // Saturday with 0 of 3: can't be reached anymore.
      final sat = DateTime(2027, 1, 16);
      final logs = [
        for (var n = 0; n < 7; n++) DayLog(userId: 'u', date: Dates.addDays(sat, -n), dhuhr: true),
      ];
      expect(kind(run(logs, on: sat), InsightKind.gymTarget), isNull);
      // Monday.
      final mon = DateTime(2027, 1, 11);
      expect(
        kind(run([DayLog(userId: 'u', date: mon, dhuhr: true)], on: mon), InsightKind.gymTarget),
        isNull,
      );
      // Only one logged day this week.
      expect(kind(run([day(1)]), InsightKind.gymTarget), isNull);
      // No gym target at all.
      expect(
        kind(
          run([
            day(4, gym: true),
            day(2),
            day(1),
          ], targets: const PersonalTargets(gymDaysPerWeek: 0)),
          InsightKind.gymTarget,
        ),
        isNull,
      );
    });
  });

  test('at most 3, in priority order', () {
    final days = [
      for (var n = 1; n <= 7; n++) day(n, fajr: true, quran: 3, sleepAt: '22:30', gym: n <= 3),
      for (var n = 8; n <= 14; n++) day(n, quran: 1, sleepAt: '22:30'),
      day(0),
    ];
    final all = run(
      days,
      expenses: [
        for (var n = 1; n <= 3; n++) food(n, 200),
        for (var n = 8; n <= 10; n++) food(n, 100),
      ],
    );
    expect(all, hasLength(InsightsEngine.maxInsights));
    expect(all.map((i) => i.kind), [
      InsightKind.sleepFajr,
      InsightKind.fajrTrend,
      InsightKind.quranPace,
    ]);
  });
}
