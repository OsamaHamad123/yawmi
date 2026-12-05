import '../../../core/models/day_log.dart';

/// Read/write access to one `days` row per local date (offline-first).
abstract interface class DayRepository {
  /// Cached log for [date], or an empty log when nothing is cached yet.
  /// Synchronous so Today can paint its first frame from cache.
  DayLog cachedDay(DateTime date);

  /// Pulls the row from Supabase and merges it into the cache.
  /// Falls back to the cache when offline or when local edits are pending.
  Future<DayLog> fetchDay(DateTime date);

  /// Writes the cache immediately, then queues the upsert to Supabase.
  Future<void> saveDay(DayLog day);

  /// One-time fold of the device-only late marks of v2.0 (settings keys
  /// `today.late.<date>`) into the day rows, then deletes the keys.
  /// Idempotent. Returns how many dates were folded.
  Future<int> migrateLegacyLateMarks();
}
