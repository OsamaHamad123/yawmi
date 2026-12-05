import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/features/weekly_log/domain/area_counter_config.dart';
import 'package:yawmi/features/weekly_log/domain/body_trend.dart';
import 'package:yawmi/features/weekly_log/domain/checkin_extras.dart';
import 'package:yawmi/features/weekly_log/domain/weekly_log_models.dart';

void main() {
  group('AreaCounters', () {
    test('every area has 2-5 counters with unique keys', () {
      for (final e in AreaCounters.byArea.entries) {
        expect(e.value.length, inInclusiveRange(2, 5), reason: e.key);
        expect(e.value.map((c) => c.key).toSet(), hasLength(e.value.length), reason: e.key);
      }
      // Auto-computed areas ask nothing.
      expect(AreaCounters.of('health'), isEmpty);
      expect(AreaCounters.of('religion'), isEmpty);
    });

    test('parse accepts Arabic-Indic digits and rejects nonsense', () {
      final offers = AreaCounters.find('business', 'offers')!;
      final money = AreaCounters.find('business', 'collected_usd')!;
      final days = AreaCounters.find('english', 'routine_days')!;
      final scale = AreaCounters.find('english', 'confidence')!;
      expect(AreaCounters.parse(offers, '٣'), 3);
      expect(AreaCounters.parse(offers, ' 12 '), 12);
      expect(AreaCounters.parse(offers, ''), isNull);
      expect(AreaCounters.parse(offers, '2.5'), isNull); // a count is whole
      expect(AreaCounters.parse(offers, '-1'), isNull);
      expect(AreaCounters.parse(money, '١٢٠٫٥'), 120.5);
      expect(AreaCounters.parse(money, '99,25'), 99.3);
      expect(AreaCounters.parse(money, '100.0'), 100);
      expect(AreaCounters.parse(days, '8'), isNull);
      expect(AreaCounters.parse(days, '0'), 0);
      expect(AreaCounters.parse(scale, '0'), isNull);
      expect(AreaCounters.parse(scale, '۷'), 7); // Persian keyboard
    });
  });

  group('BodySchedule', () {
    test('the first Friday of a month is a body week, filed under its month', () {
      // Week of Sun 27 Dec 2026: Friday 1 Jan 2027.
      final w = DateTime(2026, 12, 27);
      expect(BodySchedule.isBodyWeek(w), isTrue);
      expect(BodySchedule.monthOf(w), DateTime(2027));
      // Week of Sun 6 Dec: Friday 11 Dec, not the first.
      expect(BodySchedule.isBodyWeek(DateTime(2026, 12, 6)), isFalse);
      // Friday 7th still counts.
      expect(BodySchedule.isBodyWeek(DateTime(2027, 5, 2)), isTrue);
    });
  });

  group('BodyTrend', () {
    test('latest, delta and a short series per metric, skipping blanks', () {
      final t = BodyTrend.of([
        BodyCheckin(userId: 'u', month: DateTime(2027, 2), weightKg: 81.1, energy: 6),
        BodyCheckin(userId: 'u', month: DateTime(2027), weightKg: 82.4, waistCm: 94),
        BodyCheckin(userId: 'u', month: DateTime(2027, 3), energy: 8),
      ]);
      expect(t.weight!.latest, 81.1);
      expect(t.weight!.delta, -1.3);
      expect(t.weight!.series, [82.4, 81.1]);
      expect(t.waist!.delta, isNull); // only one reading
      expect(t.energy!.latest, 8);
      expect(t.energy!.delta, 2);
      expect(BodyTrend.of(const []).isEmpty, isTrue);
    });

    test('series keeps the last 6 readings', () {
      final t = BodyTrend.of([
        for (var m = 1; m <= 9; m++)
          BodyCheckin(userId: 'u', month: DateTime(2027, m), weightKg: 80.0 + m),
      ]);
      expect(t.weight!.series, [84, 85, 86, 87, 88, 89]);
    });
  });

  group('CheckinExtras', () {
    test('an untouched area makes no row; a cleared one is still saved', () {
      const x = CheckinExtras();
      final week = DateTime(2026, 12, 6);
      expect(
        x.entryFor(userId: 'u', weekStart: week, areaId: 'business', existed: false),
        isNull,
      );
      final cleared = x.withCounter('business', 'offers', 3).withCounter('business', 'offers', null);
      final e = cleared.entryFor(userId: 'u', weekStart: week, areaId: 'business', existed: true);
      expect(e!.counts, isEmpty);
      expect(e.note, isNull);
    });

    test('fromSaved round-trips counters, notes and body', () {
      final x = CheckinExtras.fromSaved(
        counters: [
          AreaCounterEntry(
            userId: 'u',
            weekStart: DateTime(2026, 12, 6),
            areaId: 'content',
            counts: const {'videos': 1},
            note: 'هوك',
          ),
        ],
        body: BodyCheckin(userId: 'u', month: DateTime(2027), energy: 6),
      );
      expect(x.counter('content', 'videos'), 1);
      expect(x.notes['content'], 'هوك');
      expect(x.energy, 6);
      expect(x.hasBody, isTrue);
      expect(x.hasCountersFor(['content']), isTrue);
      expect(x.hasCountersFor(['business']), isFalse);
    });
  });
}
