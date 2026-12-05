import 'package:adhan/adhan.dart';
import 'package:equatable/equatable.dart';

import '../utils/dates.dart';

/// The five daily prayers, in order. `name` matches the `days` columns.
enum Prayer { fajr, dhuhr, asr, maghrib, isha }

/// A city the user can pick in Settings.
class PrayerCity extends Equatable {
  const PrayerCity(this.id, this.nameAr, this.lat, this.lng);
  final String id;
  final String nameAr;
  final double lat;
  final double lng;

  @override
  List<Object?> get props => [id];
}

abstract final class PrayerCities {
  static const cairo = PrayerCity('Cairo', 'القاهرة', 30.0444, 31.2357);
  static const all = <PrayerCity>[
    cairo,
    PrayerCity('Giza', 'الجيزة', 30.0131, 31.2089),
    PrayerCity('Alexandria', 'الإسكندرية', 31.2001, 29.9187),
    PrayerCity('Mansoura', 'المنصورة', 31.0409, 31.3785),
    PrayerCity('Tanta', 'طنطا', 30.7865, 31.0004),
    PrayerCity('Asyut', 'أسيوط', 27.1783, 31.1859),
    PrayerCity('Luxor', 'الأقصر', 25.6872, 32.6396),
    PrayerCity('Aswan', 'أسوان', 24.0889, 32.8998),
    PrayerCity('Amman', 'عمّان', 31.9539, 35.9106),
    PrayerCity('Gaza', 'غزة', 31.5017, 34.4668),
    PrayerCity('Riyadh', 'الرياض', 24.7136, 46.6753),
    PrayerCity('Dubai', 'دبي', 25.2048, 55.2708),
  ];

  static PrayerCity byId(String? id) =>
      all.firstWhere((c) => c.id == id, orElse: () => cairo);
}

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

/// Prayer times with the Egyptian General Authority method (adhan package).
class PrayerTimesService {
  CalculationParameters get _params => CalculationMethod.egyptian.getParameters();

  DayPrayerTimes forDate(DateTime date, {PrayerCity city = PrayerCities.cairo}) {
    final d = Dates.dateOnly(date);
    final pt = PrayerTimes(
      Coordinates(city.lat, city.lng),
      DateComponents(d.year, d.month, d.day),
      _params,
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
