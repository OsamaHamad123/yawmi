import 'weekly_review.dart';

/// Weekly reviews: Claude's Friday review, or Osama's own check-in
/// (`written_by = 'user'`). One row per week (`user_id, week_start`).
abstract interface class ReviewsRepository {
  WeeklyReview? cached(DateTime weekStart);

  /// Fetches the review of [weekStart] (null if none). Falls back to cache.
  Future<WeeklyReview?> refresh(DateTime weekStart);

  /// Saves the user's check-in: cache now, upsert in the background.
  Future<void> saveUserReview(WeeklyReview review);
}
