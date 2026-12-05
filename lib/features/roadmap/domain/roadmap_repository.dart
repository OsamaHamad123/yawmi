import 'item_status.dart';
import 'roadmap_item.dart';

/// Roadmap items (shared seed data) + the user's progress on each item.
/// Shared by the Week and Roadmap features.
abstract interface class RoadmapRepository {
  /// Cached items sorted by area, kind, period, sort (empty before first sync).
  List<RoadmapItem> cachedItems();

  /// Fetches all ~345 items, replaces the cache. Falls back to cache offline.
  Future<List<RoadmapItem>> refreshItems();

  /// Cached status per item id (missing = todo).
  Map<String, ItemStatus> cachedProgress();

  /// Fetches the user's `item_progress` rows. Falls back to cache offline.
  Future<Map<String, ItemStatus>> refreshProgress();

  /// Fires after the cached progress changed (a tap on any screen or a
  /// refresh), so the Week and Roadmap tabs stay in sync while both alive.
  Stream<void> get progressChanges;

  /// Optimistic: cache now, sync to Supabase in the background.
  Future<void> setStatus(String itemId, ItemStatus status);
}
