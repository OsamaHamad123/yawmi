import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../storage/local_store.dart';
import 'sync_error.dart';
import 'sync_remote.dart';

export 'sync_error.dart' show SyncErrorKind;

/// A pending write to Supabase.
enum SyncAction { upsert, delete }

/// Snapshot of the queue, for badges/warnings in the UI.
@immutable
class SyncStatus {
  const SyncStatus({
    required this.pending,
    required this.deadLetters,
    this.lastError,
    this.retryAt,
  });

  /// Writes still waiting to reach the server.
  final int pending;

  /// Writes the server rejected for good (see [SyncQueue.deadLetters]).
  final int deadLetters;

  /// The last transient error, if the queue is currently backing off.
  final String? lastError;
  final DateTime? retryAt;

  bool get isClean => pending == 0 && deadLetters == 0;
}

/// A write the server rejected permanently. Kept (not dropped) so the user
/// can see that something did not sync, and retry or discard it.
@immutable
class DeadLetter {
  const DeadLetter({
    required this.id,
    required this.table,
    required this.action,
    required this.reason,
    required this.error,
    required this.failedAt,
  });

  final String id;
  final String table;
  final SyncAction action;
  final SyncErrorKind reason;
  final String error;
  final DateTime failedAt;
}

/// Offline-first writes: repositories update the local cache first
/// (optimistic UI), then enqueue the server write here. The queue is
/// persisted in Hive, so nothing is lost if the app is killed offline.
///
/// Rules (v2):
/// * **Order** is a monotonic counter persisted in `meta`, not the wall
///   clock (a clock change could replay a delete before its upsert).
/// * **Errors are classified** ([classifySyncError]): network/5xx/429/DB
///   busy are retried with exponential backoff + jitter and never dropped;
///   an expired JWT triggers one session refresh + retry; only permanent
///   data errors (constraint, bad value, RLS, unknown column) leave the
///   queue, and they go to a dead-letter box instead of disappearing.
/// * **Parked ops**: an upsert tagged `requiresColumn` writes a column whose
///   migration may not be applied yet. If the server says the column is
///   unknown, the op is parked (not dead-lettered, not blocking the queue)
///   and retried every [parkRecheck] / app start, newest value per row wins.
/// * **No lost wake-ups**: an op enqueued while a flush is running makes
///   that flush loop again instead of waiting for the next trigger.
/// * **Per account**: each op remembers the user who wrote it; another
///   account's ops are held (not sent, not deleted) until that user is back.
class SyncQueue {
  SyncQueue(LocalStore store, SupabaseClient client)
      : this.withRemote(store, SupabaseSyncRemote(client));

  SyncQueue.withRemote(
    this._store,
    this._remote, {
    DateTime Function()? now,
    Random? random,
    this.maxUnknownAttempts = 20,
  })  : _now = now ?? DateTime.now,
        _random = random ?? Random();

  final LocalStore _store;
  final SyncRemote _remote;
  final DateTime Function() _now;
  final Random _random;

  /// After this many failures with an unrecognised error an op is
  /// dead-lettered. Known transient errors are retried forever.
  final int maxUnknownAttempts;

  static const queueBox = 'sync_queue';
  static const deadBox = 'sync_dead_letters';
  static const parkedBox = 'sync_parked';
  static const _metaBox = 'meta';
  static const _seqKey = 'sync_seq';

  static const minBackoff = Duration(seconds: 2);
  static const maxBackoff = Duration(minutes: 5);

  /// How often parked ops (unknown column) are tried again. Also once per
  /// app start: the first flush of a process always retries them.
  static const parkRecheck = Duration(hours: 6);

  int? _seq;
  Future<void>? _running;
  bool _dirty = false;
  bool _dirtyForced = false;
  int _failures = 0;
  DateTime? _retryAt;
  String? _lastError;
  Timer? _timer;
  Timer? _retryTimer;
  DateTime? _lastUnpark;

  /// `table.column` pairs the server rejected as unknown since the last
  /// unpark: later ops needing them are parked without a request.
  final _missingColumns = <String>{};
  final _status = StreamController<SyncStatus>.broadcast();

  // ------------------------------------------------------------------ status

  /// Number of writes waiting for the network (all accounts).
  int get pendingCount => _store.keys(queueBox).length;

  int get deadLetterCount => _store.keys(deadBox).length;

  SyncStatus get status => SyncStatus(
        pending: pendingCount,
        deadLetters: deadLetterCount,
        lastError: _retryAt == null ? null : _lastError,
        retryAt: _retryAt,
      );

  /// Emits after every enqueue / flush pass / dead-letter change.
  Stream<SyncStatus> get statusChanges => _status.stream;

  /// Values of [column] (e.g. `id`, `date`, `item_id`) of the current user's
  /// pending ops on [table]. Repositories use this to skip only the rows that
  /// have an unsent local edit when they merge a server pull, instead of
  /// skipping the whole refresh whenever *anything* is pending.
  Set<String> pendingValues(String table, String column) {
    final uid = _remote.currentUserId;
    return {
      for (final op in _store.values(queueBox))
        if (op['table'] == table && _belongsTo(op, uid))
          ?((op['row'] ?? op['match']) as Map?)?[column]?.toString(),
    };
  }

  bool isPending(String table, String column, String value) =>
      pendingValues(table, column).contains(value);

  /// Ops waiting for a server migration (see [upsert] `requiresColumn`).
  int get parkedCount => _store.keys(parkedBox).length;

  /// Like [isPending], for parked ops: the row has a local value for a
  /// column the server does not have yet. [requiresColumn] narrows it to
  /// ops parked for that column.
  bool isParked(String table, String column, String value, {String? requiresColumn}) {
    final uid = _remote.currentUserId;
    return _store.values(parkedBox).any(
          (op) =>
              op['table'] == table &&
              _belongsTo(op, uid) &&
              (requiresColumn == null || op['requires_column'] == requiresColumn) &&
              (op['row'] as Map?)?[column]?.toString() == value,
        );
  }

  // ----------------------------------------------------------------- enqueue

  /// Queue an upsert of [row] into [table]. [onConflict] = comma separated
  /// key columns (e.g. `user_id,date` for `days`). Columns missing from
  /// [row] are left untouched on the server (PostgREST merge-duplicates), so
  /// a row can be sent as a patch: keys + changed columns only.
  ///
  /// [requiresColumn]: the row writes a column that may not exist on the
  /// server yet (migration pending). Send such a column in its own op, with
  /// its full value: an "unknown column" error then parks the op instead of
  /// dead-lettering it, and a newer op for the same row replaces it.
  Future<void> upsert(
    String table,
    Map<String, dynamic> row, {
    String? onConflict,
    String? requiresColumn,
  }) =>
      _enqueue({
        'table': table,
        'action': SyncAction.upsert.name,
        'row': row,
        'on_conflict': ?onConflict,
        'requires_column': ?requiresColumn,
      });

  /// Queue a delete of rows in [table] matching all of [match].
  ///
  /// A delete also drops every parked upsert of the same row: replaying it
  /// after the migration would bring the deleted row back.
  /// [requiresColumn]: as for [upsert], for rows of a table that may not
  /// exist on the server yet (tag them with one of its columns).
  Future<void> delete(
    String table,
    Map<String, Object> match, {
    String? requiresColumn,
  }) => _enqueue({
    'table': table,
    'action': SyncAction.delete.name,
    'match': match,
    'requires_column': ?requiresColumn,
  });

  Future<void> _enqueue(Map<String, dynamic> op) async {
    final seq = _nextSeq();
    op['seq'] = seq;
    final uid = _remote.currentUserId;
    if (uid != null) op['uid'] = uid;
    // This op carries the newest value: an older parked one must not
    // replay over it later.
    if (op['requires_column'] != null) await _store.delete(parkedBox, _parkKey(op));
    if (op['action'] == SyncAction.delete.name) await _dropParkedOf(op);
    await _store.put(queueBox, _keyFor(seq), op);
    await _store.put(_metaBox, _seqKey, {'v': seq});
    _emit();
    // A fresh user action is worth an immediate try even while backing off.
    unawaited(flush(force: true));
  }

  int _nextSeq() {
    _seq ??= [
      _store.get(_metaBox, _seqKey)?['v'] as int? ?? 0,
      for (final op in _store.values(queueBox)) op['seq'] as int? ?? 0,
      for (final op in _store.values(deadBox)) op['seq'] as int? ?? 0,
    ].reduce(max);
    return _seq = _seq! + 1;
  }

  static String _keyFor(int seq) => 'op_${seq.toString().padLeft(12, '0')}';

  // ------------------------------------------------------------------- flush

  /// Replays queued ops in order. Safe to call any time; concurrent calls
  /// join the running flush (which then loops once more).
  ///
  /// While backing off after a transient error, calls return immediately
  /// unless [force] is true (use it for user actions / app resume /
  /// connectivity regained).
  Future<void> flush({bool force = false}) {
    final retryAt = _retryAt;
    final backingOff = !force && retryAt != null && _now().isBefore(retryAt);
    final running = _running;
    if (running != null) {
      // Ask the running flush for one more pass (it may have started
      // before the op this caller cares about was enqueued).
      if (!backingOff) _dirty = true;
      if (force) _dirtyForced = true;
      return running;
    }
    if (backingOff) return Future.value();
    final f = _drain().whenComplete(() => _running = null);
    _running = f;
    return f;
  }

  Future<void> _drain() async {
    try {
      bool blocked;
      do {
        _dirty = false;
        final forced = _dirtyForced;
        _dirtyForced = false;
        blocked = await _pass();
        // After a failure only a forced caller (new write, resume) earns an
        // immediate retry; everyone else waits for the backoff.
        if (blocked && !forced && !_dirtyForced) break;
      } while (_dirty);
    } finally {
      _emit();
    }
  }

  /// One pass over the queue. Returns true if it stopped on a retryable
  /// failure (the rest waits, to keep per-row order).
  Future<bool> _pass() async {
    final uid = _remote.currentUserId;
    // No session (cold start before auth restore, or signed out): hold.
    if (uid == null) return true;
    await _maybeUnpark();
    for (final entry in _ordered()) {
      final op = entry.value;
      if (!_belongsTo(op, uid)) continue; // another account's write: keep it
      final needs = _requirement(op);
      final outcome = needs != null && _missingColumns.contains(needs)
          ? const _Parked() // known missing: don't spend a request on it
          : await _send(op, uid);
      switch (outcome) {
        case _Parked():
          if (needs != null) _missingColumns.add(needs);
          await _store.put(parkedBox, _parkKey(op), op);
          await _store.delete(queueBox, entry.key);
        case _Sent():
          if (needs != null) await _store.delete(parkedBox, _parkKey(op));
          await _store.delete(queueBox, entry.key);
          _failures = 0;
          _retryAt = null;
          _lastError = null;
        case _Rejected(:final kind, :final error):
          debugPrint('SyncQueue: dead-letter ${op['table']} ($kind): $error');
          await _store.put(deadBox, entry.key, {
            ...op,
            'reason': kind.name,
            'error': _short(error),
            'failed_at': _now().toUtc().toIso8601String(),
          });
          await _store.delete(queueBox, entry.key);
        case _Retry(:final error):
          await _store.put(queueBox, entry.key, {
            ...op,
            'attempts': (op['attempts'] as int? ?? 0) + 1,
            'last_error': _short(error),
          });
          _scheduleRetry(error);
          return true;
      }
    }
    return false;
  }

  /// `table.column` an op needs on the server, or null.
  static String? _requirement(Map<String, dynamic> op) {
    final col = op['requires_column'] as String?;
    return col == null ? null : '${op['table']}.$col';
  }

  /// Parked upserts of the row [delete] removes (same table, account and
  /// key values).
  Future<void> _dropParkedOf(Map<String, dynamic> delete) async {
    final match = (delete['match'] as Map?) ?? const {};
    if (match.isEmpty) return;
    for (final e in _store.entries(parkedBox).entries) {
      final op = e.value;
      if (op['table'] != delete['table'] || op['uid'] != delete['uid']) continue;
      if (op['action'] != SyncAction.upsert.name) continue;
      final row = (op['row'] as Map?) ?? const {};
      if (match.entries.every((m) => row[m.key]?.toString() == m.value.toString())) {
        await _store.delete(parkedBox, e.key);
      }
    }
  }

  /// One parked op per (account, table, column, row key): newest wins.
  /// A delete's key comes from its match, so it replaces a parked upsert
  /// of the same row (and vice versa).
  static String _parkKey(Map<String, dynamic> op) {
    final row = (op['row'] as Map?) ?? (op['match'] as Map?) ?? const {};
    // A delete has no on_conflict: its match columns are its key (so a
    // composite-key delete, e.g. habit_checks {habit_id, date}, doesn't
    // collapse every parked delete of the table into one). Match columns
    // must be given in the same order as the upsert's on_conflict.
    final match = op['match'] as Map?;
    final keyColumns =
        (op['on_conflict'] as String?) ??
        (match != null && match.length > 1 ? match.keys.join(',') : 'id');
    final keys = keyColumns
        .split(',')
        .map((k) => k.trim())
        .where((k) => k != 'user_id') // may be '' before the session is ready
        .map((k) => row[k]);
    return [op['uid'] ?? '', op['table'], op['requires_column'], ...keys].join('|');
  }

  /// Moves parked ops back into the queue once per process start and then
  /// every [parkRecheck]. If the column is still missing, the first one
  /// fails and parks the rest again without a request.
  Future<void> _maybeUnpark() async {
    final last = _lastUnpark;
    if (last != null && _now().difference(last) < parkRecheck) return;
    _lastUnpark = _now();
    final parked = _store.entries(parkedBox);
    if (parked.isEmpty) return;
    _missingColumns.clear();
    final ops = parked.values.toList()
      ..sort((a, b) => (a['seq'] as int? ?? 0).compareTo(b['seq'] as int? ?? 0));
    for (final op in ops) {
      final seq = _nextSeq();
      await _store.put(queueBox, _keyFor(seq), {...op, 'seq': seq}); // keeps its uid
    }
    await _store.put(_metaBox, _seqKey, {'v': _seq});
    await _store.clear(parkedBox);
  }

  List<MapEntry<String, Map<String, dynamic>>> _ordered() {
    // Legacy ops (before v2) have no seq: they go first, in key order.
    return _store.entries(queueBox).entries.toList()
      ..sort((a, b) {
        final sa = a.value['seq'] as int? ?? -1;
        final sb = b.value['seq'] as int? ?? -1;
        final bySeq = sa.compareTo(sb);
        return bySeq != 0 ? bySeq : a.key.compareTo(b.key);
      });
  }

  static bool _belongsTo(Map<String, dynamic> op, String? uid) {
    final owner = op['uid'] as String?;
    return owner == null || owner == uid;
  }

  Future<_Outcome> _send(Map<String, dynamic> op, String uid) async {
    try {
      await _run(op, uid);
      return const _Sent();
    } catch (e) {
      var kind = classifySyncError(e);
      Object error = e;
      if (kind == SyncErrorKind.auth) {
        // Expired JWT: refresh once and try again right away.
        try {
          await _remote.refreshSession();
          await _run(op, uid);
          return const _Sent();
        } catch (e2) {
          error = e2;
          kind = classifySyncError(e2);
          // Still unauthorised after a refresh: the session is gone, wait.
          if (kind == SyncErrorKind.auth) kind = SyncErrorKind.transient;
        }
      }
      if (op['requires_column'] != null && isMissingColumnError(error)) {
        return const _Parked();
      }
      return switch (kind) {
        SyncErrorKind.permanent => _Rejected(kind, error),
        SyncErrorKind.unknown
            when (op['attempts'] as int? ?? 0) + 1 >= maxUnknownAttempts =>
          _Rejected(kind, error),
        _ => _Retry(error),
      };
    }
  }

  Future<void> _run(Map<String, dynamic> op, String uid) async {
    final table = op['table'] as String;
    if (op['action'] == SyncAction.upsert.name) {
      await _remote.upsert(
        table,
        _withUser(Map<String, dynamic>.from(op['row'] as Map), uid),
        onConflict: op['on_conflict'] as String?,
      );
    } else {
      await _remote.delete(
        table,
        _withUser(Map<String, Object>.from(op['match'] as Map), uid),
      );
    }
  }

  /// Rows written before the session was ready carry `user_id: ''`, which
  /// Postgres rejects (22P02) — fill in the real user instead.
  static Map<String, T> _withUser<T extends Object?>(Map<String, T> m, String uid) {
    if (m.containsKey('user_id') && (m['user_id'] == null || m['user_id'] == '')) {
      m['user_id'] = uid as T;
    }
    return m;
  }

  void _scheduleRetry(Object error) {
    _failures++;
    final exp = minBackoff * pow(2, min(_failures - 1, 16)).toInt();
    final capped = exp > maxBackoff ? maxBackoff : exp;
    // ±20% jitter so several devices don't retry in lock-step.
    final jitter = 0.8 + _random.nextDouble() * 0.4;
    final delay = Duration(milliseconds: (capped.inMilliseconds * jitter).round());
    _retryAt = _now().add(delay);
    _lastError = _short(error);
    debugPrint('SyncQueue: will retry in ${delay.inSeconds}s: $_lastError');
    _retryTimer?.cancel();
    _retryTimer = Timer(delay, () => unawaited(flush()));
  }

  static String _short(Object e) {
    final s = e.toString();
    return s.length > 500 ? s.substring(0, 500) : s;
  }

  // ------------------------------------------------------------ dead letters

  List<DeadLetter> deadLetters() {
    final list = [
      for (final e in _store.entries(deadBox).entries)
        DeadLetter(
          id: e.key,
          table: e.value['table'] as String,
          action: SyncAction.values.byName(e.value['action'] as String),
          reason: SyncErrorKind.values.asNameMap()[e.value['reason']] ?? SyncErrorKind.unknown,
          error: e.value['error'] as String? ?? '',
          failedAt: DateTime.tryParse(e.value['failed_at'] as String? ?? '') ?? DateTime(0),
        ),
    ]..sort((a, b) => a.id.compareTo(b.id));
    return list;
  }

  /// Puts a dead letter back at the end of the queue and flushes.
  Future<void> retryDeadLetter(String id) async {
    final op = _store.get(deadBox, id);
    if (op == null) return;
    await _store.delete(deadBox, id);
    await _enqueue({
      for (final e in op.entries)
        if (!const {'reason', 'error', 'failed_at', 'attempts', 'last_error', 'seq', 'uid'}
            .contains(e.key))
          e.key: e.value,
    });
  }

  Future<void> discardDeadLetter(String id) async {
    await _store.delete(deadBox, id);
    _emit();
  }

  // --------------------------------------------------------------- lifecycle

  /// Flushes every [interval] while the app is running.
  void startPeriodic({Duration interval = const Duration(minutes: 1)}) {
    _timer?.cancel();
    _timer = Timer.periodic(interval, (_) => unawaited(flush()));
  }

  void dispose() {
    _timer?.cancel();
    _retryTimer?.cancel();
    unawaited(_status.close());
  }

  void _emit() {
    if (!_status.isClosed) _status.add(status);
  }
}

sealed class _Outcome {
  const _Outcome();
}

final class _Sent extends _Outcome {
  const _Sent();
}

final class _Rejected extends _Outcome {
  const _Rejected(this.kind, this.error);
  final SyncErrorKind kind;
  final Object error;
}

/// The server lacks a column this op needs (migration not applied yet).
final class _Parked extends _Outcome {
  const _Parked();
}

final class _Retry extends _Outcome {
  const _Retry(this.error);
  final Object error;
}
