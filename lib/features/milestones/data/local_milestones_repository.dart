import '../../../core/models/day_log.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/utils/dates.dart';
import '../domain/milestone_detector.dart';
import '../domain/milestones_repository.dart';

/// Reads the `days` / `expenses` cache directly (milestones never pull:
/// whatever Today, Stats and Money cached is enough) and keeps the shown
/// ids in the `settings` box, so each card shows once per device.
class LocalMilestonesRepository implements MilestonesRepository {
  LocalMilestonesRepository(this._store, {int Function()? gymTarget})
    : _gymTarget = gymTarget ?? (() => 3);

  final LocalStore _store;
  final int Function() _gymTarget;

  static const seenKey = 'milestones_seen';

  @override
  late final Stream<void> changes = _store.watch(const ['days', 'expenses']);

  @override
  List<DayLog> cachedDays() => _store.values('days').map(DayLog.fromJson).toList();

  @override
  List<DateTime> cachedExpenseDates() => [
    for (final e in _store.values('expenses'))
      if (e['date'] case final String date) Dates.parse(date),
  ];

  @override
  int get gymTarget => _gymTarget();

  @override
  Set<MilestoneId> seen() {
    final raw = _store.get('settings', seenKey)?['v'];
    if (raw is! List) return {};
    final byName = MilestoneId.values.asNameMap();
    return {for (final name in raw) ?byName[name]};
  }

  @override
  Future<void> markSeen(Iterable<MilestoneId> ids) => _store.put('settings', seenKey, {
    'v': {...seen(), ...ids}.map((i) => i.name).toList(),
  });
}
