import 'package:freezed_annotation/freezed_annotation.dart';

import '../utils/dates.dart';

part 'day_log.freezed.dart';
part 'day_log.g.dart';

/// One row of the `days` table (one per user per local date).
///
/// Shared model: Today writes it, Stats/Export/Notifications read it.
/// Cache: LocalStore box `days`, key = `Dates.key(date)`.
// makeCollectionsUnmodifiable: false: freezed's unmodifiable-list wrapper
// emits `final List<String> x` in the const constructor, which the current
// compiler rejects. The list is never mutated in place anyway (copyWith).
@Freezed(makeCollectionsUnmodifiable: false)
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

    /// Prayers of this day prayed late, by name (`fajr` … `isha`), in
    /// prayer order. Only meaningful when that prayer's boolean is true.
    /// Column added by migration 20261206000400; synced in its own op (see
    /// SupabaseDayRepository), so it never blocks the other columns.
    @Default(<String>[]) List<String> latePrayers,

    /// Set by a DB trigger; never sent.
    @JsonKey(includeToJson: false) DateTime? updatedAt,
  }) = _DayLog;

  const DayLog._();

  factory DayLog.fromJson(Map<String, dynamic> json) => _$DayLogFromJson(json);

  factory DayLog.empty(String userId, DateTime date) =>
      DayLog(userId: userId, date: Dates.dateOnly(date));

  /// Column name of [latePrayers]; also the marker that a server row comes
  /// from a schema that has it (see [fromServer]).
  static const lateColumn = 'late_prayers';

  /// A row pulled from the server, merged with the [cached] copy: before the
  /// `late_prayers` migration the server row has no such key, and the late
  /// marks only exist locally, so they are kept instead of being wiped.
  /// [keepLocalLate]: the local value is newer (an unsent / parked write).
  factory DayLog.fromServer(
    Map<String, dynamic> row, {
    Map<String, dynamic>? cached,
    bool keepLocalLate = false,
  }) {
    final local = cached?[lateColumn];
    final keep = local != null && (keepLocalLate || !row.containsKey(lateColumn));
    return DayLog.fromJson(keep ? {...row, lateColumn: local} : row);
  }

  /// Valid prayer names, deduplicated, in prayer order (stable, so two
  /// equal sets never look like a change to the sync patch).
  static List<String> normalizeLate(Iterable<String> names) {
    final set = names.toSet();
    return [for (final p in _prayerOrder) if (set.contains(p)) p];
  }

  static const _prayerOrder = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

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
