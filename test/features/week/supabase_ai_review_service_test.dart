import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/features/week/data/supabase_ai_review_service.dart';
import 'package:yawmi/features/week/domain/ai_review_service.dart';

void main() {
  test('asking twice is still "queued"; other errors fail', () {
    expect(SupabaseAiReviewService.outcome('23505'), AiReviewResult.queued);
    expect(SupabaseAiReviewService.outcome('42501'), AiReviewResult.failed);
    expect(SupabaseAiReviewService.outcome(null), AiReviewResult.failed);
  });
}
