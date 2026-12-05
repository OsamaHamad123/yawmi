import 'weekly_review.dart';

/// Read-only access to Claude's weekly reviews.
abstract interface class ReviewsRepository {
  WeeklyReview? cached(DateTime weekStart);

  /// Fetches the review of [weekStart] (null if none). Falls back to cache.
  Future<WeeklyReview?> refresh(DateTime weekStart);
}
