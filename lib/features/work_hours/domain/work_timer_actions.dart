import 'dart:async';

import 'package:uuid/uuid.dart';

import '../../../core/utils/dates.dart';
import 'work_hours_repository.dart';
import 'work_session.dart';
import 'work_summary.dart';
import 'work_timer_notifier.dart';

/// Start / break / stop of the one running timer. Shared by [WorkCubit]
/// (the Today card) and the notification's buttons, which may arrive while
/// no cubit exists.
class WorkTimerActions {
  WorkTimerActions(
    this._repo,
    this._timer, {
    this._notifier = const NoopWorkTimerNotifier(),
    DateTime Function()? now,
    this._onLogged,
  }) : _now = now ?? DateTime.now;

  final WorkHoursRepository _repo;
  final WorkTimerStore _timer;
  final WorkTimerNotifier _notifier;
  final DateTime Function() _now;
  final Future<void> Function(DateTime day)? _onLogged;
  final _changes = StreamController<void>.broadcast();
  static const _uuid = Uuid();

  /// Fires after the timer changes (start, break, stop), so an open Today
  /// card follows a button pressed in the notification.
  Stream<void> get changes => _changes.stream;

  DateTime now() => _now();

  Future<void> start(String clientId) async {
    final at = _now();
    await _timer.start(clientId, at);
    await _notifier.showRunning(client: _clientName(clientId), startedAt: at);
    _changes.add(null);
    await _logged(Dates.logicalDate(at));
  }

  Future<void> pause() async {
    final t = _timer.read();
    if (t == null || _timer.pausedAt() != null) return;
    final at = _now();
    await _timer.pause(at);
    await _notifier.showPaused(
      client: _clientName(t.clientId),
      minutes: WorkSummary.timerMinutes(t.startedAt, at),
    );
    _changes.add(null);
  }

  Future<void> resume() async {
    if (_timer.pausedAt() == null) return;
    await _timer.resume(_now());
    final t = _timer.read();
    if (t != null) {
      await _notifier.showRunning(client: _clientName(t.clientId), startedAt: t.startedAt);
    }
    _changes.add(null);
  }

  /// Saves the counted time (up to [at], default now; a break ends it at
  /// the break) as a session on the day it started, at most the 8-hour cap.
  /// Null when no timer runs. [confirm]: the stop came from the
  /// notification, so answer there (the app may not be on screen).
  Future<WorkSession?> stop({DateTime? at, bool confirm = false}) async {
    final t = _timer.read();
    final end = _timer.pausedAt() ?? at ?? _now();
    await _timer.clear();
    await _notifier.clear();
    _changes.add(null);
    if (t == null) return null;
    final capped = end.difference(t.startedAt).inMinutes > WorkSummary.timerCapMinutes;
    final s = await addSession(
      clientId: t.clientId,
      minutes: WorkSummary.timerMinutes(t.startedAt, end),
      date: Dates.logicalDate(t.startedAt),
    );
    if (confirm) await _notifier.showSaved(s.minutes, capped: capped);
    return s;
  }

  Future<void> discard() async {
    await _timer.clear();
    await _notifier.clear();
    _changes.add(null);
  }

  /// App start: a stop pressed in the notification while the app was
  /// closed becomes its session now; a timer still running (or on a break)
  /// gets its notification back (a reboot clears notifications).
  Future<void> settle() async {
    final stopped = _timer.stoppedAt();
    if (stopped != null) {
      await stop(at: stopped);
      return;
    }
    final t = _timer.read();
    if (t == null) return;
    final paused = _timer.pausedAt();
    final client = _clientName(t.clientId);
    if (paused != null) {
      await _notifier.showPaused(
        client: client,
        minutes: WorkSummary.timerMinutes(t.startedAt, paused),
      );
    } else {
      await _notifier.showRunning(client: client, startedAt: t.startedAt);
    }
  }

  Future<WorkSession> addSession({
    required String clientId,
    required int minutes,
    required DateTime date,
    String? note,
  }) async {
    final s = WorkSession(
      id: _uuid.v4(),
      userId: _repo.userId,
      clientId: clientId,
      date: Dates.dateOnly(date),
      minutes: minutes.clamp(1, WorkSession.maxMinutes),
      note: note,
      createdAt: _now(),
    );
    await _repo.saveSession(s);
    await _logged(s.date);
    return s;
  }

  String _clientName(String id) {
    for (final c in _repo.cachedClients()) {
      if (c.id == id) return c.name;
    }
    return '';
  }

  Future<void> _logged(DateTime day) async {
    try {
      await _onLogged?.call(day);
    } catch (_) {
      // A reminder refresh never blocks logging.
    }
  }
}
