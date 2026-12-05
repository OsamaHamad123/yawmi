import '../../../core/models/day_log.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/utils/dates.dart';
import 'widget_snapshot.dart';

/// Builds the widget payload from plain inputs (pure, unit-tested).
abstract final class WidgetSnapshotBuilder {
  /// Days of content written ahead, so the widget stays right for a week
  /// without the app being opened.
  static const days = 7;

  /// [timesFor] gives a date's prayer times (user's city), [dayFor] its log
  /// (null = nothing logged). Frames start with the one that contains [now].
  static WidgetSnapshot build({
    required DateTime now,
    required DayPrayerTimes Function(DateTime date) timesFor,
    required DayLog? Function(DateTime date) dayFor,
  }) {
    // Start a day early: between midnight and Fajr the previous day's frame
    // is still the current one.
    var date = Dates.addDays(Dates.logicalDate(now), -1);
    var times = timesFor(date);
    final frames = <WidgetFrame>[];
    while (frames.length < days) {
      final next = Dates.addDays(date, 1);
      final nextTimes = timesFor(next);
      final until = frameStart(next, nextTimes);
      if (until.isAfter(now)) {
        frames.add(_frame(date, times, frameStart(date, times), until, dayFor(date)));
      }
      date = next;
      times = nextTimes;
    }
    return WidgetSnapshot(signedIn: true, frames: frames);
  }

  /// A day's frame starts at its Fajr or at the 05:00 logical-day boundary,
  /// whichever comes first.
  static DateTime frameStart(DateTime date, DayPrayerTimes times) {
    final boundary = DateTime(date.year, date.month, date.day, Dates.logicalDayStartHour);
    final fajr = times[Prayer.fajr];
    return fajr.isBefore(boundary) ? fajr : boundary;
  }

  static WidgetFrame _frame(
    DateTime date,
    DayPrayerTimes times,
    DateTime from,
    DateTime until,
    DayLog? day,
  ) =>
      WidgetFrame(
        date: date,
        from: from,
        until: until,
        prayers: [
          for (final p in Prayer.values)
            WidgetPrayer(prayer: p, at: times[p], done: day != null && _logged(day, p)),
        ],
        quranPages: day?.quranPages ?? 0,
        gym: day?.gym ?? false,
      );

  static bool _logged(DayLog d, Prayer p) => switch (p) {
        Prayer.fajr => d.fajr,
        Prayer.dhuhr => d.dhuhr,
        Prayer.asr => d.asr,
        Prayer.maghrib => d.maghrib,
        Prayer.isha => d.isha,
      };
}
