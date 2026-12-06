import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/storage/local_store.dart';
import '../domain/ai_note.dart';
import '../domain/ai_notes_repository.dart';

/// `ai_notes` (Claude writes, RLS: own rows) cached in the `ai_notes` box,
/// and `ai_requests` rows of kind `question`.
class SupabaseAiNotesRepository implements AiNotesRepository {
  SupabaseAiNotesRepository(this._client, this._store);

  final SupabaseClient _client;
  final LocalStore _store;
  static const box = 'ai_notes';

  /// Older notes aren't shown anywhere; keeps the cache small.
  static const keepDays = 30;

  @override
  List<AiNote> cached() => readCache(_store);

  /// Also used by the notification planner (background isolate: cache only).
  static List<AiNote> readCache(LocalStore store) {
    final notes = [for (final r in store.values(box)) ?AiNote.fromRow(r)]
      ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return notes;
  }

  @override
  Future<List<AiNote>> refresh() async {
    try {
      final since = DateTime.now().subtract(const Duration(days: keepDays));
      final rows = await _client
          .from(box)
          .select('id, kind, for_date, title, body, data, status, created_at')
          .gte('created_at', since.toUtc().toIso8601String())
          .order('created_at', ascending: false)
          .limit(100);
      final notes = [for (final r in rows) ?AiNote.fromRow(r)];
      // A status changed offline wins over the server's until it syncs.
      final local = {for (final n in cached()) n.id: n};
      await _store.clear(box);
      await _store.putAll(box, {
        for (final n in notes) n.id: _keepLocalStatus(n, local[n.id]).toRow(),
      });
    } catch (e) {
      debugPrint('ai_notes refresh failed: $e');
    }
    return cached();
  }

  static AiNote _keepLocalStatus(AiNote server, AiNote? local) =>
      local != null && local.status.index > server.status.index
      ? server.withStatus(local.status)
      : server;

  @override
  Future<void> setStatus(String id, AiNoteStatus status) async {
    final row = _store.get(box, id);
    if (row != null) await _store.put(box, id, {...row, 'status': status.wire});
    try {
      await _client.from(box).update({'status': status.wire}).eq('id', id);
    } catch (e) {
      debugPrint('ai_notes status failed: $e');
    }
  }

  @override
  Future<bool> ask(String question) async {
    final q = question.trim();
    if (q.isEmpty) return false;
    try {
      await _client.from('ai_requests').insert({
        'kind': 'question',
        'question': q.length > 300 ? q.substring(0, 300) : q,
      });
      return true;
    } catch (e) {
      debugPrint('ai_requests question failed: $e');
      return false;
    }
  }

  @override
  Future<List<PendingQuestion>> pendingQuestions() async {
    try {
      final rows = await _client
          .from('ai_requests')
          .select('id, question, created_at')
          .eq('kind', 'question')
          .eq('status', 'pending')
          .order('created_at', ascending: false)
          .limit(20);
      return [for (final r in rows) ?pending(r)];
    } catch (_) {
      return const [];
    }
  }

  @visibleForTesting
  static PendingQuestion? pending(Map<String, dynamic> r) {
    final id = r['id'], q = r['question'];
    if (id is! String || q is! String) return null;
    return PendingQuestion(
      id,
      q,
      DateTime.tryParse('${r['created_at']}')?.toLocal() ?? DateTime.now(),
    );
  }
}
