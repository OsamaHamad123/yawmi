import 'package:supabase_flutter/supabase_flutter.dart';

/// The server side of the SyncQueue, behind an interface so the queue's
/// retry/ordering rules can be unit-tested without a network.
abstract interface class SyncRemote {
  /// The signed-in user, or null (no session yet / signed out).
  String? get currentUserId;

  Future<void> upsert(String table, Map<String, dynamic> row, {String? onConflict});

  Future<void> delete(String table, Map<String, Object> match);

  /// Called once after an auth error (expired JWT) before retrying.
  Future<void> refreshSession();
}

class SupabaseSyncRemote implements SyncRemote {
  SupabaseSyncRemote(this._client);

  final SupabaseClient _client;

  @override
  String? get currentUserId => _client.auth.currentUser?.id;

  @override
  Future<void> upsert(String table, Map<String, dynamic> row, {String? onConflict}) =>
      _client.from(table).upsert(row, onConflict: onConflict);

  @override
  Future<void> delete(String table, Map<String, Object> match) async {
    var q = _client.from(table).delete();
    match.forEach((k, v) => q = q.eq(k, v));
    await q;
  }

  @override
  Future<void> refreshSession() => _client.auth.refreshSession();
}
