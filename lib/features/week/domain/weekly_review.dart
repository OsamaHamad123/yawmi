import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/dates.dart';

part 'weekly_review.freezed.dart';
part 'weekly_review.g.dart';

/// Claude's Friday review of a week (`weekly_reviews`). Read-only in the app.
/// Cache: LocalStore box `reviews`, key = `Dates.key(weekStart)`.
@freezed
abstract class WeeklyReview with _$WeeklyReview {
  const factory WeeklyReview({
    required String userId,
    @DateOnlyConverter() required DateTime weekStart,
    String? summary,
    String? wins,
    String? nextFocus,
    @Default('claude') String writtenBy,
  }) = _WeeklyReview;

  factory WeeklyReview.fromJson(Map<String, dynamic> json) => _$WeeklyReviewFromJson(json);
}
