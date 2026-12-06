import '../../../core/prayer/prayer_times_service.dart';

/// When tomorrow's main task gets done, picked in the evening ritual
/// ("when and where": implementation intentions roughly double
/// follow-through). Prayer times are the anchors the day already has, so
/// most slots hang off a prayer and move with it.
enum MainTaskSlot {
  afterFajr('after_fajr'),
  morning('morning'),
  afterDhuhr('after_dhuhr'),
  afterAsr('after_asr'),
  afterMaghrib('after_maghrib');

  const MainTaskSlot(this.wire);

  final String wire;

  static MainTaskSlot? parse(String? s) {
    for (final v in values) {
      if (v.wire == s) return v;
    }
    return null;
  }

  /// Time after the adhan to remind: the prayer itself comes first.
  static const afterPrayer = Duration(minutes: 25);

  /// The fixed morning slot.
  static const morningHour = 9;

  /// When the reminder fires on the day of [times].
  DateTime at(DayPrayerTimes times) {
    final d = times.date;
    return switch (this) {
      afterFajr => times[Prayer.fajr].add(afterPrayer),
      morning => DateTime(d.year, d.month, d.day, morningHour),
      afterDhuhr => times[Prayer.dhuhr].add(afterPrayer),
      afterAsr => times[Prayer.asr].add(afterPrayer),
      afterMaghrib => times[Prayer.maghrib].add(afterPrayer),
    };
  }
}
