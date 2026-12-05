import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/dates.dart';

part 'task.freezed.dart';
part 'task.g.dart';

/// Who created a free task: Osama, or Claude during the Friday review.
enum TaskSource { user, claude }

/// A free task for one program week (`tasks` table). The id is a client-side
/// uuid so the task can be shown and cached before the server sees it.
/// Cache: LocalStore box `tasks`, key = id.
@freezed
abstract class Task with _$Task {
  const factory Task({
    required String id,
    required String userId,
    String? areaId,
    @DateOnlyConverter() required DateTime weekStart,
    required String title,
    String? details,
    @Default(false) bool done,
    @NullableUtcDateTimeConverter() DateTime? doneAt,
    @Default(TaskSource.user) TaskSource source,
    @UtcDateTimeConverter() required DateTime createdAt,
  }) = _Task;

  factory Task.fromJson(Map<String, dynamic> json) => _$TaskFromJson(json);
}
