import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/features/ai/domain/ai_note.dart';

Map<String, dynamic> _row(
  String id,
  String kind, {
  String? forDate,
  String status = 'new',
  Map<String, dynamic>? data,
  String created = '2026-12-06T10:00:00Z',
}) => {
  'id': id,
  'kind': kind,
  'for_date': forDate,
  'title': null,
  'body': 'نص',
  'data': data ?? <String, dynamic>{},
  'status': status,
  'created_at': created,
};

void main() {
  final day = DateTime(2026, 12, 7);

  test('reads a row; unknown kinds and empty bodies are dropped', () {
    final n = AiNote.fromRow(
      _row(
        '1',
        'plan_change',
        data: {
          'tasks': [
            {'title': 'مشي ٢٠ د', 'area_id': 'health'},
            {'title': ''},
            'junk',
          ],
        },
      ),
    )!;
    expect(n.kind, AiNoteKind.planChange);
    expect(n.tasks, [const AiTaskIdea(title: 'مشي ٢٠ د', areaId: 'health')]);
    expect(AiNote.fromRow(_row('2', 'poem')), isNull);
    expect(AiNote.fromRow({..._row('3', 'insight'), 'body': '  '}), isNull);
  });

  test('cache round trip keeps everything', () {
    final n = AiNote.fromRow(
      _row('1', 'tomorrow', forDate: '2026-12-07', status: 'seen', data: {'main_task': 'API'}),
    )!;
    expect(AiNote.fromRow(n.toRow()), n);
  });

  test("plan for a day, Today's notes, answers", () {
    final notes = [
      for (final r in [
        _row('t', 'tomorrow', forDate: '2026-12-07', data: {'main_task': 'API'}),
        _row('n', 'nudge', forDate: '2026-12-07', status: 'dismissed'),
        _row('old', 'tomorrow', forDate: '2026-12-06', data: {'main_task': 'old'}),
        _row('a1', 'answer'),
        _row('a2', 'answer', status: 'seen'),
        _row('i', 'insight', status: 'accepted'),
      ])
        AiNote.fromRow(r)!,
    ];
    expect(AiNotes.mainTaskFor(notes, day), 'API');
    expect(AiNotes.mainTaskFor(notes, DateTime(2026, 12, 8)), isNull);
    expect(AiNotes.forToday(notes, day).map((n) => n.id), ['t']);
    expect(AiNotes.unreadAnswers(notes), 1);
    expect(AiNotes.answers(notes).length, 2);
    expect(AiNotes.insights(notes), isEmpty);
  });
}
