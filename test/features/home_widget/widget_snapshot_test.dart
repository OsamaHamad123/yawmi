import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/l10n/home_widget_strings.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/core/utils/dates.dart';
import 'package:yawmi/features/home_widget/data/home_widget_gateway.dart';
import 'package:yawmi/features/home_widget/domain/widget_actions.dart';
import 'package:yawmi/features/home_widget/domain/widget_snapshot.dart';
import 'package:yawmi/features/home_widget/domain/widget_snapshot_builder.dart';
import 'package:yawmi/features/notifications/domain/day_action.dart';
import 'package:yawmi/features/notifications/domain/prayer_action.dart';

/// Fixed times so the tests don't depend on the adhan math. [fajrHour] lets
/// a test move Fajr before / after the 05:00 boundary.
DayPrayerTimes _times(DateTime d, {int fajrHour = 5, int fajrMinute = 10}) =>
    DayPrayerTimes(Dates.dateOnly(d), {
      Prayer.fajr: DateTime(d.year, d.month, d.day, fajrHour, fajrMinute),
      Prayer.dhuhr: DateTime(d.year, d.month, d.day, 11, 50),
      Prayer.asr: DateTime(d.year, d.month, d.day, 14, 36),
      Prayer.maghrib: DateTime(d.year, d.month, d.day, 16, 58),
      Prayer.isha: DateTime(d.year, d.month, d.day, 18, 20),
    });

void main() {
  final sat = DateTime(2026, 12, 5);

  WidgetSnapshot build(DateTime now, {Map<String, DayLog> days = const {}, int fajrHour = 5}) =>
      WidgetSnapshotBuilder.build(
        now: now,
        timesFor: (d) => _times(d, fajrHour: fajrHour),
        dayFor: (d) => days[Dates.key(d)],
      );

  group('WidgetSnapshotBuilder', () {
    test('first frame is today during the day, with logged prayers', () {
      final s = build(
        DateTime(2026, 12, 5, 15),
        days: {
          '2026-12-05': DayLog.empty('u', sat).copyWith(fajr: true, dhuhr: true, quranPages: 3),
        },
      );
      expect(s.signedIn, isTrue);
      expect(s.frames, hasLength(WidgetSnapshotBuilder.days));
      final f = s.frames.first;
      expect(Dates.key(f.date), '2026-12-05');
      expect(f.doneCount, 2);
      expect(f.quranPages, 3);
      // Fajr 05:10 is after the 05:00 boundary → the frame starts at 05:00.
      expect(f.from, DateTime(2026, 12, 5, 5));
      expect(f.until, DateTime(2026, 12, 6, 5));
      expect(Dates.key(s.frames[1].date), '2026-12-06');
      expect(s.frames[1].doneCount, 0);
    });

    test('after midnight the previous day is still current (late Isha)', () {
      final s = build(DateTime(2026, 12, 6, 0, 30));
      expect(Dates.key(s.frames.first.date), '2026-12-05');
    });

    test('a Fajr before 05:00 starts the new day at Fajr', () {
      final s = build(DateTime(2026, 6, 6, 3, 45), fajrHour: 3);
      final f = s.frames.first;
      expect(Dates.key(f.date), '2026-06-06');
      expect(f.from, DateTime(2026, 6, 6, 3, 10));
    });

    test('frames are contiguous', () {
      final s = build(DateTime(2026, 12, 5, 9));
      for (var i = 1; i < s.frames.length; i++) {
        expect(s.frames[i].from, s.frames[i - 1].until);
      }
    });

    test('changeTimes are future, sorted and unique', () {
      final now = DateTime(2026, 12, 5, 12);
      final times = build(now).changeTimes(now);
      expect(times.first, DateTime(2026, 12, 5, 14, 36)); // Asr
      expect(times.every((t) => t.isAfter(now)), isTrue);
      expect(times.toSet(), hasLength(times.length));
      expect([...times]..sort(), times);
    });
  });

  group('WidgetSnapshot JSON', () {
    test('round-trips and carries Arabic display strings', () {
      final s = build(
        DateTime(2026, 12, 5, 15),
        days: {'2026-12-05': DayLog.empty('u', sat).copyWith(asr: true, gym: true, quranPages: 2)},
      );
      final json = jsonDecode(HomeWidgetGateway.encode(s)) as Map<String, Object?>;
      expect(json['v'], WidgetSnapshot.version);
      final frame = (json['frames']! as List).first as Map;
      expect(frame['title'], 'دأب · السبت');
      expect(frame['doneLabel'], '١/٥');
      expect(frame['quranLabel'], '+١ صفحة · ٢');
      expect(frame['gymLabel'], 'جيم ✓');
      final asr = (frame['prayers']! as List)[2] as Map;
      expect(asr['label'], 'العصر');
      expect(asr['time'], '٢:٣٦');
      expect(asr['done'], isTrue);
      expect(WidgetSnapshot.fromJson(json), s);
    });

    test('rejects other versions and garbage', () {
      expect(WidgetSnapshot.fromJson({'v': 999, 'frames': <Object>[]}), isNull);
      expect(WidgetSnapshot.fromJson('nope'), isNull);
    });

    test('signed out has no frames', () {
      final json = const WidgetSnapshot.signedOut().toJson();
      expect(json['signedIn'], isFalse);
      expect(json['frames'], isEmpty);
    });

    test('markPrayer ticks only that day and updates the label', () {
      final s = build(DateTime(2026, 12, 5, 15));
      final marked = s.markPrayer(sat, Prayer.asr);
      expect(marked.frames.first.doneCount, 1);
      expect(marked.frames[1].doneCount, 0);
      expect(marked.frames.first.toJson()['doneLabel'], '١/٥');
      // Unknown day: unchanged.
      expect(s.markPrayer(DateTime(2027), Prayer.asr), s);
    });

    test('background Quran / gym taps redraw only that day', () {
      final s = build(DateTime(2026, 12, 5, 15));
      final out = s.apply(QuranPagesAtLeast(sat, 2)).apply(GymDone(sat));
      final f = out.frames.first;
      expect((f.quranPages, f.gym), (2, true));
      expect(f.toJson()['quranLabel'], HomeWidgetStrings.quranButton(2));
      expect(f.toJson()['gymLabel'], HomeWidgetStrings.gymButton(done: true));
      expect(out.frames[1].quranPages, 0);
      // Unsettled "+1" and lower counts change nothing.
      expect(out.apply(QuranPage(sat)), out);
      expect(out.apply(QuranPagesAtLeast(sat, 1)), out);
    });

    test('all five done shows the check', () {
      var s = build(DateTime(2026, 12, 5, 20));
      for (final p in Prayer.values) {
        s = s.markPrayer(sat, p);
      }
      final f = s.frames.first.toJson();
      expect(f['allDone'], isTrue);
      expect(f['doneLabel'], '٥/٥ ✓');
    });
  });

  group('WidgetActions', () {
    test('prayer URI round-trips', () {
      final mark = PrayerMark(sat, Prayer.maghrib);
      final uri = WidgetActions.prayer(mark);
      expect(uri.toString(), 'daabwidget://prayer?date=2026-12-05&name=maghrib');
      expect(WidgetActions.parsePrayer(uri), mark);
    });

    test('ignores other links', () {
      expect(WidgetActions.parsePrayer(null), isNull);
      expect(WidgetActions.parsePrayer(Uri.parse('daab://log/prayer?name=asr')), isNull);
      expect(WidgetActions.parsePrayer(Uri.parse('daabwidget://prayer?date=x&name=asr')), isNull);
      expect(
        WidgetActions.parsePrayer(Uri.parse('daabwidget://prayer?date=2026-12-05&name=zz')),
        isNull,
      );
    });
  });

  group('HomeWidgetStrings', () {
    test('formats with Arabic-Indic digits', () {
      expect(HomeWidgetStrings.clock(DateTime(2026, 1, 1, 0, 5)), '١٢:٠٥');
      expect(HomeWidgetStrings.clock(DateTime(2026, 1, 1, 13, 7)), '١:٠٧');
      expect(HomeWidgetStrings.quranButton(0), '+١ صفحة');
      expect(HomeWidgetStrings.prayersDone(0, 5), '٠/٥');
      expect(HomeWidgetStrings.title(DateTime.sunday), 'دأب · الأحد');
    });
  });
}
