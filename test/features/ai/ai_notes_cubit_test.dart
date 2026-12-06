import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/features/ai/domain/ai_note.dart';
import 'package:yawmi/features/ai/domain/ai_notes_repository.dart';
import 'package:yawmi/features/ai/presentation/ai_notes_cubit.dart';

class _FakeRepo implements AiNotesRepository {
  List<AiNote> server = [];
  List<AiNote> cache = [];
  final statuses = <String, AiNoteStatus>{};
  final asked = <String>[];
  bool askOk = true;

  @override
  List<AiNote> cached() => cache;

  @override
  Future<List<AiNote>> refresh() async => cache = server;

  @override
  Future<void> setStatus(String id, AiNoteStatus status) async => statuses[id] = status;

  @override
  Future<bool> ask(String question) async {
    asked.add(question);
    return askOk;
  }

  @override
  Future<List<PendingQuestion>> pendingQuestions() async => [
    for (final q in asked) PendingQuestion(q, q, DateTime(2026)),
  ];
}

AiNote _note(String id, AiNoteKind kind, {String? task, List<AiTaskIdea> tasks = const []}) =>
    AiNote(
      id: id,
      kind: kind,
      body: 'b',
      createdAt: DateTime(2026, 12, 6),
      forDate: DateTime(2026, 12, 7),
      mainTask: task,
      tasks: tasks,
    );

void main() {
  test('refresh re-plans notifications only when the plan changed', () async {
    final repo = _FakeRepo();
    var replans = 0;
    final cubit = AiNotesCubit(repo, onPlanChanged: () async => replans++);
    repo.server = [_note('i', AiNoteKind.insight)];
    await cubit.refresh();
    expect(replans, 0);
    repo.server = [_note('t', AiNoteKind.tomorrow, task: 'API')];
    await cubit.refresh();
    expect(replans, 1);
    await cubit.refresh();
    expect(replans, 1);
    expect(cubit.state.notes.single.id, 't');
  });

  test('accept adds the tasks, then marks it accepted', () async {
    final repo = _FakeRepo();
    final added = <String>[];
    final note = _note(
      'p',
      AiNoteKind.planChange,
      tasks: const [
        AiTaskIdea(title: 'a'),
        AiTaskIdea(title: 'b'),
      ],
    );
    repo.cache = [note];
    final cubit = AiNotesCubit(repo, addTask: (t) async => added.add(t.title));
    await cubit.accept(note);
    expect(added, ['a', 'b']);
    expect(repo.statuses['p'], AiNoteStatus.accepted);
    expect(cubit.state.notes.single.open, isFalse);
  });

  test('ask: empty is ignored, sent shows as pending, failure is reported', () async {
    final repo = _FakeRepo();
    final cubit = AiNotesCubit(repo);
    expect(await cubit.ask('  '), isFalse);
    expect(await cubit.ask('كم صرفت؟'), isTrue);
    expect(cubit.state.ask, AskStatus.sent);
    expect(cubit.state.pending.single.text, 'كم صرفت؟');
    repo.askOk = false;
    expect(await cubit.ask('تاني'), isFalse);
    expect(cubit.state.ask, AskStatus.failed);
  });
}
