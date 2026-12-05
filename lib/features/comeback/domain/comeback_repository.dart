import '../../../core/models/day_log.dart';
import 'comeback.dart';

/// Reads what was logged (device cache) and keeps the comeback-week flag on
/// the device. The halved targets are local on purpose: the week is a
/// temporary mood, not a change of plan worth syncing.
abstract interface class ComebackRepository {
  List<DayLog> cachedDays();

  List<DateTime> cachedExpenseDates();

  /// The user's normal targets (onboarding): Quran pages per day and gym
  /// days per week.
  ({int quranPages, int gymDays}) targets();

  ComebackWeek? week();

  Future<void> startWeek(DateTime on);

  Future<void> endWeek();

  /// Key (`yyyy-MM-dd`) of the last-logged date whose gap was answered.
  String? answeredFor();

  Future<void> setAnsweredFor(String key);
}
