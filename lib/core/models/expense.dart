import 'package:freezed_annotation/freezed_annotation.dart';

import '../utils/dates.dart';
import 'money_enums.dart';

part 'expense.freezed.dart';
part 'expense.g.dart';

/// One row of `expenses`. The id is generated on the device (uuid v4) so the
/// row can be cached and shown before the server ever sees it.
/// Cache: LocalStore box `expenses`, key = id (the full [toJson], incl.
/// `is_work`). Server writes go through `enqueueExpenseUpsert`, which keeps
/// `is_work` out of the main op (see there).
@freezed
abstract class Expense with _$Expense {
  const factory Expense({
    required String id,
    required String userId,
    @DateOnlyConverter() required DateTime date,
    @UtcDateTimeConverter() required DateTime createdAt,
    required double amount,
    @Default(Currency.egp) Currency currency,
    required ExpenseCategory category,
    String? note,

    /// A work expense (Claude, a domain, ...): paid from the work envelope,
    /// so it is left out of personal totals, limits and the runway.
    /// Column added by migration 20261207000300.
    @Default(false) bool isWork,
  }) = _Expense;

  const Expense._();

  factory Expense.fromJson(Map<String, dynamic> json) =>
      _$ExpenseFromJson(json);

  /// Column name of [isWork]; also the marker that a server row comes from
  /// a schema that has it (see [fromServer]).
  static const workColumn = 'is_work';

  /// A row pulled from the server, merged with the [cached] copy: before
  /// the migration the server row has no `is_work`, and the flag only
  /// exists locally, so it is kept instead of being reset to false.
  /// [keepLocalWork]: the local value is newer (an unsent / parked write).
  factory Expense.fromServer(
    Map<String, dynamic> row, {
    Map<String, dynamic>? cached,
    bool keepLocalWork = false,
  }) {
    final local = cached?[workColumn];
    final keep =
        local != null && (keepLocalWork || !row.containsKey(workColumn));
    return Expense.fromJson(keep ? {...row, workColumn: local} : row);
  }

  /// The row without [isWork]: what every server version accepts.
  Map<String, dynamic> toServerRow() => toJson()..remove(workColumn);
}
