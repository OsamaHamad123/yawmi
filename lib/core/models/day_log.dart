import 'package:freezed_annotation/freezed_annotation.dart';

import '../utils/dates.dart';

part 'day_log.freezed.dart';
part 'day_log.g.dart';

/// One row of the `days` table (one per user per local date).
///
/// Shared model: Today writes it, Stats/Export/Notifications read it.
/// Cache: LocalStore box `days`, key = `Dates.key(date)`.
@freezed
abstract class DayLog with _$DayLog {
  const factory DayLog({
    required String userId,
    @DateOnlyConverter() required DateTime date,
    @Default(false) bool fajr,
    @Default(false) bool dhuhr,
    @Default(false) bool asr,
    @Default(false) bool maghrib,
    @Default(false) bool isha,
    @Default(0) int quranPages,
    @Default(false) bool gym,

    /// Postgres `time` as `HH:mm:ss` (see [Dates.timeKey]).
    String? sleepAt,
    String? wakeAt,
    @Default(0) int focusSessions,
    @Default(0) int englishMinutes,
    String? note,

    /// Set by a DB trigger; never sent.
    @JsonKey(includeToJson: false) DateTime? updatedAt,
  }) = _DayLog;

  const DayLog._();

  factory DayLog.fromJson(Map<String, dynamic> json) => _$DayLogFromJson(json);

  factory DayLog.empty(String userId, DateTime date) =>
      DayLog(userId: userId, date: Dates.dateOnly(date));

  int get prayersDone => [fajr, dhuhr, asr, maghrib, isha].where((p) => p).length;

  /// True when nothing at all was logged (used by the 21:30 reminder).
  bool get isUntouched =>
      prayersDone == 0 &&
      quranPages == 0 &&
      !gym &&
      sleepAt == null &&
      wakeAt == null &&
      focusSessions == 0 &&
      englishMinutes == 0 &&
      (note == null || note!.isEmpty);
}
