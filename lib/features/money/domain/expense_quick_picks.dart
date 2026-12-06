import '../../../core/models/money_enums.dart';
import '../../../core/utils/dates.dart';
import 'expense_habits.dart';
import 'money_repository.dart';

/// Device-only settings of the expense sheet.
abstract interface class ExpenseSheetPrefs {
  /// The currency of the last saved expense (null = never saved one).
  Currency? lastCurrency();
  Future<void> setLastCurrency(Currency currency);

  CategoryPrefs categories();
  Future<void> setCategories(CategoryPrefs prefs);
}

/// What the expense sheet opens with.
typedef ExpenseSheetSetup = ({
  List<ExpenseUsual> usuals,
  List<ExpenseCategory> categories,
  Currency currency,
  CategoryPrefs labels,
});

/// Reads the last [ExpenseHabits.lookbackDays] of cached expenses and the
/// device prefs into an [ExpenseSheetSetup]. Synchronous (cache only), so
/// the sheet paints its first frame complete.
class ExpenseQuickPicks {
  ExpenseQuickPicks(this._money, this._prefs, {DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final MoneyRepository _money;
  final ExpenseSheetPrefs _prefs;
  final DateTime Function() _clock;

  ExpenseSheetSetup setup() {
    final now = _clock();
    final today = Dates.dateOnly(now);
    final recent = _money.cachedExpenses(
      Dates.addDays(today, 1 - ExpenseHabits.lookbackDays),
      today,
    );
    final labels = _prefs.categories();
    return (
      usuals: ExpenseHabits.usuals(recent, now, prefs: labels),
      categories: ExpenseHabits.byUse(recent, prefs: labels),
      currency: _prefs.lastCurrency() ?? Currency.egp,
      labels: labels,
    );
  }

  /// Called on every save: the next sheet opens in this currency.
  Future<void> rememberCurrency(Currency currency) => _prefs.setLastCurrency(currency);
}
