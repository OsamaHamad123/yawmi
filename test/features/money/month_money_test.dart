import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/features/money/domain/money_calculator.dart';
import 'package:yawmi/features/money/domain/month_money.dart';

void main() {
  final today = DateTime(2026, 12, 10);

  Runway? runway({
    double spentEgp = 0,
    double spentUsd = 0,
    double incomeEgp = 0,
    Map<ExpenseCategory, double> limits = const {},
    double? rate,
  }) => MonthMoneyCalculator.runway(
    spend: CurrencyAmounts(egp: spentEgp, usd: spentUsd),
    income: CurrencyAmounts(egp: incomeEgp),
    limits: limits,
    rate: rate,
    today: today,
  );

  group('كم بيكفّي (runway)', () {
    test('no limits and no income → nothing to measure', () {
      expect(runway(spentEgp: 100), isNull);
    });

    test('USD spent without a rate → no made-up conversion', () {
      expect(runway(spentUsd: 5, incomeEgp: 1000), isNull);
      expect(runway(spentUsd: 5, incomeEgp: 1000, rate: 50)!.spent, 250);
    });

    test('runs out before the month ends', () {
      // 1000 in 10 days = 100/day; 1500 left → 15 days < 21 left.
      final r = runway(spentEgp: 1000, incomeEgp: 2500)!;
      expect(r.daysLeft, 15);
      expect(r.lastsTheMonth, isFalse);
      expect(r.safePerDay, closeTo(1500 / 21, 1e-9));
    });

    test('nothing spent yet → lasts, no day count', () {
      final r = runway(incomeEgp: 1000)!;
      expect(r.daysLeft, isNull);
      expect(r.lastsTheMonth, isTrue);
    });

    test('limits win over income as the base', () {
      final r = runway(
        spentEgp: 300,
        incomeEgp: 9999,
        limits: {ExpenseCategory.food: 200, ExpenseCategory.coffee: 100},
      )!;
      expect(r.base, RunwayBase.limits);
      expect(r.budget, 300);
      expect(r.exhausted, isTrue);
      expect(r.daysLeft, 0);
    });

    test('on the last day of the month only the remainder matters', () {
      final r = MonthMoneyCalculator.runway(
        spend: const CurrencyAmounts(egp: 3100),
        income: const CurrencyAmounts(egp: 4000),
        limits: const {},
        rate: null,
        today: DateTime(2026, 12, 31),
      )!;
      expect(r.daysToMonthEnd, 0);
      expect(r.lastsTheMonth, isTrue);
    });
  });

  group('category limits', () {
    test('levels at 80% and 100%', () {
      CategoryBudget b(double spent) => CategoryBudget(
        category: ExpenseCategory.food,
        amounts: CurrencyAmounts(egp: spent),
        spentEgp: spent,
        weight: 1,
        limit: 1000,
      );
      expect(b(790).level, BudgetLevel.ok);
      expect(b(800).level, BudgetLevel.warn);
      expect(b(1000).level, BudgetLevel.over);
    });

    test('a limited but unspent category is still listed, after spent ones', () {
      final list = MonthMoneyCalculator.categoryBudgets(
        {ExpenseCategory.coffee: const CurrencyAmounts(egp: 50)},
        {ExpenseCategory.food: 2000},
        null,
      );
      expect(list.map((e) => e.category), [ExpenseCategory.coffee, ExpenseCategory.food]);
      expect(list.last.ratio, 0);
    });
  });

  group('Arabic plurals', () {
    test('يوم / يومين / أيام / يوم', () {
      expect(MoneyStrings.dayCount(1), '١ يوم');
      expect(MoneyStrings.dayCount(2), 'يومين');
      expect(MoneyStrings.dayCount(3), '٣ أيام');
      expect(MoneyStrings.dayCount(10), '١٠ أيام');
      expect(MoneyStrings.dayCount(11), '١١ يوم');
      expect(MoneyStrings.dayCount(103), '١٠٣ أيام');
      expect(StatsStrings.times(2), 'مرتين');
      expect(StatsStrings.pages(5), '٥ صفحات');
      expect(SettingsStrings.writes(12), '١٢ تسجيل');
    });
  });
}
