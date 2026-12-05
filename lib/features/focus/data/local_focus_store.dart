import '../../../core/storage/local_store.dart';
import '../domain/focus_session.dart';
import '../domain/focus_store.dart';

/// [FocusStore] in the `settings` box (device-only, wiped on sign-out like
/// the rest of the cache). No new Hive box: one record + one list.
class LocalFocusStore implements FocusStore {
  LocalFocusStore(this._store);

  final LocalStore _store;

  static const _box = 'settings';
  static const sessionKey = 'focus.session';
  static const distractionsKey = 'focus.distractions';

  @override
  FocusSession? load() => FocusSession.fromJson(_store.get(_box, sessionKey));

  @override
  Future<void> save(FocusSession session) =>
      _store.put(_box, sessionKey, session.toJson());

  @override
  Future<void> clear() => _store.delete(_box, sessionKey);

  @override
  List<String> distractions() {
    final raw = _store.get(_box, distractionsKey)?['lines'];
    return raw is List ? [for (final l in raw) l.toString()] : const [];
  }

  @override
  Future<void> addDistraction(String line) =>
      _store.put(_box, distractionsKey, {
        'lines': [...distractions(), line],
      });

  @override
  Future<void> clearDistractions() => _store.delete(_box, distractionsKey);
}
