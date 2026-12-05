import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/dates.dart';

part 'quran_progress.freezed.dart';
part 'quran_progress.g.dart';

/// The current khatma (F5): one row of `quran_progress` per user.
/// Cache: LocalStore box `quran_progress`, key = [QuranProgress.cacheKey].
@freezed
abstract class QuranProgress with _$QuranProgress {
  const factory QuranProgress({
    required String userId,

    /// Local date the current khatma began.
    @DateOnlyConverter() required DateTime khatmaStarted,

    /// The page he is on now (next to read), 1..604.
    @Default(1) int currentPage,

    /// Completed khatmas since tracking started.
    @Default(0) int khatmasDone,
  }) = _QuranProgress;

  factory QuranProgress.fromJson(Map<String, dynamic> json) => _$QuranProgressFromJson(json);

  /// One row per user, so the cache needs a single fixed key.
  static const cacheKey = 'current';
}
