import 'package:equatable/equatable.dart';

import '../../../core/utils/dates.dart';

enum FocusSessionStatus { running, paused, completed }

/// One focus session, persisted while it exists so it survives the app
/// being killed (see FocusStore).
///
/// The source of truth is wall-clock times, never a counter that ticks:
/// a running session is "ends at [endsAt]", so after a kill (or a frozen
/// background isolate) the remaining time is simply `endsAt - now`.
class FocusSession extends Equatable {
  const FocusSession({
    required this.status,
    required this.minutes,
    required this.goal,
    required this.startedAt,
    required this.logDate,
    this.endsAt,
    this.remaining,
    this.logged = false,
  });

  /// A new running session from [now] for [minutes]. It counts on the
  /// logical day it starts on (a 00:30 session is still "last night").
  factory FocusSession.start({
    required DateTime now,
    required int minutes,
    required String goal,
  }) => FocusSession(
    status: FocusSessionStatus.running,
    minutes: minutes,
    goal: goal.trim(),
    startedAt: now,
    logDate: Dates.logicalDate(now),
    endsAt: now.add(Duration(minutes: minutes)),
  );

  final FocusSessionStatus status;

  /// Planned length.
  final int minutes;
  final String goal;
  final DateTime startedAt;

  /// The `days` row the finished session is counted on.
  final DateTime logDate;

  /// Set while running (and kept once completed).
  final DateTime? endsAt;

  /// Set while paused.
  final Duration? remaining;

  /// Completed and already added to `days.focus_sessions`.
  final bool logged;

  bool get isRunning => status == FocusSessionStatus.running;
  bool get isPaused => status == FocusSessionStatus.paused;
  bool get isCompleted => status == FocusSessionStatus.completed;

  Duration get total => Duration(minutes: minutes);

  /// Time left at [now] (never negative).
  Duration remainingAt(DateTime now) {
    final left = switch (status) {
      FocusSessionStatus.running => endsAt!.difference(now),
      FocusSessionStatus.paused => remaining!,
      FocusSessionStatus.completed => Duration.zero,
    };
    return left.isNegative ? Duration.zero : left;
  }

  /// A running session whose end time has passed (also after a kill).
  bool isOverAt(DateTime now) => isRunning && !now.isBefore(endsAt!);

  FocusSession pause(DateTime now) => isRunning
      ? FocusSession(
          status: FocusSessionStatus.paused,
          minutes: minutes,
          goal: goal,
          startedAt: startedAt,
          logDate: logDate,
          remaining: remainingAt(now),
        )
      : this;

  FocusSession resume(DateTime now) => isPaused
      ? FocusSession(
          status: FocusSessionStatus.running,
          minutes: minutes,
          goal: goal,
          startedAt: startedAt,
          logDate: logDate,
          endsAt: now.add(remaining!),
        )
      : this;

  FocusSession complete({bool logged = false}) => FocusSession(
    status: FocusSessionStatus.completed,
    minutes: minutes,
    goal: goal,
    startedAt: startedAt,
    logDate: logDate,
    endsAt: endsAt,
    logged: logged,
  );

  Map<String, dynamic> toJson() => {
    'status': status.name,
    'minutes': minutes,
    'goal': goal,
    // Local wall-clock ISO strings (no toUtc): the logical date is local.
    'started_at': startedAt.toIso8601String(),
    'log_date': Dates.key(logDate),
    'ends_at': endsAt?.toIso8601String(),
    'remaining_ms': remaining?.inMilliseconds,
    'logged': logged,
  };

  /// Null for anything unreadable (an older/corrupt record is dropped, not
  /// crashed on).
  static FocusSession? fromJson(Map<String, dynamic>? json) {
    if (json == null) return null;
    try {
      final status = FocusSessionStatus.values.byName(json['status'] as String);
      final endsAt = json['ends_at'] == null
          ? null
          : DateTime.parse(json['ends_at'] as String);
      final ms = json['remaining_ms'] as int?;
      if (status == FocusSessionStatus.running && endsAt == null) return null;
      if (status == FocusSessionStatus.paused && ms == null) return null;
      return FocusSession(
        status: status,
        minutes: json['minutes'] as int,
        goal: json['goal'] as String? ?? '',
        startedAt: DateTime.parse(json['started_at'] as String),
        logDate: DateTime.parse(json['log_date'] as String),
        endsAt: endsAt,
        remaining: ms == null ? null : Duration(milliseconds: ms),
        logged: json['logged'] as bool? ?? false,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  List<Object?> get props => [
    status,
    minutes,
    goal,
    startedAt,
    logDate,
    endsAt,
    remaining,
    logged,
  ];
}
