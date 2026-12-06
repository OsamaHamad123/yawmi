import 'package:freezed_annotation/freezed_annotation.dart';

import '../utils/dates.dart';
import 'day_mode.dart';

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

    /// English daily practice done today (K2), by id (`shadowing`,
    /// `roleplay`, `writing`; see `EnglishCheck`). Replaces the minutes
    /// stepper; [englishMinutes] stays for history. Column added by
    /// migration 20261207000200; synced like [latePrayers] (see [gatedColumns]).
    @Default(<String>[]) List<String> englishChecks,

    /// The one main task of this date (02-features B7), one line. Usually
    /// written the evening before, in the Tomorrow card (E2).
    /// Columns `main_task` / `main_task_done` / `energy` come from migration
    /// 20261207000100 and are synced like [latePrayers] (see [gatedColumns]).
    String? mainTask,
    @Default(false) bool mainTaskDone,

    /// Self-rated energy 1..5 (B10), null = not answered.
    int? energy,

    /// Tarawih prayed tonight (F4 Ramadan mode), a plain yes/no. Column
    /// from migration 20261208000100; synced like [latePrayers].
    @Default(false) bool tarawih,

    /// What kind of day this is (`DayMode.name`; null = normal). Column
    /// from migration 20261210000100; synced like [latePrayers]. Read it
    /// through [mode].
    String? dayMode,

    /// Proposals, messages and follow-ups sent for work that day (plan v3:
    /// "تواصلات اليوم X/3"). Column from migration 20261213000100; synced
    /// like [latePrayers].
    @Default(0) int outreach,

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
  static const mainTaskColumn = 'main_task';
  static const mainTaskDoneColumn = 'main_task_done';
  static const energyColumn = 'energy';

  /// Column name of [englishChecks] (migration 20261207000200).
  static const englishChecksColumn = 'english_checks';

  /// Column name of [tarawih] (migration 20261208000100).
  static const tarawihColumn = 'tarawih';

  /// Column name of [dayMode] (migration 20261210000100).
  static const dayModeColumn = 'day_mode';

  /// Column name of [outreach] (migration 20261213000100).
  static const outreachColumn = 'outreach';

  /// Columns added after the init schema whose migration may not be applied
  /// on the server yet. Each one is synced in its own upsert tagged
  /// `requiresColumn`, so a missing column parks that op instead of
  /// dead-lettering the whole patch.
  static const gatedColumns = [
    lateColumn,
    englishChecksColumn,
    mainTaskColumn,
    mainTaskDoneColumn,
    energyColumn,
    tarawihColumn,
    dayModeColumn,
    outreachColumn,
  ];

  /// Max length of [mainTask] (the DB checks 200; the UI stays well below).
  static const mainTaskMaxLength = 120;

  /// A row pulled from the server, merged with the [cached] copy: before a
  /// gated column's migration the server row has no such key, and the value
  /// only exists locally, so it is kept instead of being wiped.
  /// [keepLocal]: gated columns whose local value is newer (a parked write).
  factory DayLog.fromServer(
    Map<String, dynamic> row, {
    Map<String, dynamic>? cached,
    Set<String> keepLocal = const {},
  }) {
    final merged = {...row};
    for (final column in DayLog.gatedColumns) {
      final local = cached?[column];
      if (local != null && (keepLocal.contains(column) || !row.containsKey(column))) {
        merged[column] = local;
      }
    }
    return DayLog.fromJson(merged);
  }

  /// Valid prayer names, deduplicated, in prayer order (stable, so two
  /// equal sets never look like a change to the sync patch).
  static List<String> normalizeLate(Iterable<String> names) {
    final set = names.toSet();
    return [
      for (final p in _prayerOrder)
        if (set.contains(p)) p,
    ];
  }

  static const _prayerOrder = ['fajr', 'dhuhr', 'asr', 'maghrib', 'isha'];

  /// [dayMode] parsed (unknown / null = [DayMode.normal]).
  DayMode get mode => DayMode.parse(dayMode);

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
      englishChecks.isEmpty &&
      !tarawih &&
      (note == null || note!.isEmpty);
}
