import 'package:equatable/equatable.dart';

/// A Hijri (Islamic) calendar date, from the **tabular** (arithmetic)
/// calendar: 30-year cycle, leap years 2, 5, 7, 10, 13, 16, 18, 21, 24, 26
/// and 29, civil epoch (1 Muharram 1 AH = Friday 16 July 622 Julian).
///
/// Why arithmetic and not Umm al-Qura tables or a package: it is ~30 lines,
/// pure, has no data file to maintain, and works for any year. Real month
/// starts follow moon sighting (Egypt announces each one), so ANY formula
/// can be a day off; the user fixes that with a ±1/±2 day adjustment in
/// Settings ([fromDate]'s `adjustDays`), which an exact table would need too.
///
/// Note: the Hijri day starts at Maghrib. This maps the *civil* date (the
/// daytime), which is what a header and "is today a fasting day" need.
class HijriDate extends Equatable {
  const HijriDate(this.year, this.month, this.day);

  /// Hijri date of the local calendar date [date], shifted by [adjustDays]
  /// (the Settings correction, usually -2..2).
  factory HijriDate.fromDate(DateTime date, {int adjustDays = 0}) {
    // Calendar arithmetic on y/m/d only (no Duration): immune to DST.
    final jdn = _gregorianToJdn(date.year, date.month, date.day) + adjustDays;
    return fromJdn(jdn);
  }

  /// Inverse of [toJdn] (Julian Day Number, integer, noon-based).
  static HijriDate fromJdn(int jdn) {
    final year = (30 * (jdn - _epoch) + 10646) ~/ 10631;
    final start = _toJdn(year, 1, 1);
    // ceil((jdn - start + 1 - 29) / 29.5) + 1, clamped: months alternate
    // 30/29 days (Dhu al-Hijjah has 30 in leap years).
    var month = ((jdn - start - 29) * 2 / 59).ceil() + 1;
    if (month < 1) month = 1;
    if (month > 12) month = 12;
    final day = jdn - _toJdn(year, month, 1) + 1;
    return HijriDate(year, month, day);
  }

  final int year;

  /// 1 = Muharram … 9 = Ramadan … 12 = Dhu al-Hijjah.
  final int month;
  final int day;

  static const ramadan = 9;

  bool get isRamadan => month == ramadan;

  int toJdn() => _toJdn(year, month, day);

  /// Gregorian (local, time stripped) date of this Hijri date.
  DateTime toDate() {
    // Richards' JDN -> Gregorian.
    final f = toJdn() + 1401 + (((4 * toJdn() + 274277) ~/ 146097) * 3) ~/ 4 - 38;
    final e = 4 * f + 3;
    final h = 5 * ((e % 1461) ~/ 4) + 2;
    final d = (h % 153) ~/ 5 + 1;
    final m = (h ~/ 153 + 2) % 12 + 1;
    final y = e ~/ 1461 - 4716 + (14 - m) ~/ 12;
    return DateTime(y, m, d);
  }

  /// JDN of 1 Muharram 1 AH (civil epoch).
  static const _epoch = 1948440;

  static int _toJdn(int y, int m, int d) =>
      d +
      (59 * (m - 1) + 1) ~/ 2 + // ceil(29.5 * (m - 1))
      (y - 1) * 354 +
      (3 + 11 * y) ~/ 30 + // leap days before year y
      _epoch -
      1;

  static int _gregorianToJdn(int y, int m, int d) {
    final a = (14 - m) ~/ 12;
    final yy = y + 4800 - a;
    final mm = m + 12 * a - 3;
    return d + (153 * mm + 2) ~/ 5 + 365 * yy + yy ~/ 4 - yy ~/ 100 + yy ~/ 400 - 32045;
  }

  @override
  List<Object?> get props => [year, month, day];

  @override
  String toString() => '$year-$month-$day AH';
}
