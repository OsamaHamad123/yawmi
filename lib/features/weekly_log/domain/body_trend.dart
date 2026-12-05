import '../../../core/utils/dates.dart';
import 'weekly_log_models.dart';

/// When the monthly body check-in (G3) is asked.
///
/// Decision: the FIRST Friday check-in of a month, i.e. the week whose
/// Friday falls on day 1..7. It lines up with the plans' other monthly
/// rituals ("أول جمعة في الشهر" in the content plan, "أول سبت" in tech),
/// and a weigh-in on the same weekday each month is comparable. The month
/// is the Friday's month, so a Saturday check-in of the same week still
/// files under it.
abstract final class BodySchedule {
  /// Friday of the Sunday-based program week starting [weekStart].
  static DateTime fridayOf(DateTime weekStart) => Dates.addDays(weekStart, 5);

  /// First day of the month the week's body check-in belongs to.
  static DateTime monthOf(DateTime weekStart) {
    final f = fridayOf(weekStart);
    return DateTime(f.year, f.month);
  }

  static bool isBodyWeek(DateTime weekStart) => fridayOf(weekStart).day <= 7;
}

/// One metric's latest value and its change since the previous reading.
class BodyMetricTrend {
  const BodyMetricTrend({required this.latest, this.delta, required this.series});

  final num latest;

  /// latest - previous reading of this metric; null when it is the first.
  final num? delta;

  /// Up to [BodyTrend.seriesLength] readings, oldest first.
  final List<num> series;
}

/// The Stats card's numbers: per metric, months without a value are
/// skipped (every field is optional).
class BodyTrend {
  const BodyTrend({this.weight, this.waist, this.energy});

  factory BodyTrend.of(List<BodyCheckin> rows) {
    final sorted = [...rows]..sort((a, b) => a.month.compareTo(b.month));
    return BodyTrend(
      weight: _metric(sorted.map((r) => r.weightKg)),
      waist: _metric(sorted.map((r) => r.waistCm)),
      energy: _metric(sorted.map((r) => r.energy)),
    );
  }

  static const seriesLength = 6;

  final BodyMetricTrend? weight;
  final BodyMetricTrend? waist;
  final BodyMetricTrend? energy;

  bool get isEmpty => weight == null && waist == null && energy == null;

  static BodyMetricTrend? _metric(Iterable<num?> values) {
    final all = values.whereType<num>().toList();
    if (all.isEmpty) return null;
    final latest = all.last;
    final delta = all.length < 2 ? null : _round1(latest - all[all.length - 2]);
    final from = all.length > seriesLength ? all.length - seriesLength : 0;
    return BodyMetricTrend(latest: latest, delta: delta, series: all.sublist(from));
  }

  /// 82.4 - 81.1 is 1.3000000000000114 in doubles.
  static num _round1(num v) {
    final r = (v * 10).round() / 10;
    return r == r.roundToDouble() ? r.toInt() : r;
  }
}
