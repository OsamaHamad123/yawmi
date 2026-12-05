import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/dates.dart';

part 'hifz_week.freezed.dart';
part 'hifz_week.g.dart';

/// One week of memorisation (F6): a row of `hifz_weeks`.
/// Cache: LocalStore box `hifz_weeks`, key = `Dates.key(weekStart)`.
@freezed
abstract class HifzWeek with _$HifzWeek {
  const factory HifzWeek({
    required String userId,

    /// The Sunday the program week starts on.
    @DateOnlyConverter() required DateTime weekStart,

    /// 1..114, mushaf order (see [Surahs]).
    required int surah,

    /// New lines memorised this week (0 on a review week).
    @Default(0) int newLines,
    @Default(false) bool reviewWeek,
    String? note,
  }) = _HifzWeek;

  factory HifzWeek.fromJson(Map<String, dynamic> json) => _$HifzWeekFromJson(json);

  static const maxNewLines = 1000;
}
