import 'week_focus.dart';

/// The weekly focus (H6 planning ritual → H1 "تركيز الأسبوع").
/// Offline-first: cache now, sync in the background.
abstract interface class WeekFocusRepository {
  /// The plan of the week starting on [weekStart], if one was made.
  WeekFocus? cached(DateTime weekStart);

  /// Fetches that week's plan from Supabase. Falls back to cache offline
  /// (or while the migration is not applied).
  Future<WeekFocus?> refresh(DateTime weekStart);

  /// Saves [itemIds] (at most 3, order kept) as the focus of [weekStart].
  Future<void> save(DateTime weekStart, List<String> itemIds);
}
