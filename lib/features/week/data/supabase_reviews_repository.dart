import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/storage/local_store.dart';
import '../../../core/utils/dates.dart';
import '../../auth/domain/auth_repository.dart';
import '../domain/reviews_repository.dart';
import '../domain/weekly_review.dart';

class SupabaseReviewsRepository implements ReviewsRepository {
  SupabaseReviewsRepository(this._client, this._store, this._auth);

  final SupabaseClient _client;
  final LocalStore _store;
  final AuthRepository _auth;
  static const _box = 'reviews';

  @override
  WeeklyReview? cached(DateTime weekStart) {
    final json = _store.get(_box, Dates.key(weekStart));
    return json == null ? null : WeeklyReview.fromJson(json);
  }

  @override
  Future<WeeklyReview?> refresh(DateTime weekStart) async {
    final uid = _auth.userId;
    if (uid == null) return cached(weekStart);
    final key = Dates.key(weekStart);
    try {
      final row = await _client
          .from('weekly_reviews')
          .select('user_id, week_start, summary, wins, next_focus, written_by')
          .eq('user_id', uid)
          .eq('week_start', key)
          .maybeSingle();
      if (row == null) {
        await _store.delete(_box, key);
        return null;
      }
      final review = WeeklyReview.fromJson(row);
      await _store.put(_box, key, review.toJson());
      return review;
    } catch (_) {
      return cached(weekStart);
    }
  }
}
