import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/utils/dates.dart';

/// Which logged prayers were prayed late (after the next prayer's adhan).
///
/// The `days` table only has a boolean per prayer, so "late" lives on the
/// device for now and never touches sync: the server row stays exactly as
/// before, and an old app version (or the Friday assistant) reads it fine.
// TODO(migration): add per-prayer status columns to `days` (02-features B2,
// e.g. `fajr_status text check (fajr_status in ('on_time','late'))`, keeping
// the booleans derived), then move this into DayLog and sync it. Until then
// late marks are per-device and are wiped on sign-out with the cache.
abstract interface class PrayerTimingRepository {
  /// Prayers marked late on [date] (local date).
  Set<Prayer> lateOn(DateTime date);

  /// Marks / unmarks [prayer] on [date] as late.
  Future<void> setLate(DateTime date, Prayer prayer, {required bool late});
}

/// In-memory version (tests, and the cubit's default when none is given).
class MemoryPrayerTimingRepository implements PrayerTimingRepository {
  final _marks = <String, Set<Prayer>>{};

  @override
  Set<Prayer> lateOn(DateTime date) => {...?_marks[Dates.key(date)]};

  @override
  Future<void> setLate(DateTime date, Prayer prayer, {required bool late}) async {
    final set = _marks.putIfAbsent(Dates.key(date), () => {});
    if (late) {
      set.add(prayer);
    } else {
      set.remove(prayer);
    }
  }
}
