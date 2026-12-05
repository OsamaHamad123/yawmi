import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_item.dart';
import 'package:yawmi/features/week/domain/item_metrics.dart';
import 'package:yawmi/features/week/domain/week_log_stats.dart';
import 'package:yawmi/features/week/domain/weekly_checkin.dart';

final start = DateTime(2026, 12, 6); // Sunday

DayLog day(int offset, {int prayers = 0, int quran = 0, bool gym = false, String? sleepAt}) =>
    DayLog(
      userId: 'u',
      date: DateTime(2026, 12, 6 + offset),
      fajr: prayers >= 1,
      dhuhr: prayers >= 2,
      asr: prayers >= 3,
      maghrib: prayers >= 4,
      isha: prayers >= 5,
      quranPages: quran,
      gym: gym,
      sleepAt: sleepAt,
    );

RoadmapItem item(String area, int period, int sort, String title) => RoadmapItem(
  id: '$area-$period-$sort',
  areaId: area,
  kind: RoadmapKind.week,
  period: period,
  sort: sort,
  title: title,
);

void main() {
  group('WeekLogStats', () {
    test('sums only the elapsed days of the week', () {
      final s = WeekLogStats.of(
        weekStart: start,
        today: DateTime(2026, 12, 8), // Tuesday → 3 days
        logs: [
          day(0, prayers: 5, quran: 2, gym: true, sleepAt: '01:30:00'),
          day(1, prayers: 3, sleepAt: '23:30:00'),
          day(2, prayers: 1, quran: 1),
          day(4, prayers: 5, quran: 9), // future: ignored
          DayLog(userId: 'u', date: DateTime(2026, 12, 5), quranPages: 50), // last week
        ],
      );
      expect(s.daysElapsed, 3);
      expect(s.prayersPossible, 15);
      expect(s.prayersDone, 9);
      expect(s.fajrDays, 3);
      expect(s.quranPages, 3);
      expect(s.quranDays, 2);
      expect(s.gymSessions, 1);
      // 01:30 → 25:30 and 23:30 average to 00:30 (night axis), not noon.
      expect(s.averageBedtime, 24 * 60 + 30);
      expect(s.nightsBy(24 * 60), 1);
    });

    test('never-miss-twice: one gap is fine, two in a row is not', () {
      final once = WeekLogStats.of(
        weekStart: start,
        today: DateTime(2026, 12, 10),
        logs: [day(0, quran: 1), day(2, quran: 1), day(4, quran: 1)],
      );
      expect(once.neverMissedQuranTwice, isTrue);
      final twice = WeekLogStats.of(
        weekStart: start,
        today: DateTime(2026, 12, 10),
        logs: [day(0, quran: 1), day(3, quran: 1)],
      );
      expect(twice.neverMissedQuranTwice, isFalse);
      expect(WeekLogStats.empty.neverMissedQuranTwice, isFalse);
    });

    test('before the week starts nothing has elapsed', () {
      final s = WeekLogStats.of(weekStart: start, today: DateTime(2026, 11, 30), logs: [day(0)]);
      expect(s.daysElapsed, 0);
      expect(s.prayersPossible, 0);
    });
  });

  group('ItemMetrics mapping', () {
    final stats = WeekLogStats.of(
      weekStart: start,
      today: DateTime(2026, 12, 12),
      logs: [
        day(0, prayers: 5, quran: 1, sleepAt: '01:10:00'),
        day(1, prayers: 5, quran: 2, gym: true, sleepAt: '01:20:00'),
        day(2, prayers: 4, sleepAt: '00:50:00'),
      ],
    );

    test('prayers item → prayers logged of 35', () {
      final m = ItemMetrics.of(
        item('religion', 1, 1, 'الصلوات الخمس في الوقت (الحد الأدنى)'),
        stats,
      );
      expect(m, const ItemMetric(ItemMetricKind.prayers, 14, 35));
      expect(m!.ratio, closeTo(0.4, 0.001));
    });

    test('Quran item → pages of the weekly target', () {
      final m = ItemMetrics.of(item('religion', 1, 2, 'قرآن: صفحة واحدة يومياً'), stats);
      expect(m, const ItemMetric(ItemMetricKind.quranPages, 3, 7));
    });

    test('gym item → sessions', () {
      final m = ItemMetrics.of(item('health', 1, 3, 'الجيم "خفيف"'), stats);
      expect(m, const ItemMetric(ItemMetricKind.gym, 1, 1));
      expect(m!.ratio, 1);
    });

    test('sleep item → nights in bed by the target (01:15)', () {
      final m = ItemMetrics.of(item('health', 1, 1, 'نوم الساعة 1:00 + صحيان للفجر'), stats);
      expect(m, const ItemMetric(ItemMetricKind.sleepBy, 2, 5)); // 01:10, 00:50
    });

    test('unmapped items fall back to manual status (null)', () {
      expect(ItemMetrics.of(item('money', 1, 1, 'سجّل كل حاجة'), stats), isNull);
      // Keywords alone don't map: a Quran-ish title at another coordinate.
      expect(ItemMetrics.of(item('religion', 3, 6, 'خشوع 1: فهم الفاتحة والقرآن'), stats), isNull);
    });

    test('a re-seeded item at a known key but a different title is not measured', () {
      expect(ItemMetrics.of(item('religion', 1, 1, 'أذكار بعد الصلاة'), stats), isNull);
    });

    test('forItems keys by item id and skips unmapped ones', () {
      final map = ItemMetrics.forItems([
        item('religion', 1, 1, 'الصلوات الخمس'),
        item('money', 1, 1, 'جرد'),
      ], stats);
      expect(map.keys, ['religion-1-1']);
    });
  });

  group('Arabic counts', () {
    test('one / two / few / many', () {
      expect(ArCount.pages(1), 'صفحة وحدة');
      expect(ArCount.pages(2), 'صفحتين');
      expect(ArCount.pages(3), '٣ صفحات');
      expect(ArCount.pages(10), '١٠ صفحات');
      expect(ArCount.pages(11), '١١ صفحة');
      expect(ArCount.pages(0), '٠ صفحة');
      expect(ArCount.times(2), 'مرتين');
      expect(ArCount.days(103), '١٠٣ أيام');
      expect(ArCount.items.noun(35), 'بند');
      expect(WeekStrings.metricPrayers(28, 35), '٢٨ من ٣٥ صلاة');
      expect(WeekStrings.metricPages(4, 7), '٤ من ٧ صفحات');
    });
  });

  group('Check-in', () {
    test('window: Thursday from 18:00, Friday, Saturday', () {
      expect(CheckinWindow.isOpen(DateTime(2026, 12, 10, 17, 59)), isFalse); // Thu
      expect(CheckinWindow.isOpen(DateTime(2026, 12, 10, 18)), isTrue);
      expect(CheckinWindow.isOpen(DateTime(2026, 12, 11, 8)), isTrue); // Fri
      expect(CheckinWindow.isOpen(DateTime(2026, 12, 12, 23)), isTrue); // Sat
      expect(CheckinWindow.isOpen(DateTime(2026, 12, 13, 12)), isFalse); // Sun
    });

    test('toReview maps answers onto weekly_reviews columns', () {
      final c = WeeklyCheckin(
        weekStart: start,
        stats: WeekLogStats.of(
          weekStart: start,
          today: DateTime(2026, 12, 7),
          logs: [
            day(0, prayers: 5, quran: 3, sleepAt: '01:10:00'),
            day(1, prayers: 4),
          ],
        ),
        itemsDone: 1,
        itemsTotal: 4,
        wins: const [' الفجر صار أسهل ', '', ''],
        obstacleTags: const ['النوم'],
        obstacles: 'سهرت الخميس',
        focus: const ['نوم الساعة 12:15', 'قائمة الاشتراكات'],
      );
      final r = c.toReview('u');
      expect(r.writtenBy, 'user');
      expect(r.weekStart, start);
      expect(r.summary, contains('الصلاة: ٩ من ١٠ بوقتها'));
      expect(r.summary, contains('القرآن: ٣ صفحات · يوم واحد'));
      expect(r.summary, contains('متوسط النوم ١:١٠'));
      expect(r.summary, contains('البنود: ١ من ٤ خلصوا'));
      expect(r.summary, endsWith('اللي عطّلني: النوم، سهرت الخميس'));
      expect(r.wins, 'الفجر صار أسهل');
      expect(r.nextFocus, '• نوم الساعة 12:15\n• قائمة الاشتراكات');
    });

    test('empty answers stay null (no blank lines for Claude to read)', () {
      final r = WeeklyCheckin(
        weekStart: start,
        stats: WeekLogStats.empty,
        itemsDone: 0,
        itemsTotal: 0,
      ).toReview('u');
      expect(r.wins, isNull);
      expect(r.nextFocus, isNull);
      expect(r.summary, isNot(contains('عطّلني')));
    });
  });
}
