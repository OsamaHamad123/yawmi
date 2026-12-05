import 'package:equatable/equatable.dart';

import '../../../../core/l10n/week_strings.dart';
import '../../domain/weekly_checkin.dart';
import '../../domain/weekly_review.dart';

/// A next-week roadmap item that can become a focus pick.
class FocusOption extends Equatable {
  const FocusOption({required this.title, required this.areaId});

  final String title;
  final String areaId;

  @override
  List<Object?> get props => [title, areaId];
}

enum CheckinStatus { loading, editing, saving, saved, error }

class CheckinState extends Equatable {
  const CheckinState({
    this.status = CheckinStatus.loading,
    this.step = 0,
    this.week = 1,
    this.checkin,
    this.focusOptions = const [],
    this.claudeReview,
  });

  static const steps = 4;
  static const maxFocus = 3;

  final CheckinStatus status;

  /// 0..3: numbers, wins, what got in the way, next week's focus.
  final int step;

  /// Program week being reviewed.
  final int week;
  final WeeklyCheckin? checkin;
  final List<FocusOption> focusOptions;

  /// Claude's review of this week, if it already exists. Shown on step 4;
  /// the check-in then does not write over it (one row per week).
  final WeeklyReview? claudeReview;

  bool get isLast => step == steps - 1;

  /// One-tap lines for step 2, from the numbers (never a blame line).
  List<String> get winSuggestions {
    final c = checkin;
    if (c == null) return const [];
    final s = c.stats;
    return [
      if (s.fajrDays > 0) WeekStrings.fajrDays(s.fajrDays, s.daysElapsed),
      if (s.neverMissedPrayersTwice) WeekStrings.neverMissedTwicePrayers,
      if (s.neverMissedQuranTwice) WeekStrings.neverMissedTwiceQuran,
      if (c.itemsDone > 0) WeekStrings.itemsDoneWin(c.itemsDone),
      if (s.gymSessions > 0) '${WeekStrings.rowGym}: ${WeekStrings.gymLine(s.gymSessions)}',
    ];
  }

  CheckinState copyWith({CheckinStatus? status, int? step, WeeklyCheckin? checkin}) => CheckinState(
    status: status ?? this.status,
    step: step ?? this.step,
    week: week,
    checkin: checkin ?? this.checkin,
    focusOptions: focusOptions,
    claudeReview: claudeReview,
  );

  @override
  List<Object?> get props => [status, step, week, checkin, focusOptions, claudeReview];
}
