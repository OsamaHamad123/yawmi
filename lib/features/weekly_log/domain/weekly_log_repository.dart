import 'weekly_log_models.dart';

/// Area counters (K1), wins (K5) and body check-ins (G3): small, per-user
/// tables, cached whole on the device and pulled whole from the server.
abstract interface class WeeklyLogRepository {
  /// Fires after any of the three caches changes. Bursty: debounce.
  Stream<void> get changes;

  List<AreaCounterEntry> cachedCounters();

  List<WinEntry> cachedWins();

  List<BodyCheckin> cachedBody();

  /// Pulls the three tables. Keeps the cache when offline or when the
  /// server does not have them yet (migration not applied).
  Future<void> refresh();

  /// Optimistic upsert of one area's numbers for one week.
  Future<void> saveCounters(AreaCounterEntry entry);

  /// Makes [texts] (in order, at most 3, blanks ignored) the wins of the
  /// week starting [weekStart]: edits rows in place, adds or deletes the
  /// difference.
  Future<void> replaceWins(DateTime weekStart, List<String> texts);

  /// Optimistic upsert of one month's body check-in.
  Future<void> saveBody(BodyCheckin body);
}
