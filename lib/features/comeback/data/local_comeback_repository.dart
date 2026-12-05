import '../../../core/models/day_log.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/utils/dates.dart';
import '../domain/comeback.dart';
import '../domain/comeback_repository.dart';

/// Comeback state in the `settings` box; logged data from the `days` and
/// `expenses` cache (no network: the gap is about this device's last use).
class LocalComebackRepository implements ComebackRepository {
  LocalComebackRepository(this._store, {({int quranPages, int gymDays}) Function()? targets})
    : _targets = targets ?? (() => (quranPages: 5, gymDays: 3));

  final LocalStore _store;
  final ({int quranPages, int gymDays}) Function() _targets;

  static const weekKey = 'comeback_week_start';
  static const answeredKey = 'comeback_answered_for';

  @override
  List<DayLog> cachedDays() => _store.values('days').map(DayLog.fromJson).toList();

  @override
  List<DateTime> cachedExpenseDates() => [
    for (final e in _store.values('expenses'))
      if (e['date'] case final String date) Dates.parse(date),
  ];

  @override
  ({int quranPages, int gymDays}) targets() => _targets();

  @override
  ComebackWeek? week() {
    final key = _store.getString(weekKey);
    final start = key == null ? null : DateTime.tryParse(key);
    return start == null ? null : ComebackWeek(Dates.dateOnly(start));
  }

  @override
  Future<void> startWeek(DateTime on) => _store.setString(weekKey, Dates.key(on));

  @override
  Future<void> endWeek() => _store.delete('settings', weekKey);

  @override
  String? answeredFor() => _store.getString(answeredKey);

  @override
  Future<void> setAnsweredFor(String key) => _store.setString(answeredKey, key);
}
