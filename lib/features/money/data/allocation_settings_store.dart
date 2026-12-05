import '../../../core/storage/local_store.dart';
import '../domain/allocation.dart';

/// The income split percentages (J4), on the device only, like the monthly
/// limits: a personal plan, not data anyone else reads. The splits that
/// were confirmed are synced (in `income.allocation`); the rule is not.
class AllocationSettingsStore {
  AllocationSettingsStore(this._store);

  final LocalStore _store;

  static const _box = 'settings';
  static const key = 'money.allocation';

  AllocationSettings read() {
    final raw = _store.get(_box, key);
    return raw == null
        ? AllocationSettings.defaults
        : AllocationSettings.fromJson(raw);
  }

  Future<void> write(AllocationSettings settings) =>
      _store.put(_box, key, settings.toJson());
}
