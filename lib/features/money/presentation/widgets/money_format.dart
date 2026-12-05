import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/money_enums.dart';
import '../../domain/money_calculator.dart';

/// Formatting + labels shared by the money widgets.
abstract final class MoneyFormat {
  static final _num = NumberFormat('#,##0.##', 'en');

  static String amount(double v, Currency c) => switch (c) {
        Currency.egp => '${number(v)} ${S.egp}',
        Currency.usd => '${S.usd}${number(v)}',
      };

  static String number(double v) => arNum(_num.format(v));

  /// "1,200 ج.م + $50" (skips zero parts; shows "0 ج.م" when both are zero).
  static String both(CurrencyAmounts a) {
    final parts = [
      if (a.egp != 0 || a.usd == 0) amount(a.egp, Currency.egp),
      if (a.usd != 0) amount(a.usd, Currency.usd),
    ];
    return parts.join(' + ');
  }

  static String shortDate(DateTime d) => arNum('${d.day}/${d.month}');

  static String category(ExpenseCategory c) => switch (c) {
        ExpenseCategory.food => MoneyStrings.catFood,
        ExpenseCategory.coffee => MoneyStrings.catCoffee,
        ExpenseCategory.transport => MoneyStrings.catTransport,
        ExpenseCategory.subs => MoneyStrings.catSubs,
        ExpenseCategory.wife => MoneyStrings.catWife,
        ExpenseCategory.clothes => MoneyStrings.catClothes,
        ExpenseCategory.outing => MoneyStrings.catOuting,
        ExpenseCategory.tools => MoneyStrings.catTools,
        ExpenseCategory.other => MoneyStrings.catOther,
      };

  static IconData categoryIcon(ExpenseCategory c) => switch (c) {
        ExpenseCategory.food => Icons.restaurant_rounded,
        ExpenseCategory.coffee => Icons.local_cafe_rounded,
        ExpenseCategory.transport => Icons.directions_bus_rounded,
        ExpenseCategory.subs => Icons.subscriptions_rounded,
        ExpenseCategory.wife => Icons.favorite_rounded,
        ExpenseCategory.clothes => Icons.checkroom_rounded,
        ExpenseCategory.outing => Icons.park_rounded,
        ExpenseCategory.tools => Icons.build_rounded,
        ExpenseCategory.other => Icons.more_horiz_rounded,
      };

  static String source(IncomeSource s) => switch (s) {
        IncomeSource.friend => MoneyStrings.srcFriend,
        IncomeSource.ownClient => MoneyStrings.srcOwnClient,
        IncomeSource.retainer => MoneyStrings.srcRetainer,
        IncomeSource.hourly => MoneyStrings.srcHourly,
        IncomeSource.other => MoneyStrings.srcOther,
      };
}
