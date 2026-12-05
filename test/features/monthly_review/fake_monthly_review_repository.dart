import 'dart:async';

import 'package:yawmi/features/monthly_review/domain/monthly_review.dart';
import 'package:yawmi/features/monthly_review/domain/monthly_review_repository.dart';

/// In-memory [MonthlyReviewRepository].
class FakeMonthlyReviewRepository implements MonthlyReviewRepository {
  final reviews = <String, MonthlyReview>{};
  int refreshes = 0;
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  @override
  List<MonthlyReview> cached() => reviews.values.toList();

  @override
  Future<void> refresh() async => refreshes++;

  @override
  Future<void> save(MonthlyReview review) async {
    reviews[review.cacheKey] = review;
    _changes.add(null);
  }
}
