import 'package:adhan/adhan.dart';
import 'package:equatable/equatable.dart';

import '../storage/local_store.dart';
import '../utils/dates.dart';
import 'prayer_cities.dart';
import 'prayer_method.dart';

export 'prayer_cities.dart';
export 'prayer_method.dart';

/// The five daily prayers, in order. `name` matches the `days` columns.
enum Prayer { fajr, dhuhr, asr, maghrib, isha }

/// Computed local times for one day.
class DayPrayerTimes extends Equatable {
  const DayPrayerTimes(this.date, this.times);

  final DateTime date;
  final Map<Prayer, DateTime> times;

  DateTime operator [](Prayer p) => times[p]!;

  /// The next prayer after [now] on this day, or null after Isha.
  Prayer? nextAfter(DateTime now) {
    for (final p in Prayer.values) {
      if (times[p]!.isAfter(now)) return p;
    }
    return null;
  }

  @override
  List<Object?> get props => [date, times];
}

/// Prayer times (adhan package) with the user's calculation method,
/// Egyptian General Authority by default.
class PrayerTimesService {
  /// [method] is read on every call, so a change in Settings applies to the
  /// next computation without rebuilding anything. Null = Egyptian.
  PrayerTimesService({this._method});

  /// Reads the method the user picked (device setting). Works in the
  /// background isolate too: it only needs the store.
  factory PrayerTimesService.fromStore(LocalStore store) {
    final prefs = PrayerPrefs(store);
    return PrayerTimesService(method: () => prefs.method);
  }

  final PrayerMethod Function()? _method;

  PrayerMethod get method => _method?.call() ?? PrayerMethod.fallback;

  DayPrayerTimes forDate(DateTime date, {PrayerCity city = PrayerCities.cairo}) {
    final d = Dates.dateOnly(date);
    final pt = PrayerTimes(
      Coordinates(city.lat, city.lng),
      DateComponents(d.year, d.month, d.day),
      method.adhan.getParameters(),
    );
    return DayPrayerTimes(d, {
      Prayer.fajr: pt.fajr.toLocal(),
      Prayer.dhuhr: pt.dhuhr.toLocal(),
      Prayer.asr: pt.asr.toLocal(),
      Prayer.maghrib: pt.maghrib.toLocal(),
      Prayer.isha: pt.isha.toLocal(),
    });
  }
}
