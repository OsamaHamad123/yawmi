/// Asks Claude to write this week's review now instead of waiting for
/// Friday. The request is queued (`ai_requests`) and a Claude Code
/// scheduled task on the owner's plan writes the review within ~2 hours;
/// the app never calls the paid API.
abstract interface class AiReviewService {
  Future<AiReviewResult> requestReview(DateTime weekStart);

  /// True while a request for [weekStart] waits to be picked up.
  Future<bool> isRequested(DateTime weekStart);
}

enum AiReviewResult {
  /// Queued (or already was): the review shows up within a couple of hours.
  queued,

  /// Offline or the server refused. Nothing was queued.
  failed,
}
