import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/dates.dart';

part 'monthly_review.freezed.dart';
part 'monthly_review.g.dart';

/// I4: one month's review. Row of `monthly_reviews` (migration
/// 20261209000300). Cache box `monthly_reviews`, key = `Dates.key(month)`.
///
/// The month's numbers are not part of the row: they are recomputed from
/// `days` / `expenses` / `wins` (see `MonthNumbers`), so they never drift.
// makeCollectionsUnmodifiable: false: same freezed/compiler issue as DayLog.
@Freezed(makeCollectionsUnmodifiable: false)
abstract class MonthlyReview with _$MonthlyReview {
  const factory MonthlyReview({
    required String userId,

    /// First day of the month.
    @DateOnlyConverter() required DateTime month,

    /// `areas.id` -> 1..10, for the areas active that month. A missing key
    /// = not rated (not zero).
    @Default(<String, int>{}) Map<String, int> ratings,

    /// «أهم حاجة نجحت», at most [maxText] characters.
    String? best,

    /// «تعديل واحد», at most [maxText] characters.
    String? oneChange,
  }) = _MonthlyReview;

  const MonthlyReview._();

  factory MonthlyReview.fromJson(Map<String, dynamic> json) => _$MonthlyReviewFromJson(json);

  /// Matches the server check constraints.
  static const maxText = 300;
  static const minRating = 1;
  static const maxRating = 10;

  static DateTime monthOf(DateTime d) => DateTime(d.year, d.month);

  String get cacheKey => Dates.key(month);

  bool get isEmpty =>
      ratings.isEmpty && (best ?? '').trim().isEmpty && (oneChange ?? '').trim().isEmpty;

  /// Average rating, or null when nothing was rated.
  double? get averageRating =>
      ratings.isEmpty ? null : ratings.values.fold<int>(0, (a, b) => a + b) / ratings.length;
}
