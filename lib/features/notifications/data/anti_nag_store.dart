import '../../../core/storage/local_store.dart';
import '../../../core/utils/dates.dart';
import '../domain/anti_nag.dart';

/// [NagRecord]s in the `settings` box, one key per kind:
/// `nag.<kind>` → `{"answered": ["2026-12-10", ...], "since": "2026-12-06"}`.
/// Device-only, like the notification prefs themselves.
class AntiNagStore {
  AntiNagStore(this._store);

  final LocalStore _store;

  /// Enough history for a 5-day streak, nothing more.
  static const _keep = 10;

  static String key(NagKind k) => 'nag.${k.name}';

  NagRecord read(NagKind k) {
    final raw = _store.get('settings', key(k));
    if (raw == null) return const NagRecord();
    final answered = raw['answered'];
    return NagRecord(
      answered: answered is List ? answered.map((e) => e.toString()).toSet() : const {},
      since: raw['since'] as String?,
    );
  }

  Future<void> _write(NagKind k, NagRecord r) {
    final answered = r.answered.toList()..sort();
    return _store.put('settings', key(k), {
      'answered': answered.length > _keep ? answered.sublist(answered.length - _keep) : answered,
      'since': r.since,
    });
  }

  /// Starts counting at [from] if not counting yet.
  Future<void> ensureSince(NagKind k, DateTime from) async {
    final r = read(k);
    if (r.since == null) await _write(k, NagRecord(answered: r.answered, since: Dates.key(from)));
  }

  /// Forget past ignores: count again from [from] ("keep it", turned off).
  Future<void> restartFrom(NagKind k, DateTime from) =>
      _write(k, NagRecord(answered: read(k).answered, since: Dates.key(from)));

  Future<void> markAnswered(NagKind k, DateTime day) async {
    final r = read(k);
    final key = Dates.key(day);
    if (r.answered.contains(key)) return;
    await _write(k, NagRecord(answered: {...r.answered, key}, since: r.since));
  }
}
