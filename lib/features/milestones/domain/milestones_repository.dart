import '../../../core/models/day_log.dart';
import 'milestone_detector.dart';

/// What the milestone detector reads (the device cache only: no network)
/// and which milestones were already shown on this device.
abstract interface class MilestonesRepository {
  /// Fires when cached days / expenses change. Bursty: debounce.
  Stream<void> get changes;

  List<DayLog> cachedDays();

  /// Dates of the cached expenses (one per expense).
  List<DateTime> cachedExpenseDates();

  /// Gym days per week the user aims for (onboarding targets).
  int get gymTarget;

  /// Milestones whose card was already shown (or dismissed).
  Set<MilestoneId> seen();

  Future<void> markSeen(Iterable<MilestoneId> ids);
}
