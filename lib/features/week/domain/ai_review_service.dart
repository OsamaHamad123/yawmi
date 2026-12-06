/// Asks Claude (the `weekly-review` Edge Function) to write this week's
/// review now, instead of waiting for Friday's scheduled run.
abstract interface class AiReviewService {
  Future<AiReviewResult> requestReview();
}

enum AiReviewResult {
  /// A review was written (and maybe a few tasks for next week).
  written,

  /// Claude already reviewed this week: nothing changed.
  alreadyReviewed,

  /// Offline, or the server/Claude failed. Nothing was written.
  failed,
}
