import 'package:equatable/equatable.dart';

import '../../../core/models/expense.dart';
import '../../../core/models/income.dart';
import '../../../core/models/money_enums.dart';
import 'allocation.dart';
import 'money_calculator.dart';

/// How close a category is to its monthly limit.
enum BudgetLevel {
  /// Under 80%.
  ok,

  /// 80% .. <100%: "القهوة وصلت ٨٠٪ من ميزانيتها".
  warn,

  /// 100% or more.
  over,
}

/// One row of "وين راحت": what was spent on [category] this month, and its
/// optional monthly limit (both in EGP).
class CategoryBudget extends Equatable {
  const CategoryBudget({
    required this.category,
    required this.amounts,
    required this.spentEgp,
    required this.weight,
    this.limit,
  });

  final ExpenseCategory category;

  /// What was spent, per currency (shown as text).
  final CurrencyAmounts amounts;

  /// [amounts] in EGP (USD converted with the rate; without a rate only
  /// the EGP part, so a bar never pretends to know a conversion).
  final double spentEgp;

  /// Bar length 0..1 relative to the biggest category.
  final double weight;

  /// Monthly limit in EGP, or null when none is set.
  final double? limit;

  /// spent / limit, or null without a limit.
  double? get ratio => (limit == null || limit! <= 0) ? null : spentEgp / limit!;

  BudgetLevel get level {
    final r = ratio;
    if (r == null || r < 0.8) return BudgetLevel.ok;
    return r < 1 ? BudgetLevel.warn : BudgetLevel.over;
  }

  @override
  List<Object?> get props => [category, amounts, spentEgp, weight, limit];
}

/// What "كم بيكفّي" is measured against.
enum RunwayBase {
  /// The sum of the monthly category limits.
  limits,

  /// This month's income.
  income,
}

/// "How long will this last": at the current daily pace, how many days the
/// rest of the budget (or income) covers, compared with the days left in
/// the month. All amounts in EGP.
class Runway extends Equatable {
  const Runway({
    required this.base,
    required this.budget,
    required this.spent,
    required this.dailyPace,
    required this.daysToMonthEnd,
  });

  final RunwayBase base;
  final double budget;
  final double spent;

  /// Average spend per elapsed day of the month (today included).
  final double dailyPace;

  /// Days after today until the month ends (0 on the last day).
  final int daysToMonthEnd;

  double get remaining => budget - spent;

  bool get exhausted => remaining <= 0;

  /// Whole days the remaining amount lasts at [dailyPace]; null when
  /// nothing was spent yet (an infinite runway is not a useful number).
  int? get daysLeft {
    if (exhausted) return 0;
    if (dailyPace <= 0) return null;
    return (remaining / dailyPace).floor();
  }

  bool get lastsTheMonth {
    if (exhausted) return false;
    final d = daysLeft;
    return d == null || d >= daysToMonthEnd;
  }

  /// What can be spent per remaining day to end the month at zero.
  double get safePerDay {
    if (exhausted) return 0;
    return daysToMonthEnd <= 0 ? remaining : remaining / daysToMonthEnd;
  }

  @override
  List<Object?> get props => [base, budget, spent, dailyPace, daysToMonthEnd];
}

/// The Money screen for one calendar month.
class MonthMoney extends Equatable {
  const MonthMoney({
    required this.month,
    required this.spend,
    required this.income,
    required this.categories,
    required this.rate,
    this.runway,
    this.workSpend = const CurrencyAmounts(),
    this.eatingOutDays = 0,
    this.envelopes = const {},
  });

  /// First day of the month.
  final DateTime month;

  /// Personal spend: work expenses (J6) are left out of it, of the
  /// categories, the limits and the runway.
  final CurrencyAmounts spend;

  /// Work expenses this month, shown as their own line.
  final CurrencyAmounts workSpend;

  /// G4: days this month with a (personal) food expense, i.e. eating out.
  final int eatingOutDays;

  /// J4: this month's confirmed income splits, per envelope.
  final Map<Envelope, CurrencyAmounts> envelopes;

  final CurrencyAmounts income;

  /// Spent categories (biggest first), then limited-but-unspent ones.
  final List<CategoryBudget> categories;
  final double? rate;
  final Runway? runway;

  /// Spend in EGP (null when USD was spent and there is no rate).
  double? get spendEgp => MonthMoneyCalculator.toEgp(spend, rate);
  double? get incomeEgp => MonthMoneyCalculator.toEgp(income, rate);

  /// spend / income, or null when it can't be compared honestly.
  double? get spendOfIncome {
    final s = spendEgp, i = incomeEgp;
    if (s == null || i == null || i <= 0) return null;
    return s / i;
  }

  /// True when amounts in both currencies exist but no rate is set.
  bool get needsRate =>
      rate == null && (spend.usd != 0 || income.usd != 0);

  @override
  List<Object?> get props => [
    month,
    spend,
    income,
    categories,
    rate,
    runway,
    workSpend,
    eatingOutDays,
    envelopes,
  ];
}

/// Pure month math: no Flutter, no IO, no clock.
abstract final class MonthMoneyCalculator {
  static DateTime monthStart(DateTime d) => DateTime(d.year, d.month);

  static DateTime previousMonthStart(DateTime d) => DateTime(d.year, d.month - 1);

  static int daysInMonth(DateTime d) => DateTime(d.year, d.month + 1, 0).day;

  /// Everything in EGP. Without a rate only pure-EGP amounts convert;
  /// anything with USD returns null instead of a wrong number.
  static double? toEgp(CurrencyAmounts a, double? rate) {
    if (rate != null) return a.egp + a.usd * rate;
    return a.usd == 0 ? a.egp : null;
  }

  /// The EGP value used for bars and limits: converted with the rate, or
  /// only the EGP part without one.
  static double _barValue(CurrencyAmounts a, double? rate) =>
      rate == null ? a.egp : a.egp + a.usd * rate;

  static bool _inMonth(DateTime d, DateTime monthStart, DateTime today) =>
      !d.isBefore(monthStart) && !d.isAfter(today);

  static MonthMoney compute({
    required List<Expense> expenses,
    required List<Income> income,
    required DateTime today,
    required double? rate,
    Map<ExpenseCategory, double> limits = const {},
  }) {
    final start = monthStart(today);
    var spend = const CurrencyAmounts();
    var work = const CurrencyAmounts();
    var earned = const CurrencyAmounts();
    final cats = <ExpenseCategory, CurrencyAmounts>{};
    final foodDays = <DateTime>{};
    for (final e in expenses) {
      if (!_inMonth(e.date, start, today)) continue;
      if (e.isWork) {
        work = work.add(e.amount, e.currency);
        continue;
      }
      spend = spend.add(e.amount, e.currency);
      cats[e.category] = (cats[e.category] ?? const CurrencyAmounts()).add(
        e.amount,
        e.currency,
      );
      if (e.category == ExpenseCategory.food) {
        foodDays.add(DateTime(e.date.year, e.date.month, e.date.day));
      }
    }
    final monthIncome = [
      for (final i in income)
        if (_inMonth(i.date, start, today)) i,
    ];
    for (final i in monthIncome) {
      earned = earned.add(i.amount, i.currency);
    }

    final categories = categoryBudgets(cats, limits, rate);
    return MonthMoney(
      month: start,
      spend: spend,
      income: earned,
      categories: categories,
      rate: rate,
      runway: runway(
        spend: spend,
        income: earned,
        limits: limits,
        rate: rate,
        today: today,
      ),
      workSpend: work,
      eatingOutDays: foodDays.length,
      envelopes: AllocationMath.totals(monthIncome),
    );
  }

  static List<CategoryBudget> categoryBudgets(
    Map<ExpenseCategory, CurrencyAmounts> spent,
    Map<ExpenseCategory, double> limits,
    double? rate,
  ) {
    final all = {...spent.keys, ...limits.keys};
    final maxValue = spent.values.fold<double>(0, (m, a) {
      final v = _barValue(a, rate);
      return v > m ? v : m;
    });
    final list = [
      for (final c in all)
        CategoryBudget(
          category: c,
          amounts: spent[c] ?? const CurrencyAmounts(),
          spentEgp: _barValue(spent[c] ?? const CurrencyAmounts(), rate),
          weight: maxValue == 0 ? 0 : _barValue(spent[c] ?? const CurrencyAmounts(), rate) / maxValue,
          limit: limits[c],
        ),
    ];
    // Biggest spend first; equal spend (e.g. two unspent limits) keeps the
    // enum order so the list never jumps around.
    list.sort((a, b) {
      final bySpend = b.spentEgp.compareTo(a.spentEgp);
      return bySpend != 0 ? bySpend : a.category.index.compareTo(b.category.index);
    });
    return list;
  }

  /// "كم بيكفّي". Measured against the limits when any are set (the user's
  /// own plan), otherwise against this month's income. Null when there is
  /// no base, or when amounts can't be converted to one currency.
  static Runway? runway({
    required CurrencyAmounts spend,
    required CurrencyAmounts income,
    required Map<ExpenseCategory, double> limits,
    required double? rate,
    required DateTime today,
  }) {
    final spent = toEgp(spend, rate);
    if (spent == null) return null;
    final RunwayBase base;
    final double budget;
    if (limits.isNotEmpty) {
      base = RunwayBase.limits;
      budget = limits.values.fold<double>(0, (a, b) => a + b);
    } else {
      final earned = toEgp(income, rate);
      if (earned == null || earned <= 0) return null;
      base = RunwayBase.income;
      budget = earned;
    }
    if (budget <= 0) return null;
    return Runway(
      base: base,
      budget: budget,
      spent: spent,
      dailyPace: spent / today.day,
      daysToMonthEnd: daysInMonth(today) - today.day,
    );
  }

  /// "اقترح لي من بياناتي" (UX §4.8.2): last month's spend per category
  /// minus 10%, rounded up to a multiple of 50 EGP. USD spend counts only
  /// with a rate.
  static Map<ExpenseCategory, double> suggestLimits({
    required List<Expense> expenses,
    required DateTime today,
    required double? rate,
  }) {
    final from = previousMonthStart(today);
    final to = monthStart(today).subtract(const Duration(days: 1));
    final totals = <ExpenseCategory, double>{};
    for (final e in expenses) {
      if (e.isWork || e.date.isBefore(from) || e.date.isAfter(to)) continue;
      final egp = switch (e.currency) {
        Currency.egp => e.amount,
        Currency.usd => rate == null ? 0.0 : e.amount * rate,
      };
      totals[e.category] = (totals[e.category] ?? 0) + egp;
    }
    return {
      for (final t in totals.entries)
        if (t.value > 0) t.key: ((t.value * 0.9) / 50).ceil() * 50.0,
    };
  }
}
