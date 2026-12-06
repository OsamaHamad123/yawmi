import 'work_client.dart';
import 'work_session.dart';

/// Clients and their logged hours. Small lists: cached whole on the device
/// and pulled whole from the server, like receivables.
abstract interface class WorkHoursRepository {
  String get userId;

  /// Fires after the cached clients or sessions change. Bursty.
  Stream<void> get changes;

  List<WorkClient> cachedClients();

  List<WorkSession> cachedSessions();

  /// Keeps the cache when offline or before the migration is applied.
  Future<void> refresh();

  Future<void> saveClient(WorkClient client);

  Future<void> saveSession(WorkSession session);

  Future<void> deleteSession(String id);
}

/// The one running timer, device-only (a phone thing, like the focus
/// timer): which client and since when.
abstract interface class WorkTimerStore {
  ({String clientId, DateTime startedAt})? read();

  Future<void> start(String clientId, DateTime at);

  /// Set by the notification's stop button when the app was not running:
  /// the session is saved from it on the next app start.
  DateTime? stoppedAt();

  Future<void> markStopped(DateTime at);

  /// When the running timer was paused (a break); null = counting.
  DateTime? pausedAt();

  Future<void> pause(DateTime at);

  /// Ends a break: the start moves forward by the break's length, so the
  /// elapsed time (and Android's chronometer) leaves the break out.
  Future<void> resume(DateTime at);

  /// Clears the timer and any pending stop.
  Future<void> clear();
}
