import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/models/money_enums.dart';
import '../../../core/utils/dates.dart';

part 'work_client.freezed.dart';
part 'work_client.g.dart';

/// Someone who pays by the hour: one row of `work_clients`.
/// The name and rate are typed by the user; none live in code.
@freezed
abstract class WorkClient with _$WorkClient {
  const factory WorkClient({
    required String id,
    required String userId,
    required String name,

    /// Per hour, in [currency]. Null = not set (hours still count).
    double? hourlyRate,
    @Default(Currency.usd) Currency currency,

    /// False = hidden from Today; its history stays.
    @Default(true) bool active,
    @UtcDateTimeConverter() required DateTime createdAt,
  }) = _WorkClient;

  factory WorkClient.fromJson(Map<String, dynamic> json) => _$WorkClientFromJson(json);
}
