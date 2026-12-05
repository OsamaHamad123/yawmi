import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/dates.dart';

part 'weekly_log_models.freezed.dart';
part 'weekly_log_models.g.dart';

/// K1: one area's weekly numbers. Row of `area_counters`.
/// Cache: LocalStore box `area_counters`, key = [cacheKey].
// makeCollectionsUnmodifiable: false: same freezed/compiler issue as DayLog
// (the generated wrapper emits a `final` parameter the CFE rejects).
@Freezed(makeCollectionsUnmodifiable: false)
abstract class AreaCounterEntry with _$AreaCounterEntry {
  const factory AreaCounterEntry({
    required String userId,

    /// Sunday of the program week.
    @DateOnlyConverter() required DateTime weekStart,
    required String areaId,

    /// Counter key -> number. A missing key = not answered (not zero).
    @Default(<String, num>{}) Map<String, num> counts,

    /// "إيه اللي نفع؟", one line.
    String? note,
  }) = _AreaCounterEntry;

  const AreaCounterEntry._();

  factory AreaCounterEntry.fromJson(Map<String, dynamic> json) => _$AreaCounterEntryFromJson(json);

  static String keyOf(DateTime weekStart, String areaId) => '${Dates.key(weekStart)}|$areaId';

  String get cacheKey => keyOf(weekStart, areaId);

  bool get isEmpty => counts.isEmpty && (note ?? '').trim().isEmpty;
}

/// K5: one win of a week. Row of `wins`. Cache box `wins`, key = id.
@freezed
abstract class WinEntry with _$WinEntry {
  const factory WinEntry({
    required String id,
    required String userId,
    @DateOnlyConverter() required DateTime weekStart,
    required String text,

    /// 1..3, the order typed in the check-in.
    @Default(1) int sort,
    @UtcDateTimeConverter() required DateTime createdAt,
  }) = _WinEntry;

  factory WinEntry.fromJson(Map<String, dynamic> json) => _$WinEntryFromJson(json);
}

/// G3: the monthly body check-in. Row of `body_checkins`.
/// Cache box `body_checkins`, key = `Dates.key(month)`.
@freezed
abstract class BodyCheckin with _$BodyCheckin {
  const factory BodyCheckin({
    required String userId,

    /// First day of the month.
    @DateOnlyConverter() required DateTime month,
    double? weightKg,
    double? waistCm,

    /// 1..10.
    int? energy,
  }) = _BodyCheckin;

  const BodyCheckin._();

  factory BodyCheckin.fromJson(Map<String, dynamic> json) => _$BodyCheckinFromJson(json);

  bool get isEmpty => weightKg == null && waistCm == null && energy == null;
}
