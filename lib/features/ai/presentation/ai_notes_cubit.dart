import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../domain/ai_note.dart';
import '../domain/ai_notes_repository.dart';

enum AskStatus { idle, sending, sent, failed }

class AiNotesState extends Equatable {
  const AiNotesState({this.notes = const [], this.pending = const [], this.ask = AskStatus.idle});

  /// Newest first.
  final List<AiNote> notes;
  final List<PendingQuestion> pending;
  final AskStatus ask;

  AiNotesState copyWith({List<AiNote>? notes, List<PendingQuestion>? pending, AskStatus? ask}) =>
      AiNotesState(
        notes: notes ?? this.notes,
        pending: pending ?? this.pending,
        ask: ask ?? this.ask,
      );

  @override
  List<Object?> get props => [
    notes,
    [for (final p in pending) p.id],
    ask,
  ];
}

/// One per session (lazy singleton): Today, Progress and "اسأل دأب" share
/// it. [refresh] runs on app start and resume; [onPlanChanged] lets the
/// notifications re-plan when a new plan for tomorrow arrived.
class AiNotesCubit extends Cubit<AiNotesState> {
  AiNotesCubit(this._repo, {this.onPlanChanged, this.addTask})
    : super(AiNotesState(notes: _repo.cached()));

  final AiNotesRepository _repo;
  final Future<void> Function()? onPlanChanged;

  /// Adds an accepted plan-change task to this week.
  final Future<void> Function(AiTaskIdea task)? addTask;
  bool _refreshing = false;

  Future<void> refresh() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      final before = _plans(state.notes);
      final notes = await _repo.refresh();
      final pending = await _repo.pendingQuestions();
      if (isClosed) return;
      emit(state.copyWith(notes: notes, pending: pending));
      if (_plans(notes) != before) await onPlanChanged?.call();
    } finally {
      _refreshing = false;
    }
  }

  static String _plans(List<AiNote> notes) => [
    for (final n in notes)
      if (n.kind == AiNoteKind.tomorrow) '${n.id}:${n.mainTask}',
  ].join('|');

  Future<void> setStatus(AiNote note, AiNoteStatus status) async {
    emit(
      state.copyWith(
        notes: [for (final n in state.notes) n.id == note.id ? n.withStatus(status) : n],
      ),
    );
    await _repo.setStatus(note.id, status);
  }

  Future<void> dismiss(AiNote note) => setStatus(note, AiNoteStatus.dismissed);

  /// Answers count as read once the "اسأل دأب" page shows them.
  Future<void> markAnswersSeen() async {
    for (final n in state.notes.where(
      (n) => n.kind == AiNoteKind.answer && n.status == AiNoteStatus.fresh,
    )) {
      await setStatus(n, AiNoteStatus.seen);
    }
  }

  Future<void> accept(AiNote note) async {
    for (final t in note.tasks) {
      await addTask?.call(t);
    }
    await setStatus(note, AiNoteStatus.accepted);
  }

  Future<bool> ask(String question) async {
    if (question.trim().isEmpty || state.ask == AskStatus.sending) return false;
    emit(state.copyWith(ask: AskStatus.sending));
    final ok = await _repo.ask(question);
    if (isClosed) return ok;
    emit(state.copyWith(ask: ok ? AskStatus.sent : AskStatus.failed));
    if (ok) emit(state.copyWith(pending: await _repo.pendingQuestions()));
    return ok;
  }
}
