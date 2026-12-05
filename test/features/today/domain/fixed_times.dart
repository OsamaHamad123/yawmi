import 'package:yawmi/core/prayer/prayer_times_service.dart';

/// Fixed, round prayer times so every case is readable:
/// Fajr 05:00, Dhuhr 12:00, Asr 15:00, Maghrib 17:00, Isha 18:30.
DayPrayerTimes times(DateTime d) => DayPrayerTimes(DateTime(d.year, d.month, d.day), {
  Prayer.fajr: DateTime(d.year, d.month, d.day, 5),
  Prayer.dhuhr: DateTime(d.year, d.month, d.day, 12),
  Prayer.asr: DateTime(d.year, d.month, d.day, 15),
  Prayer.maghrib: DateTime(d.year, d.month, d.day, 17),
  Prayer.isha: DateTime(d.year, d.month, d.day, 18, 30),
});

/// A [PrayerTimesService] returning [times] (for cubit / widget tests).
class FixedPrayerTimes extends PrayerTimesService {
  @override
  DayPrayerTimes forDate(DateTime date, {PrayerCity city = PrayerCities.cairo}) => times(date);
}
