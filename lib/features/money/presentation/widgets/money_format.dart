import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/money_enums.dart';
import '../../domain/expense_habits.dart';
import '../../domain/money_calculator.dart';

/// Formatting + labels shared by the money widgets.
abstract final class MoneyFormat {
  static final _num = NumberFormat('#,##0.##', 'en');
  static final _whole = NumberFormat('#,##0', 'en');

  /// Right-to-left isolate / pop isolate (escapes: raw code points in a
  /// literal are a lint, and invisible in review).
  static final _rli = String.fromCharCode(0x2067);
  static final _pdi = String.fromCharCode(0x2069);

  /// Narrow no-break space: the thousands separator. In Arabic-Indic digits
  /// the comma (٬) and the decimal point (٫) look almost the same, so
  /// "١٬٢٠٠" could read as 1.2; a gap can't be mistaken for a decimal.
  static final _gap = String.fromCharCode(0x202F);

  /// Below this, no separator at all ("٩٨٥٠"): easier to read than any mark.
  static const groupFrom = 10000;

  /// "١٢٠ ج.م" / "٥٠ $": number first, then the symbol, for both
  /// currencies (UX §8.2). Wrapped in an RTL isolate so "$" never jumps.
  /// Pounds are whole (piastres are noise here); dollars keep cents (٫).
  static String amount(double v, Currency c) => switch (c) {
    Currency.egp => egp(v),
    Currency.usd => '$_rli${number(v)} ${S.usd}$_pdi',
  };

  /// EGP amount rounded to whole pounds.
  static String egp(double v) => '${_digits(_whole, v)} ${S.egp}';

  /// Up to two decimals (٫), grouped from [groupFrom] with a thin gap.
  static String number(double v) => _digits(_num, v);

  static String _digits(NumberFormat f, double v) {
    final text = f.format(v);
    return arNum(text.replaceAll(',', v.abs() >= groupFrom ? _gap : ''));
  }

  /// "1,200 ج.م + 50 $" (skips zero parts; shows "0 ج.م" when both are zero).
  static String both(CurrencyAmounts a) {
    final parts = [
      if (a.egp != 0 || a.usd == 0) amount(a.egp, Currency.egp),
      if (a.usd != 0) amount(a.usd, Currency.usd),
    ];
    return parts.join(' + ');
  }

  static String shortDate(DateTime d) => arNum('${d.day}/${d.month}');

  /// Device-only custom labels (Settings, `ExpenseCategoriesSettingsRow`).
  /// Static like [DsHaptics.enabled]: set at startup and on every change.
  static CategoryPrefs labels = CategoryPrefs.none;

  /// The custom label, else the default one.
  static String category(ExpenseCategory c) => labels.labelOf(c) ?? defaultCategory(c);

  static String defaultCategory(ExpenseCategory c) => switch (c) {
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
    ExpenseCategory.food => DsIcons.forkKnife,
    ExpenseCategory.coffee => DsIcons.coffee,
    ExpenseCategory.transport => DsIcons.bus,
    ExpenseCategory.subs => DsIcons.repeat,
    ExpenseCategory.wife => DsIcons.heart,
    ExpenseCategory.clothes => DsIcons.tShirt,
    ExpenseCategory.outing => DsIcons.sun,
    ExpenseCategory.tools => DsIcons.wrench,
    ExpenseCategory.other => DsIcons.dotsThree,
  };

  static String source(IncomeSource s) => switch (s) {
    IncomeSource.friend => MoneyStrings.srcFriend,
    IncomeSource.ownClient => MoneyStrings.srcOwnClient,
    IncomeSource.retainer => MoneyStrings.srcRetainer,
    IncomeSource.hourly => MoneyStrings.srcHourly,
    IncomeSource.other => MoneyStrings.srcOther,
  };

  static IconData sourceIcon(IncomeSource s) => switch (s) {
    IncomeSource.friend => DsIcons.user,
    IncomeSource.ownClient => DsIcons.briefcase,
    IncomeSource.retainer => DsIcons.repeat,
    IncomeSource.hourly => DsIcons.timer,
    IncomeSource.other => DsIcons.coins,
  };
}
