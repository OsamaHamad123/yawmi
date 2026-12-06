import 'package:equatable/equatable.dart';

import '../../../core/models/day_log.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/utils/dates.dart';
import 'prayer_action.dart';

/// Something logged on a `days` row without opening the app: a notification
/// action button ("صلّيت ✓", "رايح أنام", "+صفحة") or a home-widget button.
///
/// Two steps, so the background and the app give the same result:
/// 1. [settle] turns the tap into an *idempotent* action against the day
///    as it is now ("+1 page" on 3 pages becomes "at least 4 pages",
///    "the latest due prayer" becomes "Asr"). Null = nothing to do.
/// 2. [applyTo] writes it. Applying a settled action twice changes nothing,
///    which is what lets the app replay the background's writes safely.
sealed class DayAction extends Equatable {
  const DayAction(this.date);

  /// The (logical) date of the `days` row this writes.
  final DateTime date;

  /// [times]: prayer times of [date], needed by [PrayedLatest] only.
  DayAction? settle(DayLog day, {DayPrayerTimes? times}) => this;

  /// Writes a settled action (idempotent).
  DayLog applyTo(DayLog day);

  String get type;
  Map<String, Object?> _fields();

  Map<String, Object?> toJson() => {'type': type, 'date': Dates.key(date), ..._fields()};

  /// Null for anything malformed. Items without `type` are the v2.2
  /// pending prayer marks (`{date, prayer}`), still read for upgrades.
  static DayAction? fromJson(Object? json) {
    if (json is! Map) return null;
    final type = json['type'];
    if (type == null || type == PrayerDone.typeName) {
      final mark = PrayerMark.fromJson(json);
      return mark == null ? null : PrayerDone(mark);
    }
    final date = DateTime.tryParse('${json['date']}');
    if (date == null) return null;
    final day = Dates.dateOnly(date);
    return switch (type) {
      PrayedLatest.typeName => switch (DateTime.tryParse('${json['at']}')) {
        final at? => PrayedLatest(day, at),
        null => null,
      },
      QuranPage.typeName => QuranPage(day),
      QuranPagesAtLeast.typeName => switch (json['pages']) {
        final int pages when pages > 0 => QuranPagesAtLeast(day, pages),
        _ => null,
      },
      GymDone.typeName => GymDone(day),
      SleepAt.typeName => switch (Dates.parseTime(json['time'] as String?)) {
        final t? => SleepAt(day, Dates.timeKey(DateTime(0, 1, 1, t.hour, t.minute))),
        null => null,
      },
      _ => null,
    };
  }

  @override
  List<Object?> get props => [type, date, ..._fields().values];
}

/// "صلّيت ✓" on a known prayer (prayer notification, widget prayer button).
final class PrayerDone extends DayAction {
  PrayerDone(this.mark) : super(mark.date);

  static const typeName = 'prayer';
  final PrayerMark mark;

  @override
  String get type => typeName;

  @override
  Map<String, Object?> _fields() => {'prayer': mark.prayer.name};

  @override
  DayLog applyTo(DayLog day) => mark.applyTo(day);
}

/// "صلّيت" on the 21:30 nudge: the latest prayer whose time came by [at]
/// and that isn't logged yet, logged on time.
final class PrayedLatest extends DayAction {
  const PrayedLatest(super.date, this.at);

  static const typeName = 'prayed_latest';
  final DateTime at;

  /// The prayer [settle] picks, or null when every due prayer is logged.
  static Prayer? pick(DayLog day, DayPrayerTimes times, DateTime at) {
    for (final p in Prayer.values.reversed) {
      if (!times[p].isAfter(at) && !_logged(day, p)) return p;
    }
    return null;
  }

  static bool _logged(DayLog d, Prayer p) => switch (p) {
    Prayer.fajr => d.fajr,
    Prayer.dhuhr => d.dhuhr,
    Prayer.asr => d.asr,
    Prayer.maghrib => d.maghrib,
    Prayer.isha => d.isha,
  };

  @override
  DayAction? settle(DayLog day, {DayPrayerTimes? times}) {
    if (times == null) return null;
    final p = pick(day, times, at);
    return p == null ? null : PrayerDone(PrayerMark(date, p));
  }

  @override
  DayLog applyTo(DayLog day) => day; // Never stored unsettled.

  @override
  String get type => typeName;

  @override
  Map<String, Object?> _fields() => {'at': at.toIso8601String()};
}

/// "+١ صفحة" (21:30 nudge, widget): one more Quran page.
final class QuranPage extends DayAction {
  const QuranPage(super.date);

  static const typeName = 'quran_page';

  @override
  DayAction? settle(DayLog day, {DayPrayerTimes? times}) =>
      QuranPagesAtLeast(date, day.quranPages + 1);

  @override
  DayLog applyTo(DayLog day) => day.copyWith(quranPages: day.quranPages + 1);

  @override
  String get type => typeName;

  @override
  Map<String, Object?> _fields() => const {};
}

/// Settled [QuranPage]: the day has at least [pages] pages.
final class QuranPagesAtLeast extends DayAction {
  const QuranPagesAtLeast(super.date, this.pages);

  static const typeName = 'quran_at_least';
  final int pages;

  @override
  DayLog applyTo(DayLog day) => day.quranPages >= pages ? day : day.copyWith(quranPages: pages);

  @override
  String get type => typeName;

  @override
  Map<String, Object?> _fields() => {'pages': pages};
}

/// Widget "جيم": gym done today. Sets, never clears: a double tap on the
/// home screen must not undo it (un-ticking happens in the app).
final class GymDone extends DayAction {
  const GymDone(super.date);

  static const typeName = 'gym';

  @override
  DayLog applyTo(DayLog day) => day.gym ? day : day.copyWith(gym: true);

  @override
  String get type => typeName;

  @override
  Map<String, Object?> _fields() => const {};
}

/// "رايح أنام" on the wind-down reminder: `sleep_at` = [time] on the
/// logical day (before 05:00 it is still yesterday, like Today's button).
final class SleepAt extends DayAction {
  const SleepAt(super.date, this.time);

  /// The tap at [at]: logical date + `HH:mm:00`.
  factory SleepAt.now(DateTime at) => SleepAt(Dates.logicalDate(at), Dates.timeKey(at));

  static const typeName = 'sleep';

  /// `HH:mm:ss` (Postgres `time`, see [Dates.timeKey]).
  final String time;

  @override
  DayLog applyTo(DayLog day) => day.copyWith(sleepAt: time);

  @override
  String get type => typeName;

  @override
  Map<String, Object?> _fields() => {'time': time};
}
