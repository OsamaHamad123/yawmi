import 'package:equatable/equatable.dart';

import '../../../core/utils/dates.dart';

/// What Claude writes back (table `ai_notes`, docs/ai/). See the migration
/// 20261211000600_ai_notes.sql for what each kind means.
enum AiNoteKind {
  tomorrow('tomorrow'),
  nudge('nudge'),
  insight('insight'),
  answer('answer'),
  planChange('plan_change');

  const AiNoteKind(this.wire);
  final String wire;

  static AiNoteKind? parse(Object? s) {
    for (final k in values) {
      if (k.wire == s) return k;
    }
    return null;
  }
}

enum AiNoteStatus {
  fresh('new'),
  seen('seen'),
  accepted('accepted'),
  dismissed('dismissed');

  const AiNoteStatus(this.wire);
  final String wire;

  static AiNoteStatus parse(Object? s) =>
      values.firstWhere((v) => v.wire == s, orElse: () => AiNoteStatus.fresh);
}

/// A task Claude suggests (plan_change): added to this week on accept.
class AiTaskIdea extends Equatable {
  const AiTaskIdea({required this.title, this.areaId});

  final String title;
  final String? areaId;

  @override
  List<Object?> get props => [title, areaId];
}

class AiNote extends Equatable {
  const AiNote({
    required this.id,
    required this.kind,
    required this.body,
    required this.createdAt,
    this.forDate,
    this.title,
    this.mainTask,
    this.question,
    this.tasks = const [],
    this.status = AiNoteStatus.fresh,
  });

  final String id;
  final AiNoteKind kind;
  final DateTime? forDate;
  final String? title;
  final String body;

  /// tomorrow: the one thing for [forDate] (fills the morning brief and
  /// the Tomorrow card's ideas).
  final String? mainTask;

  /// answer: the question it answers.
  final String? question;

  /// plan_change: tasks to add to this week when accepted.
  final List<AiTaskIdea> tasks;
  final AiNoteStatus status;
  final DateTime createdAt;

  bool get open => status == AiNoteStatus.fresh || status == AiNoteStatus.seen;

  AiNote withStatus(AiNoteStatus s) => AiNote(
    id: id,
    kind: kind,
    body: body,
    createdAt: createdAt,
    forDate: forDate,
    title: title,
    mainTask: mainTask,
    question: question,
    tasks: tasks,
    status: s,
  );

  /// A server / cache row; null when it can't be read (unknown kind, no body).
  static AiNote? fromRow(Map<String, dynamic> r) {
    final kind = AiNoteKind.parse(r['kind']);
    final body = r['body'];
    final id = r['id'];
    if (kind == null || body is! String || body.trim().isEmpty || id is! String) return null;
    final data = r['data'] is Map
        ? Map<String, dynamic>.from(r['data'] as Map)
        : <String, dynamic>{};
    String? text(Object? v) => v is String && v.trim().isNotEmpty ? v.trim() : null;
    final tasks = <AiTaskIdea>[];
    if (data['tasks'] case final List<Object?> list) {
      for (final t in list) {
        if (t is! Map) continue;
        final title = text(t['title']);
        if (title != null) tasks.add(AiTaskIdea(title: title, areaId: text(t['area_id'])));
      }
    }
    return AiNote(
      id: id,
      kind: kind,
      body: body.trim(),
      createdAt: DateTime.tryParse('${r['created_at']}')?.toLocal() ?? DateTime(2000),
      forDate: r['for_date'] == null ? null : DateTime.tryParse('${r['for_date']}'),
      title: text(r['title']),
      mainTask: text(data['main_task']),
      question: text(data['question']),
      tasks: tasks,
      status: AiNoteStatus.parse(r['status']),
    );
  }

  Map<String, dynamic> toRow() => {
    'id': id,
    'kind': kind.wire,
    'body': body,
    'created_at': createdAt.toUtc().toIso8601String(),
    'for_date': forDate == null ? null : Dates.key(forDate!),
    'title': title,
    'data': {
      'main_task': ?mainTask,
      'question': ?question,
      if (tasks.isNotEmpty)
        'tasks': [
          for (final t in tasks) {'title': t.title, 'area_id': ?t.areaId},
        ],
    },
    'status': status.wire,
  };

  @override
  List<Object?> get props => [
    id,
    kind,
    forDate,
    title,
    body,
    mainTask,
    question,
    tasks,
    status,
    createdAt,
  ];
}

/// Pure picks over a list of notes (newest first), shared by the UI and
/// the notification planner.
abstract final class AiNotes {
  static bool _sameDay(DateTime? a, DateTime b) => a != null && Dates.key(a) == Dates.key(b);

  /// Claude's plan for [day] (main task), if it wrote one.
  static String? mainTaskFor(Iterable<AiNote> notes, DateTime day) {
    for (final n in notes) {
      if (n.kind == AiNoteKind.tomorrow && _sameDay(n.forDate, day) && n.mainTask != null) {
        return n.mainTask;
      }
    }
    return null;
  }

  /// The plan + nudge for [day] still worth showing on Today.
  static List<AiNote> forToday(Iterable<AiNote> notes, DateTime day) => [
    for (final n in notes)
      if ((n.kind == AiNoteKind.tomorrow || n.kind == AiNoteKind.nudge) &&
          n.open &&
          _sameDay(n.forDate, day))
        n,
  ];

  static List<AiNote> insights(Iterable<AiNote> notes) => [
    for (final n in notes)
      if (n.kind == AiNoteKind.insight && n.open) n,
  ].take(3).toList();

  static List<AiNote> planChanges(Iterable<AiNote> notes) => [
    for (final n in notes)
      if (n.kind == AiNoteKind.planChange && n.open) n,
  ];

  static List<AiNote> answers(Iterable<AiNote> notes) => [
    for (final n in notes)
      if (n.kind == AiNoteKind.answer && n.status != AiNoteStatus.dismissed) n,
  ];

  static int unreadAnswers(Iterable<AiNote> notes) =>
      notes.where((n) => n.kind == AiNoteKind.answer && n.status == AiNoteStatus.fresh).length;
}
