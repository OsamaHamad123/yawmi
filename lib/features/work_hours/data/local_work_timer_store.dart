import '../../../core/storage/local_store.dart';
import '../domain/work_hours_repository.dart';

/// `settings` key `work.timer` = `<clientId>|<ISO start, UTC>`.
class LocalWorkTimerStore implements WorkTimerStore {
  LocalWorkTimerStore(this._store);

  final LocalStore _store;

  static const key = 'work.timer';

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
  Future<void> clear() => _store.delete('settings', key);
}
