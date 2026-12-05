import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/models/money_enums.dart';
import '../../../core/utils/dates.dart';

part 'receivable.freezed.dart';
part 'receivable.g.dart';

enum ReceivableStatus { open, paid }

/// Money owed to Osama (J5): one row of `receivables`.
/// Cache: LocalStore box `receivables`, key = id.
@freezed
abstract class Receivable with _$Receivable {
  const factory Receivable({
    required String id,
    required String userId,
    required double amount,
    @Default(Currency.usd) Currency currency,

    /// Free text: a client, a friend, a project.
    required String fromWhom,

    /// When the money should arrive; the reminder fires on this day.
    @DateOnlyConverter() DateTime? expectedOn,

    /// Last time he chased it; the weekly follow-up counts from here.
    @DateOnlyConverter() DateTime? lastFollowUpOn,
    String? note,
    @Default(ReceivableStatus.open) ReceivableStatus status,
    @DateOnlyConverter() DateTime? paidOn,
    @UtcDateTimeConverter() required DateTime createdAt,
  }) = _Receivable;

  const Receivable._();

  factory Receivable.fromJson(Map<String, dynamic> json) =>
      _$ReceivableFromJson(json);

  bool get isOpen => status == ReceivableStatus.open;

  /// Open and its expected day is before [today].
  bool isOverdue(DateTime today) =>
      isOpen &&
      expectedOn != null &&
      expectedOn!.isBefore(Dates.dateOnly(today));
}
