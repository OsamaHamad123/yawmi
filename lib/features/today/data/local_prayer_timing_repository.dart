import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/utils/dates.dart';
import '../domain/prayer_timing_repository.dart';

/// Device-only late marks: `settings` box, key `today.late.<yyyy-MM-dd>`,
/// value `{"late": ["fajr", ...]}`. Not in any synced box on purpose (see
/// [PrayerTimingRepository]).
class LocalPrayerTimingRepository implements PrayerTimingRepository {
  LocalPrayerTimingRepository(this._store);

  final LocalStore _store;
  static const _box = 'settings';

  static String keyFor(DateTime date) => 'today.late.${Dates.key(date)}';

  @override
  Set<Prayer> lateOn(DateTime date) {
    final raw = _store.get(_box, keyFor(date))?['late'];
    if (raw is! List) return {};
    return {
      for (final name in raw) ...Prayer.values.where((p) => p.name == name),
    };
  }

  @override
  Future<void> setLate(DateTime date, Prayer prayer, {required bool late}) {
    final next = lateOn(date);
    final changed = late ? next.add(prayer) : next.remove(prayer);
    if (!changed) return Future.value();
    if (next.isEmpty) return _store.delete(_box, keyFor(date));
    return _store.put(_box, keyFor(date), {
      'late': [for (final p in next) p.name],
    });
  }
}
