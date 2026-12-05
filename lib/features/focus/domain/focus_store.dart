import 'focus_session.dart';

/// Device-only persistence of the focus timer (no server table: a session
/// only reaches Supabase as `days.focus_sessions + 1` when it finishes).
abstract interface class FocusStore {
  /// The current session (running, paused, or completed-not-yet-cleared).
  FocusSession? load();

  Future<void> save(FocusSession session);

  Future<void> clear();

  /// The distraction notepad (E3), oldest first. Kept across sessions until
  /// cleared.
  List<String> distractions();

  Future<void> addDistraction(String line);

  Future<void> clearDistractions();
}
