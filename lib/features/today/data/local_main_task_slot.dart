import '../../../core/storage/local_store.dart';
import '../../../core/utils/dates.dart';
import '../domain/main_task_slot.dart';

/// The picked [MainTaskSlot] in the `settings` box: one key holding
/// `yyyy-MM-dd|slot` for the newest day only (just the next reminder
/// matters, so nothing piles up). Device-only, like the reminder it drives;
/// readable from the background isolate that rebuilds notifications.
class LocalMainTaskSlot {
  LocalMainTaskSlot(this._store);

  final LocalStore _store;

  static const key = 'ritual.main_task_slot';

  MainTaskSlot? slotOn(DateTime day) {
    final v = _store.getString(key);
    if (v == null) return null;
    final i = v.indexOf('|');
    if (i < 0 || v.substring(0, i) != Dates.key(day)) return null;
    return MainTaskSlot.parse(v.substring(i + 1));
  }

  /// Null clears it (only when it belongs to [day]).
  Future<void> set(DateTime day, MainTaskSlot? slot) async {
    if (slot != null) return _store.setString(key, '${Dates.key(day)}|${slot.wire}');
    if (slotOn(day) != null) await _store.delete('settings', key);
  }
}
