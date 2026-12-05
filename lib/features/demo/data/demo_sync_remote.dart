import '../../../core/sync/sync_remote.dart';
import 'demo_auth_repository.dart';

/// "Sends" every queued write to nowhere: sync is disabled in demo mode, but
/// the queue still drains, so the UI shows the normal "all synced" state
/// instead of a growing pending badge in the screenshots.
class DemoSyncRemote implements SyncRemote {
  @override
  String? get currentUserId => DemoAuthRepository.demoUserId;

  @override
  Future<void> upsert(
    String table,
    Map<String, dynamic> row, {
    String? onConflict,
  }) async {}

  @override
  Future<void> delete(String table, Map<String, Object> match) async {}

  @override
  Future<void> refreshSession() async {}
}
