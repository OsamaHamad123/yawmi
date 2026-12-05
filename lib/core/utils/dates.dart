import 'package:intl/intl.dart';
import 'package:json_annotation/json_annotation.dart';

/// Date helpers. Rule: date keys are always the LOCAL calendar date
/// (the phone runs on Africa/Cairo). Never call `toUtc()` before building a
/// key, or 1am in Cairo becomes "yesterday" in UTC.
abstract final class Dates {
  static final _key = DateFormat('yyyy-MM-dd');

  /// Hour before which "now" still belongs to the previous logical day
  /// (sleeping at 02:00 is part of last night).
  static const logicalDayStartHour = 5;

  /// `2026-12-06` style key for Supabase `date` columns and cache keys.
  static String key(DateTime d) => _key.format(d);

  static DateTime parse(String key) => DateTime.parse(key);

  /// Strips the time part (local).
  static DateTime dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static DateTime today() => dateOnly(DateTime.now());

  /// The day a late-night action belongs to: before 05:00 → yesterday.
  static DateTime logicalDate(DateTime now) {
    final d = dateOnly(now);
    return now.hour < logicalDayStartHour ? d.subtract(const Duration(days: 1)) : d;
  }

  /// `HH:mm:ss` for Postgres `time` columns.
  static String timeKey(DateTime t) =>
      '${_two(t.hour)}:${_two(t.minute)}:00';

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

  static int daysBetween(DateTime from, DateTime to) =>
      dateOnly(to).difference(dateOnly(from)).inHours ~/ 24;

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
