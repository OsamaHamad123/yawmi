import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../domain/ai_review_service.dart';

/// Calls the `weekly-review` Edge Function as the signed-in user (the
/// SDK sends the session's JWT; the function runs under RLS).
class SupabaseAiReviewService implements AiReviewService {
  SupabaseAiReviewService(this._client);

  final SupabaseClient _client;
  static const _function = 'weekly-review';

  @override
  Future<AiReviewResult> requestReview() async {
    try {
      final res = await _client.functions.invoke(_function, body: const <String, Object>{});
      return parse(res.data);
    } catch (e) {
      debugPrint('weekly-review failed: $e');
      return AiReviewResult.failed;
    }
  }

  /// The function answers `{reviewed: true, ...}` or `{skipped: "..."}`.
  @visibleForTesting
  static AiReviewResult parse(Object? data) {
    if (data is! Map) return AiReviewResult.failed;
    if (data['reviewed'] == true) return AiReviewResult.written;
    if (data['skipped'] == 'already reviewed') return AiReviewResult.alreadyReviewed;
    return AiReviewResult.failed;
  }
}
