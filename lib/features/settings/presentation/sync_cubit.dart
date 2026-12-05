import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/sync/sync_queue.dart';

class SyncSectionState extends Equatable {
  const SyncSectionState({this.pending = 0, this.deadLetters = const [], this.flushing = false});

  /// Writes still waiting for the network.
  final int pending;

  /// Writes the server rejected for good; the user retries or discards.
  final List<DeadLetter> deadLetters;
  final bool flushing;

  /// Everything that has not reached the server.
  int get unsent => pending + deadLetters.length;

  @override
  List<Object?> get props => [
    pending,
    [for (final d in deadLetters) d.id],
    flushing,
  ];
}

/// The Settings "المزامنة" section and the sign-out check, over [SyncQueue].
class SyncSectionCubit extends Cubit<SyncSectionState> {
  SyncSectionCubit(this._queue) : super(const SyncSectionState()) {
    _refresh();
    _sub = _queue.statusChanges.listen((_) => _refresh());
  }

  final SyncQueue _queue;
  late final StreamSubscription<SyncStatus> _sub;

  /// A sign-out must not hang on a dead network.
  static const flushTimeout = Duration(seconds: 8);

  void _refresh({bool? flushing}) {
    if (isClosed) return;
    emit(
      SyncSectionState(
        pending: _queue.pendingCount,
        deadLetters: _queue.deadLetters(),
        flushing: flushing ?? state.flushing,
      ),
    );
  }

  Future<void> syncNow() async {
    _refresh(flushing: true);
    try {
      await _queue.flush(force: true).timeout(flushTimeout);
    } on TimeoutException {
      // Still offline: the queue keeps retrying on its own.
    } finally {
      _refresh(flushing: false);
    }
  }

  /// Tries to send everything first, then returns how many writes would be
  /// left behind on this device (pending + rejected) if the user signs out.
  Future<int> flushBeforeSignOut() async {
    await syncNow();
    return state.unsent;
  }

  Future<void> retry(String id) async {
    await _queue.retryDeadLetter(id);
    _refresh();
  }

  Future<void> discard(String id) async {
    await _queue.discardDeadLetter(id);
    _refresh();
  }

  @override
  Future<void> close() async {
    await _sub.cancel();
    return super.close();
  }
}
