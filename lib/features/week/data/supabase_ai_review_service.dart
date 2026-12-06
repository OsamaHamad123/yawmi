import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/utils/dates.dart';
import '../domain/ai_review_service.dart';

/// `ai_requests` rows of kind `weekly_review` (RLS: own rows only).
class SupabaseAiReviewService implements AiReviewService {
  SupabaseAiReviewService(this._client);

  final SupabaseClient _client;
  static const _table = 'ai_requests';
  static const _kind = 'weekly_review';

  @override
  Future<AiReviewResult> requestReview(DateTime weekStart) async {
    try {
      await _client.from(_table).insert({'kind': _kind, 'week_start': Dates.key(weekStart)});
      return AiReviewResult.queued;
    } on PostgrestException catch (e) {
      return outcome(e.code);
    } catch (e) {
      debugPrint('ai_requests insert failed: $e');
      return AiReviewResult.failed;
    }
  }

  @override
  Future<bool> isRequested(DateTime weekStart) async {
    try {
      final rows = await _client
          .from(_table)
          .select('id')
          .eq('kind', _kind)
          .eq('week_start', Dates.key(weekStart))
          .eq('status', 'pending')
          .limit(1);
      return rows.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// A unique violation (23505) means one is already open: same outcome.
  @visibleForTesting
  static AiReviewResult outcome(String? code) =>
      code == '23505' ? AiReviewResult.queued : AiReviewResult.failed;
}
