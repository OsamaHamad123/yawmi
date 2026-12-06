import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/features/week/data/supabase_ai_review_service.dart';
import 'package:yawmi/features/week/domain/ai_review_service.dart';

void main() {
  test('maps the weekly-review function answers', () {
    AiReviewResult parse(Object? data) => SupabaseAiReviewService.parse(data);
    expect(
      parse({'user': 'u', 'week_start': '2026-12-06', 'reviewed': true, 'tasks_added': 2}),
      AiReviewResult.written,
    );
    expect(parse({'skipped': 'already reviewed'}), AiReviewResult.alreadyReviewed);
    expect(parse({'skipped': 'no review returned'}), AiReviewResult.failed);
    expect(parse({'error': 'boom'}), AiReviewResult.failed);
    expect(parse(null), AiReviewResult.failed);
  });
}
