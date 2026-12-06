import '../../../core/storage/local_store.dart';
import '../domain/work_hours_repository.dart';

/// `settings` key `work.timer` = `<clientId>|<ISO start, UTC>`, plus
/// `work.timer.stop` while a background stop waits to be saved.
class LocalWorkTimerStore implements WorkTimerStore {
  LocalWorkTimerStore(this._store);

  final LocalStore _store;

  static const key = 'work.timer';

  /// ISO time the notification's stop button was pressed (app closed).
  static const stopKey = 'work.timer.stop';

  /// ISO time the running timer was paused.
  static const pauseKey = 'work.timer.pause';

  @override
  ({String clientId, DateTime startedAt})? read() {
    final raw = _store.getString(key);
    if (raw == null) return null;
    final i = raw.indexOf('|');
    if (i <= 0) return null;
    final at = DateTime.tryParse(raw.substring(i + 1));
    if (at == null) return null;
    return (clientId: raw.substring(0, i), startedAt: at.toLocal());
  }

  @override
  Future<void> start(String clientId, DateTime at) =>
      _store.setString(key, '$clientId|${at.toUtc().toIso8601String()}');

  @override
  DateTime? stoppedAt() => DateTime.tryParse(_store.getString(stopKey) ?? '')?.toLocal();

  @override
  Future<void> markStopped(DateTime at) => _store.setString(stopKey, at.toUtc().toIso8601String());

  @override
  DateTime? pausedAt() => DateTime.tryParse(_store.getString(pauseKey) ?? '')?.toLocal();

  @override
  Future<void> pause(DateTime at) async {
    if (read() == null || pausedAt() != null) return;
    await _store.setString(pauseKey, at.toUtc().toIso8601String());
  }

  @override
  Future<void> resume(DateTime at) async {
    final t = read();
    final paused = pausedAt();
    if (t == null || paused == null) return;
    final pause = at.difference(paused);
    await start(t.clientId, t.startedAt.add(pause.isNegative ? Duration.zero : pause));
    await _store.delete('settings', pauseKey);
  }

  @override
  Future<void> clear() async {
    await _store.delete('settings', key);
    await _store.delete('settings', stopKey);
    await _store.delete('settings', pauseKey);
  }
}
