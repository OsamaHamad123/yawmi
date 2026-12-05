import '../../../core/models/day_log.dart';

/// Read-only access to `days` (Today owns writing them).
abstract interface class StatsRepository {
  /// Cached days in [from]..[to] (inclusive local dates).
  List<DayLog> cachedDays(DateTime from, DateTime to);

  /// Pulls the range from Supabase, merges into the cache, returns the cached
  /// range. Falls back to the cache when offline.
  Future<List<DayLog>> refreshDays(DateTime from, DateTime to);
}
