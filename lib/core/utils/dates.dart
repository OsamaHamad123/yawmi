import 'package:intl/intl.dart';
import 'package:json_annotation/json_annotation.dart';

import '../time/local_date.dart';

/// Date helpers. Rule: date keys are always the LOCAL calendar date
/// (the phone runs on Africa/Cairo). Never call `toUtc()` before building a
/// key, or 1am in Cairo becomes "yesterday" in UTC.
abstract final class Dates {
  static final _key = DateFormat('yyyy-MM-dd');

  /// Hour before which "now" still belongs to the previous logical day
  /// (sleeping at 02:00 is part of last night). 05:00 unless the user moved
  /// it (03:00 to 06:00, `DayBoundaryPrefs`).
  static int get logicalDayStartHour => LocalDate.boundaryHour;

  /// `2026-12-06` style key for Supabase `date` columns and cache keys.
  static String key(DateTime d) => _key.format(d);

  static DateTime parse(String key) => DateTime.parse(key);

  /// Strips the time part (local).
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime today() => dateOnly(DateTime.now());

  /// The day a late-night action belongs to: before the boundary hour
  /// (05:00 by default) → yesterday.
  /// Calendar arithmetic (not `Duration`), so it is right on DST nights.
  static DateTime logicalDate(DateTime now) => LocalDate.logical(now).toDateTime();

  /// [d] moved by [days] calendar days, at local midnight. Use this instead
  /// of `add(Duration(days: n))`, which lands on 23:00/01:00 across DST.
  static DateTime addDays(DateTime d, int days) => DateTime(d.year, d.month, d.day + days);

  /// `HH:mm:ss` for Postgres `time` columns.
  static String timeKey(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}:00';

  /// Parses Postgres `time` (`HH:mm` or `HH:mm:ss`) into hour/minute.
  static ({int hour, int minute})? parseTime(String? value) {
    if (value == null || value.isEmpty) return null;
    final parts = value.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null) return null;
    return (hour: h, minute: m);
  }

  /// Whole calendar days from [from] to [to]. Counted on calendar dates,
  /// not hours: with Egypt's DST a local "day" can be 23h, and the old
  /// `inHours ~/ 24` returned 146 instead of 147 for Dec 6 → May 2.
  static int daysBetween(DateTime from, DateTime to) =>
      LocalDate.fromDateTime(from).daysUntil(LocalDate.fromDateTime(to));

  static String _two(int v) => v.toString().padLeft(2, '0');
}

/// json_serializable converter for Postgres `date` columns (`yyyy-MM-dd`).
class DateOnlyConverter implements JsonConverter<DateTime, String> {
  const DateOnlyConverter();

  @override
  DateTime fromJson(String json) => Dates.parse(json);

  @override
  String toJson(DateTime object) => Dates.key(object);
}

/// json_serializable converter for Postgres `timestamptz` columns.
///
/// Always writes UTC with a `Z` suffix. A local `DateTime` serialised with
/// plain `toIso8601String()` has no offset, so Postgres reads it as UTC and
/// stores it 2–3 hours in the future (Cairo is UTC+2/+3).
class UtcDateTimeConverter implements JsonConverter<DateTime, String> {
  const UtcDateTimeConverter();

  @override
  DateTime fromJson(String json) => DateTime.parse(json);

  @override
  String toJson(DateTime object) => object.toUtc().toIso8601String();
}

/// Nullable variant of [UtcDateTimeConverter].
class NullableUtcDateTimeConverter implements JsonConverter<DateTime?, String?> {
  const NullableUtcDateTimeConverter();

  @override
  DateTime? fromJson(String? json) => json == null ? null : DateTime.parse(json);

  @override
  String? toJson(DateTime? object) => object?.toUtc().toIso8601String();
}
