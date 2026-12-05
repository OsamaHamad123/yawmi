import 'package:flutter/foundation.dart';

/// A calendar date (year, month, day) with no time and no time zone.
///
/// Why not `DateTime`? A local `DateTime` at midnight is an *instant*, and
/// instants are 23 or 25 hours apart on DST switch days (Egypt switches on
/// the last Friday of April and the last Thursday of October). Any
/// `Duration(days: n)` / `inHours ~/ 24` math on them is off by one around
/// those days. All arithmetic here runs on UTC midnights, where every day is
/// exactly 24 hours long.
@immutable
final class LocalDate implements Comparable<LocalDate> {
  /// Normalises overflow, so `LocalDate(2027, 1, 32)` is Feb 1.
  factory LocalDate(int year, int month, int day) {
    final u = DateTime.utc(year, month, day);
    return LocalDate._(u.year, u.month, u.day);
  }

  const LocalDate._(this.year, this.month, this.day);

  /// The calendar date [d] shows on its own clock (local or any zone,
  /// including `TZDateTime`). Never converts to UTC first.
  factory LocalDate.fromDateTime(DateTime d) => LocalDate._(d.year, d.month, d.day);

  /// Parses `yyyy-MM-dd` (a time part, if any, is ignored).
  factory LocalDate.parse(String key) => LocalDate.fromDateTime(DateTime.parse(key));

  /// The date a moment belongs to when the day starts at [boundaryHour]
  /// (05:00 by default: going to bed at 02:00 is still "last night").
  factory LocalDate.logical(DateTime now, {int boundaryHour = defaultBoundaryHour}) {
    final d = LocalDate.fromDateTime(now);
    return now.hour < boundaryHour ? d.addDays(-1) : d;
  }

  /// Hour before which "now" still belongs to the previous logical day.
  static const defaultBoundaryHour = 5;

  final int year;
  final int month;
  final int day;

  DateTime get _utc => DateTime.utc(year, month, day);

  /// ISO weekday: Monday = 1 … Sunday = 7 (same as [DateTime.weekday]).
  int get weekday => _utc.weekday;

  LocalDate addDays(int days) => LocalDate(year, month, day + days);

  /// Whole calendar days from this date to [other] (negative if before).
  int daysUntil(LocalDate other) => other._utc.difference(_utc).inDays;

  /// Local midnight of this date, for APIs that still take `DateTime`.
  DateTime toDateTime() => DateTime(year, month, day);

  /// `2026-12-06`: the format of Postgres `date` columns and cache keys.
  String get key =>
      '${year.toString().padLeft(4, '0')}-${_two(month)}-${_two(day)}';

  bool isBefore(LocalDate other) => compareTo(other) < 0;
  bool isAfter(LocalDate other) => compareTo(other) > 0;

  @override
  int compareTo(LocalDate other) => _utc.compareTo(other._utc);

  @override
  bool operator ==(Object other) =>
      other is LocalDate && other.year == year && other.month == month && other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => key;

  static String _two(int v) => v.toString().padLeft(2, '0');
}
