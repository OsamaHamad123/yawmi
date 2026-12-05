import '../../../core/storage/local_store.dart';
import '../../../core/utils/dates.dart';
import '../domain/day_ritual.dart';

/// [ShutdownLog] in the `settings` box: one key holding the newest logical
/// date whose shutdown was done. Dates are `yyyy-MM-dd`, so string order is
/// date order and nothing piles up. Readable from the background isolate
/// (the 21:30 nudge is rebuilt there too).
class LocalShutdownLog implements ShutdownLog {
  LocalShutdownLog(this._store);

  final LocalStore _store;

  static const key = 'ritual.shutdown.last';

  @override
  bool isDone(DateTime logicalDate) {
    final last = _store.getString(key);
    return last != null && last.compareTo(Dates.key(logicalDate)) >= 0;
  }

  @override
  Future<void> markDone(DateTime logicalDate) async {
    final k = Dates.key(logicalDate);
    final last = _store.getString(key);
    if (last == null || last.compareTo(k) < 0) await _store.setString(key, k);
  }
}
