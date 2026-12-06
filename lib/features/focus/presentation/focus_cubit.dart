import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/time/clock.dart';
import '../../../core/utils/dates.dart';
import '../domain/focus_notifier.dart';
import '../domain/focus_ramp.dart';
import '../domain/focus_session.dart';
import '../domain/focus_store.dart';
import 'focus_state.dart';

/// Creates the 1 s UI ticker; injectable so tests drive time by hand.
typedef FocusTickerFactory = Timer Function(Duration period, void Function(Timer) onTick);

/// The focus timer (E1) + distraction notepad (E3).
///
/// One instance per app session (lazy singleton): the session keeps running
/// and gets counted even when the timer page is closed. Every state change
/// is persisted first ([FocusStore]), so a kill at any point resumes from
/// the stored timestamps ([restore]).
class FocusCubit extends Cubit<FocusState> {
  FocusCubit({
    required this._store,
    required this._notifier,
    required this._logSession,
    required this._sessionsOn,
    required this._weekOf,
    this._mainTaskOn,
    this._clock = const SystemClock(),
    FocusTickerFactory? ticker,
  }) : _tickerFactory = ticker ?? Timer.periodic,
       super(const FocusState());

  final FocusStore _store;
  final FocusNotifier _notifier;
  final FocusSessionLogger _logSession;
  final FocusSessionsOn _sessionsOn;
  final int Function(DateTime now) _weekOf;

  /// Today's main task (the Tomorrow card), offered as the session goal.
  final String? Function(DateTime date)? _mainTaskOn;
  final Clock _clock;
  final FocusTickerFactory _tickerFactory;

  Timer? _ticker;
  bool _restored = false;
  bool _completing = false;

  /// A completion noticed within this of the end time is "live": it gets
  /// the done screen + notification. Later (the app was killed for hours)
  /// it is only counted, silently.
  static const freshWindow = Duration(minutes: 2);

  DateTime get _now => _clock.now();

  /// First call: restores a persisted session (completing and counting it
  /// if its end passed while the app was dead). Later calls (opening the
  /// page) refresh the week's plan and today's count. Safe to call often.
  Future<void> load() async {
    if (!_restored) {
      _restored = true;
      return _restore();
    }
    if (state.phase == FocusPhase.setup) _emitSetup(keepChoice: true);
  }

  Future<void> _restore() async {
    final session = _store.load();
    _emitSetup(keepChoice: false);
    if (session == null) return;
    final now = _now;
    if (session.isCompleted) {
      // Killed between "completed" and "counted": count it now.
      if (!session.logged) return _complete(session, fresh: false);
      return _store.clear();
    }
    if (session.isOverAt(now)) {
      final late = now.difference(session.endsAt!);
      return _complete(session, fresh: late <= freshWindow);
    }
    emit(
      state.copyWith(
        phase: session.isRunning ? FocusPhase.running : FocusPhase.paused,
        minutes: session.minutes,
        goal: session.goal,
        session: () => session,
        remaining: session.remainingAt(now),
      ),
    );
    // The notification may be gone (reboot, swiped): show it again.
    if (session.isRunning) {
      _startTicker();
      await _notifier.showRunning(session);
    } else {
      await _notifier.showPaused(session);
    }
  }

  void _emitSetup({required bool keepChoice}) {
    if (isClosed) return;
    final now = _now;
    final week = _weekOf(now);
    final weekMinutes = FocusRamp.minutesForWeek(week);
    final changedWeek = week != state.week;
    emit(
      state.copyWith(
        loaded: true,
        phase: FocusPhase.setup,
        week: week,
        weekMinutes: weekMinutes,
        sessionsTarget: FocusRamp.sessionsPerDay(week),
        // A new week brings the plan's new length back.
        minutes: keepChoice && !changedWeek ? state.minutes : weekMinutes,
        goal: keepChoice ? state.goal : '',
        session: () => null,
        remaining: Duration.zero,
        sessionsToday: _sessionsOn(Dates.logicalDate(now)),
        distractions: _store.distractions(),
      ),
    );
  }

  // ------------------------------------------------------------------ setup

  void setMinutes(int minutes) {
    if (state.phase != FocusPhase.setup) return;
    emit(state.copyWith(minutes: FocusRamp.clampMinutes(minutes)));
  }

  /// Today's main task when it is set and not done yet; the setup screen
  /// offers it as a one-tap goal. Null = nothing to offer.
  String? get goalSuggestion {
    final task = _mainTaskOn?.call(_clock.now())?.trim();
    return task == null || task.isEmpty || task == state.goal ? null : task;
  }

  void setGoal(String goal) {
    if (state.phase != FocusPhase.setup) return;
    emit(state.copyWith(goal: goal));
  }

  // ---------------------------------------------------------------- session

  Future<void> start() async {
    if (state.phase != FocusPhase.setup || _completing) return;
    final session = FocusSession.start(now: _now, minutes: state.minutes, goal: state.goal);
    await _store.save(session);
    emit(
      state.copyWith(
        phase: FocusPhase.running,
        goal: session.goal,
        session: () => session,
        remaining: session.total,
      ),
    );
    _startTicker();
    await _notifier.showRunning(session);
  }

  Future<void> pause() async {
    final s = state.session;
    if (state.phase != FocusPhase.running || s == null || _completing) return;
    final now = _now;
    if (s.isOverAt(now)) return tick();
    final paused = s.pause(now);
    _stopTicker();
    await _store.save(paused);
    emit(
      state.copyWith(
        phase: FocusPhase.paused,
        session: () => paused,
        remaining: paused.remainingAt(now),
      ),
    );
    await _notifier.showPaused(paused);
  }

  Future<void> resume() async {
    final s = state.session;
    if (state.phase != FocusPhase.paused || s == null) return;
    final running = s.resume(_now);
    await _store.save(running);
    emit(
      state.copyWith(
        phase: FocusPhase.running,
        session: () => running,
        remaining: running.remainingAt(_now),
      ),
    );
    _startTicker();
    await _notifier.showRunning(running);
  }

  /// Abandons the session: not counted (the plan: "if interrupted, start a
  /// new timer"). The goal stays filled in for the retry.
  Future<void> stop() async {
    if (!state.active || _completing) return;
    _stopTicker();
    await _store.clear();
    await _notifier.clear();
    final goal = state.goal;
    _emitSetup(keepChoice: true);
    emit(state.copyWith(goal: goal));
  }

  /// Moves the countdown; completes the session once its end has passed.
  /// Called every second while running, and on app resume.
  Future<void> tick() async {
    final s = state.session;
    if (state.phase != FocusPhase.running || s == null || _completing) return;
    final now = _now;
    if (s.isOverAt(now)) {
      return _complete(s, fresh: now.difference(s.endsAt!) <= freshWindow);
    }
    emit(state.copyWith(remaining: s.remainingAt(now)));
  }

  /// Persist "completed" first, then count it, then forget it: a kill
  /// before the count is retried by [_restore]; the count and the clear are
  /// two back-to-back local writes.
  Future<void> _complete(FocusSession session, {required bool fresh}) async {
    _completing = true;
    try {
      _stopTicker();
      final done = session.isCompleted ? session : session.complete();
      await _store.save(done);
      if (fresh) {
        await _notifier.showDone(done);
      } else {
        await _notifier.clear();
      }
      if (fresh && !isClosed) {
        emit(state.copyWith(phase: FocusPhase.done, session: () => done, remaining: Duration.zero));
      }
      final count = await _logSession(done.logDate);
      await _store.clear();
      if (isClosed) return;
      if (fresh) {
        emit(state.copyWith(sessionsToday: count));
      } else {
        _emitSetup(keepChoice: false);
      }
    } catch (_) {
      // The "completed" record stays; the next restore counts it.
    } finally {
      _completing = false;
    }
  }

  /// From the done screen back to a fresh setup.
  void newSession() {
    if (state.phase != FocusPhase.done) return;
    _emitSetup(keepChoice: false);
  }

  // ----------------------------------------------------------- distractions

  Future<void> addDistraction(String text) async {
    final line = text.trim();
    if (line.isEmpty) return;
    await _store.addDistraction(line);
    if (!isClosed) emit(state.copyWith(distractions: _store.distractions()));
  }

  Future<void> clearDistractions() async {
    await _store.clearDistractions();
    if (!isClosed) emit(state.copyWith(distractions: const []));
  }

  // ------------------------------------------------------------------ ticker

  void _startTicker() {
    _ticker?.cancel();
    _ticker = _tickerFactory(const Duration(seconds: 1), (_) => unawaited(tick()));
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  @override
  Future<void> close() {
    _stopTicker();
    return super.close();
  }
}
