import 'package:json_annotation/json_annotation.dart';

/// Values match the Postgres check constraints exactly.
enum Currency {
  @JsonValue('EGP')
  egp,
  @JsonValue('USD')
  usd,
}

enum ExpenseCategory { food, coffee, transport, subs, wife, clothes, outing, tools, other }

enum IncomeSource {
  friend,
  @JsonValue('own_client')
  ownClient,
  retainer,
  hourly,
  other,
}
