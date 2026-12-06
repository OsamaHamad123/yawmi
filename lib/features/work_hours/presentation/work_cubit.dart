import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../core/models/money_enums.dart';
import '../domain/work_client.dart';
import '../domain/work_hours_repository.dart';
import '../domain/work_session.dart';
import '../domain/work_summary.dart';
import '../domain/work_timer_actions.dart';
import '../domain/work_timer_notifier.dart';

class WorkState extends Equatable {
  const WorkState({
    this.clients = const [],
    this.sessions = const [],
    this.timerClientId,
    this.timerStartedAt,
    this.timerPausedAt,
  });

  /// Active clients, oldest first (the first is the default pick).
  final List<WorkClient> clients;

  /// Newest first.
  final List<WorkSession> sessions;
  final String? timerClientId;
  final DateTime? timerStartedAt;

  /// On a break (from the notification); still [running].
  final DateTime? timerPausedAt;

  bool get running => timerClientId != null && timerStartedAt != null;

  bool get paused => running && timerPausedAt != null;

  WorkClient? clientById(String? id) {
    for (final c in clients) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<ClientBalance> get balances => WorkSummary.balances(clients, sessions);

  int minutesOn(DateTime day) => WorkSummary.minutesOn(sessions, day);

  @override
  List<Object?> get props => [clients, sessions, timerClientId, timerStartedAt, timerPausedAt];
}

/// Client hours (plan v3): a start/stop timer, forgotten hours added by
/// hand, and "you are owed" per client until it is marked billed.
class WorkCubit extends Cubit<WorkState> {
  WorkCubit(
    this._repo,
    this._timer, {
    DateTime Function()? now,
    Future<void> Function(DateTime day)? onLogged,
    WorkTimerNotifier notifier = const NoopWorkTimerNotifier(),
    WorkTimerActions? actions,
  }) : _actions =
           actions ??
           WorkTimerActions(_repo, _timer, notifier: notifier, now: now, onLogged: onLogged),
       super(const WorkState());

  final WorkHoursRepository _repo;
  final WorkTimerStore _timer;
  final WorkTimerActions _actions;
  static const _uuid = Uuid();
  StreamSubscription<void>? _sub;
  StreamSubscription<void>? _timerSub;

  Future<void> load() async {
    // A stop pressed in the notification while the app was closed.
    await _actions.settle();
    _emitCache();
    _sub ??= _repo.changes.listen((_) => _emitCache());
    // A break or stop pressed in the notification.
    _timerSub ??= _actions.changes.listen((_) => _emitCache());
    await _repo.refresh();
    _emitCache();
  }

  void _emitCache() {
    if (isClosed) return;
    final t = _timer.read();
    emit(
      WorkState(
        clients: _repo.cachedClients().where((c) => c.active).toList(),
        sessions: _repo.cachedSessions(),
        timerClientId: t?.clientId,
        timerStartedAt: t?.startedAt,
        timerPausedAt: t == null ? null : _timer.pausedAt(),
      ),
    );
  }

  Future<WorkClient> saveClient({
    String? id,
    required String name,
    double? hourlyRate,
    Currency currency = Currency.usd,
  }) async {
    final existing = state.clientById(id);
    final client =
        (existing ??
                WorkClient(
                  id: _uuid.v4(),
                  userId: _repo.userId,
                  name: name,
                  createdAt: _actions.now(),
                ))
            .copyWith(name: name.trim(), hourlyRate: hourlyRate, currency: currency);
    await _repo.saveClient(client);
    _emitCache();
    return client;
  }

  /// Hidden from Today; its hours stay in history.
  Future<void> archiveClient(String id) async {
    final c = state.clientById(id);
    if (c == null) return;
    if (state.timerClientId == id) await _actions.discard();
    await _repo.saveClient(c.copyWith(active: false));
    _emitCache();
  }

  Future<void> start(String clientId) async {
    if (state.running) await stop();
    await _actions.start(clientId);
    _emitCache();
  }

  /// Saves the running time as a session on the day it started.
  Future<WorkSession?> stop() async {
    final s = await _actions.stop();
    _emitCache();
    return s;
  }

  Future<void> pause() => _actions.pause();

  Future<void> resume() => _actions.resume();

  /// Drops the running timer without saving (started by mistake).
  Future<void> discardTimer() async {
    await _actions.discard();
    _emitCache();
  }

  Future<WorkSession> addSession({
    required String clientId,
    required int minutes,
    required DateTime date,
    String? note,
  }) async {
    final s = await _actions.addSession(
      clientId: clientId,
      minutes: minutes,
      date: date,
      note: note,
    );
    _emitCache();
    return s;
  }

  Future<void> deleteSession(String id) async {
    await _repo.deleteSession(id);
    _emitCache();
  }

  /// Puts every unbilled session of [clientId] on an invoice now.
  Future<void> markBilled(String clientId) async {
    final at = _actions.now();
    for (final s in state.sessions.where((s) => s.clientId == clientId && !s.billed)) {
      await _repo.saveSession(s.copyWith(billedAt: at));
    }
    _emitCache();
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    await _timerSub?.cancel();
    return super.close();
  }
}
