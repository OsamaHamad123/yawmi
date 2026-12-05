import 'package:equatable/equatable.dart';

import '../../../core/l10n/digits.dart';
import '../../../core/l10n/week_strings.dart';
import 'week_log_stats.dart';
import 'weekly_review.dart';

/// When the Week tab offers the Friday check-in: Thursday from 18:00, all
/// of Friday and Saturday (the last day of a Sunday→Saturday week).
abstract final class CheckinWindow {
  static const thursdayEveningHour = 18;

  static bool isOpen(DateTime now) => switch (now.weekday) {
    DateTime.thursday => now.hour >= thursdayEveningHour,
    DateTime.friday || DateTime.saturday => true,
    _ => false,
  };
}

/// The answers of one weekly check-in, plus the auto-filled numbers.
class WeeklyCheckin extends Equatable {
  const WeeklyCheckin({
    required this.weekStart,
    required this.stats,
    required this.itemsDone,
    required this.itemsTotal,
    this.wins = const ['', '', ''],
    this.obstacles = '',
    this.obstacleTags = const [],
    this.focus = const [],
  });

  final DateTime weekStart;
  final WeekLogStats stats;
  final int itemsDone;
  final int itemsTotal;

  /// K5: exactly [maxWins] slots, blank = not filled.
  final List<String> wins;
  final String obstacles;

  /// Quick picks for "what got in the way" (النوم، الشغل…).
  final List<String> obstacleTags;

  /// 1–3 picks for next week (roadmap item titles).
  final List<String> focus;

  static const maxWins = 3;

  /// The filled wins, trimmed, in order.
  List<String> get winLines => [
    for (final w in wins)
      if (w.trim().isNotEmpty) w.trim(),
  ];

  /// The numbers as one line, e.g. "الصلاة: ٢٨ من ٣٥ بوقتها · القرآن: ٩ صفحات…".
  String numbersLine() {
    final s = stats;
    final avg = s.averageBedtime;
    return [
      '${WeekStrings.rowPrayers}: ${WeekStrings.prayersOnTime(s.prayersDone, s.prayersPossible)}',
      '${WeekStrings.rowQuran}: ${WeekStrings.quranLine(s.quranPages, s.quranDays)}',
      '${WeekStrings.rowGym}: ${WeekStrings.gymLine(s.gymSessions)}',
      '${WeekStrings.rowSleep}: ${avg == null ? WeekStrings.sleepNone : WeekStrings.sleepAvg(formatClock(avg))}',
      if (itemsTotal > 0)
        '${WeekStrings.rowItems}: ${WeekStrings.itemsLine(itemsDone, itemsTotal)}',
    ].join(' · ');
  }

  /// Maps the check-in onto the existing `weekly_reviews` columns (no schema
  /// change): summary = numbers + what got in the way, wins, next_focus.
  /// The Friday Claude assistant reads the same row.
  WeeklyReview toReview(String userId) {
    final blockers = [
      ...obstacleTags,
      if (obstacles.trim().isNotEmpty) obstacles.trim(),
    ].join('، ');
    return WeeklyReview(
      userId: userId,
      weekStart: weekStart,
      summary: [
        numbersLine(),
        if (blockers.isNotEmpty) '${WeekStrings.gotInTheWay}: $blockers',
      ].join('\n'),
      wins: winLines.isEmpty ? null : winLines.join('\n'),
      nextFocus: focus.isEmpty ? null : focus.map((f) => '• $f').join('\n'),
      writtenBy: 'user',
    );
  }

  /// Night-axis minutes → "١:١٠" (12-hour, no am/pm: it's a bedtime).
  static String formatClock(int nightMinutes) {
    final t = WeekLogStats.clockOf(nightMinutes);
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    return arNum('$h:${t.minute.toString().padLeft(2, '0')}');
  }

  WeeklyCheckin copyWith({
    List<String>? wins,
    String? obstacles,
    List<String>? obstacleTags,
    List<String>? focus,
  }) => WeeklyCheckin(
    weekStart: weekStart,
    stats: stats,
    itemsDone: itemsDone,
    itemsTotal: itemsTotal,
    wins: wins ?? this.wins,
    obstacles: obstacles ?? this.obstacles,
    obstacleTags: obstacleTags ?? this.obstacleTags,
    focus: focus ?? this.focus,
  );

  @override
  List<Object?> get props => [
    weekStart,
    stats,
    itemsDone,
    itemsTotal,
    wins,
    obstacles,
    obstacleTags,
    focus,
  ];
}
