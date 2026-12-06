import 'package:equatable/equatable.dart';

import '../../../core/models/day_log.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/utils/dates.dart';
import '../../today/domain/prayer_status.dart';

/// One card of the nightly catch-up: something not logged today.
sealed class CatchUpItem extends Equatable {
  const CatchUpItem();
}

/// A prayer whose time came and that isn't logged.
final class CatchUpPrayer extends CatchUpItem {
  const CatchUpPrayer(this.prayer);
  final Prayer prayer;
  @override
  List<Object?> get props => [prayer];
}

/// No Quran pages yet; "yes" adds [usualPages].
final class CatchUpQuran extends CatchUpItem {
  const CatchUpQuran(this.usualPages);
  final int usualPages;
  @override
  List<Object?> get props => [usualPages];
}

/// Gym day, gym not logged.
final class CatchUpGym extends CatchUpItem {
  const CatchUpGym();
  @override
  List<Object?> get props => const [];
}

/// No wake time; [usual] (minutes after midnight) is the one-tap answer,
/// null when there is no history to guess from.
final class CatchUpWake extends CatchUpItem {
  const CatchUpWake(this.usual);
  final int? usual;
  @override
  List<Object?> get props => [usual];
}

/// The day's main task is set and not done.
final class CatchUpMainTask extends CatchUpItem {
  const CatchUpMainTask(this.task);
  final String task;
  @override
  List<Object?> get props => [task];
}

/// Pure rules: what the catch-up asks, in order (prayers → Quran → gym →
/// wake → main task), and the "usual" answers it offers.
abstract final class CatchUpPlan {
  static List<CatchUpItem> build({
    required DayLog day,
    required Map<Prayer, PrayerStatus> statuses,
    required bool gymDay,
    required int usualPages,
    int? usualWake,
  }) => [
    for (final p in Prayer.values)
      if (statuses[p] == PrayerStatus.due || statuses[p] == PrayerStatus.missed) CatchUpPrayer(p),
    if (day.quranPages == 0) CatchUpQuran(usualPages < 1 ? 1 : usualPages),
    if (gymDay && !day.gym) const CatchUpGym(),
    if (day.wakeAt == null) CatchUpWake(usualWake),
    if (day.mainTask case final task? when !day.mainTaskDone) CatchUpMainTask(task),
  ];

  /// The most common non-zero page count of recent days (ties → the larger),
  /// else [fallback] (the daily target).
  static int usualPages(Iterable<int> recent, {required int fallback}) {
    final counts = <int, int>{};
    for (final n in recent) {
      if (n > 0) counts[n] = (counts[n] ?? 0) + 1;
    }
    if (counts.isEmpty) return fallback;
    final best = counts.entries.reduce(
      (a, b) => b.value > a.value || (b.value == a.value && b.key > a.key) ? b : a,
    );
    return best.key;
  }

  /// Median of recent wake times (`HH:mm:ss`), rounded to 5 minutes, in
  /// minutes after midnight. Null with no history.
  static int? usualTime(Iterable<String?> recent) {
    final mins = [
      for (final v in recent)
        if (Dates.parseTime(v) case final t?) t.hour * 60 + t.minute,
    ]..sort();
    if (mins.isEmpty) return null;
    final mid = mins.length ~/ 2;
    final median = mins.length.isOdd ? mins[mid] : (mins[mid - 1] + mins[mid]) ~/ 2;
    return roundTo5(median);
  }

  static int roundTo5(int minutes) => ((minutes + 2) ~/ 5 * 5) % (24 * 60);
}
