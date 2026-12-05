import 'package:equatable/equatable.dart';

import '../../../../core/l10n/week_strings.dart';
import '../../../../core/program/area.dart';
import '../../../weekly_log/domain/checkin_extras.dart';
import '../../domain/task.dart';
import '../../domain/weekly_checkin.dart';
import '../../domain/weekly_review.dart';

/// A next-week roadmap item that can become a focus pick.
class FocusOption extends Equatable {
  const FocusOption({required this.id, required this.title, required this.areaId});

  /// `roadmap_items.id`: what the weekly plan (H6) stores.
  final String id;
  final String title;
  final String areaId;

  @override
  List<Object?> get props => [id, title, areaId];
}

enum CheckinStatus { loading, editing, saving, saved, error }

/// The check-in's steps. The flow is a list built per week (see
/// [CheckinState.stepKinds]), so an optional step is just one more entry:
/// it is left out when it has nothing to ask.
enum CheckinStep {
  numbers,
  wins,

  /// K1: weekly numbers of the active areas that have counters.
  counters,

  /// G3: monthly, on the first Friday of a month.
  body,
  obstacles,
  focus,

  /// H6: carry this week's open free tasks over to next week.
  carryOver;

  /// Steps that may be skipped with nothing filled ("تخطّي").
  bool get optional => this == counters || this == body || this == carryOver;
}

class CheckinState extends Equatable {
  const CheckinState({
    this.status = CheckinStatus.loading,
    this.step = 0,
    this.week = 1,
    this.checkin,
    this.focusOptions = const [],
    this.claudeReview,
    this.counterAreas = const [],
    this.bodyMonth,
    this.extras = const CheckinExtras(),
    this.carryOptions = const [],
    this.carry = const [],
  });

  static const maxFocus = 3;

  final CheckinStatus status;

  /// Index into [stepKinds].
  final int step;

  /// Program week being reviewed.
  final int week;
  final WeeklyCheckin? checkin;
  final List<FocusOption> focusOptions;

  /// Claude's review of this week, if it already exists. Shown on the last
  /// step; the check-in then does not write over it (one row per week).
  final WeeklyReview? claudeReview;

  /// Active areas that have weekly counters (empty = no counters step).
  final List<Area> counterAreas;

  /// First day of the month of this week's body check-in; null when this
  /// is not a body week (no body step).
  final DateTime? bodyMonth;
  final CheckinExtras extras;

  /// H6: this week's open free tasks (empty = no carry-over step).
  final List<Task> carryOptions;

  /// Ids of [carryOptions] to move to next week on finish.
  final List<String> carry;

  List<CheckinStep> get stepKinds => [
    CheckinStep.numbers,
    CheckinStep.wins,
    if (counterAreas.isNotEmpty) CheckinStep.counters,
    if (bodyMonth != null) CheckinStep.body,
    CheckinStep.obstacles,
    CheckinStep.focus,
    if (carryOptions.isNotEmpty) CheckinStep.carryOver,
  ];

  int get stepCount => stepKinds.length;

  CheckinStep get current => stepKinds[step.clamp(0, stepCount - 1)];

  bool get isLast => step >= stepCount - 1;

  /// The current step is optional and nothing is filled in yet: the
  /// button reads "تخطّي" instead of "التالي" (same action).
  bool get canSkip => switch (current) {
    CheckinStep.counters => !extras.hasCountersFor(counterAreas.map((a) => a.id)),
    CheckinStep.body => !extras.hasBody,
    CheckinStep.carryOver => carry.isEmpty,
    _ => false,
  };

  /// One-tap lines for the wins step, from the numbers (never a blame line).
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

  CheckinState copyWith({
    CheckinStatus? status,
    int? step,
    WeeklyCheckin? checkin,
    CheckinExtras? extras,
    List<String>? carry,
  }) => CheckinState(
    status: status ?? this.status,
    step: step ?? this.step,
    week: week,
    checkin: checkin ?? this.checkin,
    focusOptions: focusOptions,
    claudeReview: claudeReview,
    counterAreas: counterAreas,
    bodyMonth: bodyMonth,
    extras: extras ?? this.extras,
    carryOptions: carryOptions,
    carry: carry ?? this.carry,
  );

  @override
  List<Object?> get props => [
    status,
    step,
    week,
    checkin,
    focusOptions,
    claudeReview,
    counterAreas,
    bodyMonth,
    extras,
    carryOptions,
    carry,
  ];
}
