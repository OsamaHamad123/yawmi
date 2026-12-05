import 'package:equatable/equatable.dart';

import '../../../core/models/expense.dart';
import '../../../core/models/income.dart';
import '../../../core/models/money_enums.dart';

/// Amount split by currency. We never silently add EGP to USD: they are
/// only combined when the user has set an exchange rate.
class CurrencyAmounts extends Equatable {
  const CurrencyAmounts({this.egp = 0, this.usd = 0});

  final double egp;
  final double usd;

  CurrencyAmounts add(double amount, Currency currency) => switch (currency) {
        Currency.egp => CurrencyAmounts(egp: egp + amount, usd: usd),
        Currency.usd => CurrencyAmounts(egp: egp, usd: usd + amount),
      };

  /// Everything in EGP, or null without a rate.
  double? inEgp(double? rate) => rate == null ? null : egp + usd * rate;

  bool get isZero => egp == 0 && usd == 0;

  @override
  List<Object?> get props => [egp, usd];
}

class CategoryTotal extends Equatable {
  const CategoryTotal(this.category, this.amounts, this.weight);

  final ExpenseCategory category;
  final CurrencyAmounts amounts;

  /// Bar length 0..1 relative to the biggest category.
  final double weight;

  @override
  List<Object?> get props => [category, amounts, weight];
}

/// Everything the Money screen shows, computed once per state change.
class MoneyOverview extends Equatable {
  const MoneyOverview({
    required this.last30,
    required this.byCategory,
    required this.incomeThisMonth,
    required this.spendThisMonth,
    required this.rate,
  });

  final CurrencyAmounts last30;
  final List<CategoryTotal> byCategory;
  final CurrencyAmounts incomeThisMonth;
  final CurrencyAmounts spendThisMonth;
  final double? rate;

  @override
  List<Object?> get props => [last30, byCategory, incomeThisMonth, spendThisMonth, rate];
}

/// Pure money math (no Flutter, no IO) so it is trivial to unit test.
abstract final class MoneyCalculator {
  /// First day of the "last 30 days" window that ends on [today].
  static DateTime last30Start(DateTime today) =>
      DateTime(today.year, today.month, today.day - 29);

  static DateTime monthStart(DateTime today) => DateTime(today.year, today.month);

  /// The range the screen needs: covers both the 30-day window and the
  /// current calendar month (on the 31st the month starts before day -29).
  static DateTime rangeStart(DateTime today) {
    final a = last30Start(today);
    final b = monthStart(today);
    return a.isBefore(b) ? a : b;
  }

  static bool _inRange(DateTime d, DateTime from, DateTime to) =>
      !d.isBefore(from) && !d.isAfter(to);

  static MoneyOverview overview({
    required List<Expense> expenses,
    required List<Income> income,
    required DateTime today,
    required double? rate,
  }) {
    final from30 = last30Start(today);
    final fromMonth = monthStart(today);

    var last30 = const CurrencyAmounts();
    var spendMonth = const CurrencyAmounts();
    final cats = <ExpenseCategory, CurrencyAmounts>{};
    for (final e in expenses) {
      if (_inRange(e.date, from30, today)) {
        last30 = last30.add(e.amount, e.currency);
        cats[e.category] = (cats[e.category] ?? const CurrencyAmounts()).add(e.amount, e.currency);
      }
      if (_inRange(e.date, fromMonth, today)) {
        spendMonth = spendMonth.add(e.amount, e.currency);
      }
    }

    var incomeMonth = const CurrencyAmounts();
    for (final i in income) {
      if (_inRange(i.date, fromMonth, today)) {
        incomeMonth = incomeMonth.add(i.amount, i.currency);
      }
    }

    // Bar length: with a rate everything is compared in EGP; without one we
    // can only compare the EGP part honestly (USD amounts still show as text).
    double metric(CurrencyAmounts a) => a.inEgp(rate) ?? a.egp;
    final maxMetric = cats.values.fold<double>(0, (m, a) => metric(a) > m ? metric(a) : m);
    final byCategory = cats.entries
        .map((e) => CategoryTotal(
              e.key,
              e.value,
              maxMetric == 0 ? 0 : metric(e.value) / maxMetric,
            ))
        .toList()
      ..sort((a, b) => b.weight.compareTo(a.weight));

    return MoneyOverview(
      last30: last30,
      byCategory: byCategory,
      incomeThisMonth: incomeMonth,
      spendThisMonth: spendMonth,
      rate: rate,
    );
  }
}
