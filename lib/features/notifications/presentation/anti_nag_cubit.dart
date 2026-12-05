import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/storage/local_store.dart';
import '../../../core/utils/dates.dart';
import '../../today/domain/day_repository.dart';
import '../../today/domain/day_ritual.dart';
import '../data/anti_nag_store.dart';
import '../domain/anti_nag.dart';
import '../domain/notification_prefs.dart';
import '../domain/notification_scheduler.dart';

/// The "نخففه؟" prompt to show, if any (02-features L5).
class AntiNagState extends Equatable {
  const AntiNagState({this.kind, this.days = 0});

  final NagKind? kind;
  final int days;

  @override
  List<Object?> get props => [kind, days];
}

/// Tracks app opens against the daily reminders and offers to calm one
/// down after [AntiNag.threshold] ignored days in a row. Today calls
/// [check] on start and on every resume.
class AntiNagCubit extends Cubit<AntiNagState> {
  AntiNagCubit({
    required this._store,
    required this._nags,
    required this._scheduler,
    required this._days,
    required this._shutdown,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now,
       super(const AntiNagState());

  final LocalStore _store;
  final AntiNagStore _nags;
  final NotificationScheduler _scheduler;
  final DayRepository _days;
  final ShutdownLog _shutdown;
  final DateTime Function() _clock;

  NotificationPrefs get _prefs => NotificationPrefs.fromStore(_store);

  /// Records this app open, then decides whether to prompt.
  Future<void> check() async {
    final now = _clock();
    final prefs = _prefs;
    final tomorrow = Dates.addDays(Dates.dateOnly(now), 1);
    AntiNagState next = const AntiNagState();
    for (final kind in NagKind.values) {
      if (!AntiNag.enabled(kind, prefs)) {
        // Off: when it is turned back on, it starts with a clean slate.
        await _nags.restartFrom(kind, tomorrow);
        continue;
      }
      await _nags.ensureSince(kind, Dates.dateOnly(now));
      if (AntiNag.answeredBy(kind, now, prefs) case final day?) {
        await _nags.markAnswered(kind, day);
      }
      final streak = AntiNag.ignoredStreak(
        kind: kind,
        record: _nags.read(kind),
        now: now,
        prefs: prefs,
        doneAnyway: _doneAnyway(kind),
      );
      if (next.kind == null && streak >= AntiNag.threshold) {
        next = AntiNagState(kind: kind, days: streak);
      }
    }
    if (!isClosed) emit(next);
  }

  bool Function(DateTime day)? _doneAnyway(NagKind kind) => switch (kind) {
    NagKind.morning => null,
    NagKind.evening => (day) => DayRitual.shutdownDone(
      logged: _shutdown.isDone(day),
      tomorrow: _days.cachedDay(Dates.addDays(day, 1)),
    ),
    NagKind.windDown => (day) => _days.cachedDay(day).sleepAt != null,
  };

  /// "طفّيه": the reminder is switched off in the same prefs Settings uses.
  Future<void> turnOff() async {
    final kind = state.kind;
    if (kind == null) return;
    emit(const AntiNagState());
    await AntiNag.disable(kind, _prefs).saveTo(_store);
    await _nags.restartFrom(kind, Dates.addDays(Dates.dateOnly(_clock()), 1));
    unawaited(_scheduler.rescheduleAll());
  }

  /// "خليه" / "غيّر وقته": ask again only after a fresh streak.
  Future<void> keep() async {
    final kind = state.kind;
    if (kind == null) return;
    emit(const AntiNagState());
    await _nags.restartFrom(kind, Dates.addDays(Dates.dateOnly(_clock()), 1));
  }
}
