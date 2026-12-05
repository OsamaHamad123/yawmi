import 'package:freezed_annotation/freezed_annotation.dart';

import '../utils/dates.dart';
import 'money_enums.dart';

part 'income.freezed.dart';
part 'income.g.dart';

/// One row of `income`. Client-generated uuid id.
/// Cache: LocalStore box `income`, key = id (the full [toJson]).
// makeCollectionsUnmodifiable: false: same compiler issue as DayLog's list
// (freezed's unmodifiable wrapper breaks the const constructor). The map is
// never mutated in place (copyWith).
@Freezed(makeCollectionsUnmodifiable: false)
abstract class Income with _$Income {
  const factory Income({
    required String id,
    required String userId,
    @DateOnlyConverter() required DateTime date,
    @UtcDateTimeConverter() required DateTime createdAt,
    required double amount,
    @Default(Currency.usd) Currency currency,
    required IncomeSource source,
    String? note,

    /// How this income was split into envelopes (J4), in its own currency,
    /// e.g. `{"savings": 75, "debt": 50, "work": 15, "vault": 360}`.
    /// Null = not split. Bookkeeping only: no money moves. Column added by
    /// migration 20261207000300, synced in its own op (see
    /// SupabaseMoneyRepository.setAllocation).
    Map<String, double>? allocation,
  }) = _Income;

  const Income._();

  factory Income.fromJson(Map<String, dynamic> json) => _$IncomeFromJson(json);

  /// Column name of [allocation]; also the marker that a server row comes
  /// from a schema that has it (see [fromServer]).
  static const allocationColumn = 'allocation';

  /// A server row merged with the [cached] copy: keeps the local split
  /// while the server has no such column, or when the local one is newer
  /// ([keepLocalAllocation]: unsent / parked write).
  factory Income.fromServer(
    Map<String, dynamic> row, {
    Map<String, dynamic>? cached,
    bool keepLocalAllocation = false,
  }) {
    final hasLocal = cached != null && cached[allocationColumn] != null;
    final keep =
        hasLocal && (keepLocalAllocation || !row.containsKey(allocationColumn));
    return Income.fromJson(
      keep ? {...row, allocationColumn: cached[allocationColumn]} : row,
    );
  }

  /// The row without [allocation]: what every server version accepts.
  Map<String, dynamic> toServerRow() => toJson()..remove(allocationColumn);
}
