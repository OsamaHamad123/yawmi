import 'monthly_review.dart';

/// I4 monthly reviews: a tiny per-user table, cached whole on the device
/// and pulled whole from the server.
abstract interface class MonthlyReviewRepository {
  /// Fires after the cache changes. Bursty: debounce.
  Stream<void> get changes;

  /// Every cached review, any order.
  List<MonthlyReview> cached();

  /// Pulls the table. Keeps the cache when offline or when the server does
  /// not have the table yet (migration not applied).
  Future<void> refresh();

  /// Optimistic upsert of one month's review.
  Future<void> save(MonthlyReview review);
}
