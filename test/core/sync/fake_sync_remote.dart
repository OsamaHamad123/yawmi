import 'dart:async';

import 'package:yawmi/core/sync/sync_remote.dart';

/// Records every call; `nextErrors` makes the next calls throw, in order;
/// `gate` holds calls until completed.
class FakeRemote implements SyncRemote {
  @override
  String? currentUserId = 'u1';
  final calls = <String>[];
  final sentRows = <Map<String, dynamic>>[];
  final nextErrors = <Object>[];
  int refreshes = 0;
  Completer<void>? gate;

  Future<void> _maybeFail(String call) async {
    calls.add(call);
    final g = gate;
    if (g != null) await g.future;
    if (nextErrors.isNotEmpty) throw nextErrors.removeAt(0);
  }

  @override
  Future<void> upsert(String table, Map<String, dynamic> row, {String? onConflict}) async {
    await _maybeFail('upsert:$table:${row['id'] ?? row['date']}');
    sentRows.add(row);
  }

  @override
  Future<void> delete(String table, Map<String, Object> match) =>
      _maybeFail('delete:$table:${match['id']}');

  @override
  Future<void> refreshSession() async => refreshes++;
}
