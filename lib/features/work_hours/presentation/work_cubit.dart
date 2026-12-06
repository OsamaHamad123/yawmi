import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../core/models/money_enums.dart';
import '../../../core/utils/dates.dart';
import '../domain/work_client.dart';
import '../domain/work_hours_repository.dart';
import '../domain/work_session.dart';
import '../domain/work_summary.dart';

class WorkState extends Equatable {
  const WorkState({
    this.clients = const [],
    this.sessions = const [],
    this.timerClientId,
    this.timerStartedAt,
  });

  /// Active clients, oldest first (the first is the default pick).
  final List<WorkClient> clients;

  /// Newest first.
  final List<WorkSession> sessions;
  final String? timerClientId;
  final DateTime? timerStartedAt;

  bool get running => timerClientId != null && timerStartedAt != null;

  WorkClient? clientById(String? id) {
    for (final c in clients) {
      if (c.id == id) return c;
    }
    return null;
  }

  List<ClientBalance> get balances => WorkSummary.balances(clients, sessions);

  int minutesOn(DateTime day) => WorkSummary.minutesOn(sessions, day);

  @override
  List<Object?> get props => [clients, sessions, timerClientId, timerStartedAt];
}

/// Client hours (plan v3): a start/stop timer, forgotten hours added by
/// hand, and "you are owed" per client until it is marked billed.
class WorkCubit extends Cubit<WorkState> {
  WorkCubit(this._repo, this._timer, {DateTime Function()? now, this._onLogged})
    : _now = now ?? DateTime.now,
      super(const WorkState());

  /// Rebuilds that day's 21:30 nudge (it asks about unlogged hours).
  final Future<void> Function(DateTime day)? _onLogged;

  Future<void> _logged(DateTime day) async {
    try {
      await _onLogged?.call(day);
    } catch (_) {
      // A reminder refresh never blocks logging.
    }
  }

  final WorkHoursRepository _repo;
  final WorkTimerStore _timer;
  final DateTime Function() _now;
  static const _uuid = Uuid();
  StreamSubscription<void>? _sub;

  Future<void> load() async {
    _emitCache();
    _sub ??= _repo.changes.listen((_) => _emitCache());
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
                WorkClient(id: _uuid.v4(), userId: _repo.userId, name: name, createdAt: _now()))
            .copyWith(name: name.trim(), hourlyRate: hourlyRate, currency: currency);
    await _repo.saveClient(client);
    _emitCache();
    return client;
  }

  /// Hidden from Today; its hours stay in history.
  Future<void> archiveClient(String id) async {
    final c = state.clientById(id);
    if (c == null) return;
    if (state.timerClientId == id) await _timer.clear();
    await _repo.saveClient(c.copyWith(active: false));
    _emitCache();
  }

  Future<void> start(String clientId) async {
    if (state.running) await stop();
    await _timer.start(clientId, _now());
    _emitCache();
    await _logged(Dates.logicalDate(_now()));
  }

  /// Saves the running time as a session on the day it started.
  Future<WorkSession?> stop() async {
    final id = state.timerClientId;
    final at = state.timerStartedAt;
    await _timer.clear();
    if (id == null || at == null) {
      _emitCache();
      return null;
    }
    final session = await addSession(
      clientId: id,
      minutes: WorkSummary.timerMinutes(at, _now()),
      date: Dates.logicalDate(at),
    );
    return session;
  }

  /// Drops the running timer without saving (started by mistake).
  Future<void> discardTimer() async {
    await _timer.clear();
    _emitCache();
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
    _emitCache();
    await _logged(s.date);
    return s;
  }

  Future<void> deleteSession(String id) async {
    await _repo.deleteSession(id);
    _emitCache();
  }

  /// Puts every unbilled session of [clientId] on an invoice now.
  Future<void> markBilled(String clientId) async {
    final at = _now();
    for (final s in state.sessions.where((s) => s.clientId == clientId && !s.billed)) {
      await _repo.saveSession(s.copyWith(billedAt: at));
    }
    _emitCache();
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
