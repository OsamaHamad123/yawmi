import 'package:uuid/uuid.dart';

import '../../../core/utils/dates.dart';
import 'work_hours_repository.dart';
import 'work_session.dart';
import 'work_summary.dart';
import 'work_timer_notifier.dart';

/// Start / stop of the one running timer. Shared by [WorkCubit] (the Today
/// card) and the notification's stop button, which may arrive while no
/// cubit exists.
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
  static const _uuid = Uuid();

  DateTime now() => _now();

  Future<void> start(String clientId) async {
    final at = _now();
    await _timer.start(clientId, at);
    await _notifier.showRunning(client: _clientName(clientId), startedAt: at);
    await _logged(Dates.logicalDate(at));
  }

  /// Saves the running time (up to [at], default now) as a session on the
  /// day it started. Null when no timer runs. [confirm]: the stop came from
  /// the notification, so answer there (the app may not be on screen).
  Future<WorkSession?> stop({DateTime? at, bool confirm = false}) async {
    final t = _timer.read();
    await _timer.clear();
    await _notifier.clear();
    if (t == null) return null;
    final s = await addSession(
      clientId: t.clientId,
      minutes: WorkSummary.timerMinutes(t.startedAt, at ?? _now()),
      date: Dates.logicalDate(t.startedAt),
    );
    if (confirm) await _notifier.showSaved(s.minutes);
    return s;
  }

  Future<void> discard() async {
    await _timer.clear();
    await _notifier.clear();
  }

  /// App start: a stop pressed in the notification while the app was
  /// closed becomes its session now; a timer still running gets its
  /// notification back (a reboot clears notifications).
  Future<void> settle() async {
    final stopped = _timer.stoppedAt();
    if (stopped != null) {
      await stop(at: stopped);
      return;
    }
    final t = _timer.read();
    if (t != null) {
      await _notifier.showRunning(client: _clientName(t.clientId), startedAt: t.startedAt);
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
