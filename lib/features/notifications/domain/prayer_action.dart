import 'package:equatable/equatable.dart';

import '../../../core/models/day_log.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/utils/dates.dart';

/// "This prayer, on this day, was prayed": what the "صلّيت ✓" button means.
///
/// [date] is the calendar day the prayer belongs to (the day its time was
/// computed for), carried in the notification payload. Using the payload
/// instead of "now" keeps a late tap (e.g. Isha tapped after midnight) on
/// the right `days` row.
class PrayerMark extends Equatable {
  const PrayerMark(this.date, this.prayer);

  final DateTime date;
  final Prayer prayer;

  Map<String, Object?> toJson() => {'date': Dates.key(date), 'prayer': prayer.name};

  /// Null for anything malformed (old payloads, manual edits).
  static PrayerMark? fromJson(Object? json) {
    if (json is! Map) return null;
    return _from(json['date'], json['prayer']);
  }

  static PrayerMark? _from(Object? date, Object? prayer) {
    if (date is! String || prayer is! String) return null;
    final d = DateTime.tryParse(date);
    final p = Prayer.values.where((v) => v.name == prayer).firstOrNull;
    if (d == null || p == null) return null;
    return PrayerMark(Dates.dateOnly(d), p);
  }

  /// Applies the mark to a day log (idempotent).
  DayLog applyTo(DayLog day) => switch (prayer) {
        Prayer.fajr => day.copyWith(fajr: true),
        Prayer.dhuhr => day.copyWith(dhuhr: true),
        Prayer.asr => day.copyWith(asr: true),
        Prayer.maghrib => day.copyWith(maghrib: true),
        Prayer.isha => day.copyWith(isha: true),
      };

  @override
  List<Object?> get props => [date, prayer];
}

/// Payload + action ids of the prayer notification.
abstract final class PrayerAction {
  /// Action button id of "صلّيت ✓".
  static const doneActionId = 'prayer_done';

  static const _prefix = 'prayer';

  /// `prayer|2026-12-05|fajr`
  static String payload(PrayerMark mark) =>
      '$_prefix|${Dates.key(mark.date)}|${mark.prayer.name}';

  static PrayerMark? parse(String? payload) {
    final parts = payload?.split('|');
    if (parts == null || parts.length != 3 || parts[0] != _prefix) return null;
    return PrayerMark._from(parts[1], parts[2]);
  }
}
