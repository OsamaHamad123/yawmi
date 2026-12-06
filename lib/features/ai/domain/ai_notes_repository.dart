import 'ai_note.dart';

/// A question still waiting for Claude (`ai_requests`, kind question).
class PendingQuestion {
  const PendingQuestion(this.id, this.text, this.askedAt);

  final String id;
  final String text;
  final DateTime askedAt;
}

/// Claude's notes ([AiNote]) and the "اسأل دأب" questions. Reads are cached
/// (Hive) so Today, Progress and the 07:30 brief work offline.
abstract interface class AiNotesRepository {
  /// Newest first, from the cache (synchronous).
  List<AiNote> cached();

  /// Pulls recent notes into the cache; returns them (cache on failure).
  Future<List<AiNote>> refresh();

  /// Local first, then the server (best effort).
  Future<void> setStatus(String id, AiNoteStatus status);

  Future<bool> ask(String question);

  Future<List<PendingQuestion>> pendingQuestions();
}
