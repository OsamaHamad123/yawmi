import 'package:equatable/equatable.dart';

import '../domain/focus_session.dart';

enum FocusPhase { setup, running, paused, done }

class FocusState extends Equatable {
  const FocusState({
    this.loaded = false,
    this.phase = FocusPhase.setup,
    this.week = 1,
    this.weekMinutes = 25,
    this.sessionsTarget = 1,
    this.minutes = 25,
    this.goal = '',
    this.session,
    this.remaining = Duration.zero,
    this.sessionsToday = 0,
    this.distractions = const [],
  });

  final bool loaded;
  final FocusPhase phase;

  /// Program week and what the discipline plan asks for in it.
  final int week;
  final int weekMinutes;
  final int sessionsTarget;

  /// Chosen length / goal in setup (defaults to [weekMinutes]).
  final int minutes;
  final String goal;

  /// The live session (running / paused / just done).
  final FocusSession? session;
  final Duration remaining;

  /// `days.focus_sessions` of the logical day (shown in setup and done).
  final int sessionsToday;
  final List<String> distractions;

  bool get active => phase == FocusPhase.running || phase == FocusPhase.paused;

  /// 0..1 of the session elapsed (for the ring).
  double get progress {
    final s = session;
    if (s == null) return 0;
    if (phase == FocusPhase.done) return 1;
    final total = s.total.inMilliseconds;
    if (total <= 0) return 1;
    return (1 - remaining.inMilliseconds / total).clamp(0, 1).toDouble();
  }

  FocusState copyWith({
    bool? loaded,
    FocusPhase? phase,
    int? week,
    int? weekMinutes,
    int? sessionsTarget,
    int? minutes,
    String? goal,
    FocusSession? Function()? session,
    Duration? remaining,
    int? sessionsToday,
    List<String>? distractions,
  }) => FocusState(
    loaded: loaded ?? this.loaded,
    phase: phase ?? this.phase,
    week: week ?? this.week,
    weekMinutes: weekMinutes ?? this.weekMinutes,
    sessionsTarget: sessionsTarget ?? this.sessionsTarget,
    minutes: minutes ?? this.minutes,
    goal: goal ?? this.goal,
    session: session != null ? session() : this.session,
    remaining: remaining ?? this.remaining,
    sessionsToday: sessionsToday ?? this.sessionsToday,
    distractions: distractions ?? this.distractions,
  );

  @override
  List<Object?> get props => [
    loaded,
    phase,
    week,
    weekMinutes,
    sessionsTarget,
    minutes,
    goal,
    session,
    remaining,
    sessionsToday,
    distractions,
  ];
}
