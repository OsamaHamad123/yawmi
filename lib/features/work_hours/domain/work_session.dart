import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/utils/dates.dart';

part 'work_session.freezed.dart';
part 'work_session.g.dart';

/// Time worked for a client on a local [date]: one row of `work_sessions`.
@freezed
abstract class WorkSession with _$WorkSession {
  const factory WorkSession({
    required String id,
    required String userId,
    required String clientId,
    @DateOnlyConverter() required DateTime date,

    /// 1..1440 (the table's check).
    required int minutes,
    String? note,

    /// When these hours went into an invoice; null = still owed.
    @NullableUtcDateTimeConverter() DateTime? billedAt,
    @UtcDateTimeConverter() required DateTime createdAt,
  }) = _WorkSession;

  const WorkSession._();

  factory WorkSession.fromJson(Map<String, dynamic> json) => _$WorkSessionFromJson(json);

  bool get billed => billedAt != null;

  static const maxMinutes = 1440;
}
