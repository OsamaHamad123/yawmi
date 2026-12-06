import '../../../core/models/money_enums.dart';
import '../../../core/storage/local_store.dart';
import '../domain/expense_habits.dart';
import '../domain/expense_quick_picks.dart';

/// [ExpenseSheetPrefs] in the LocalStore `settings` box: device-only, like
/// the budget limits (labels are a personal view, the enum ids in
/// `expenses.category` stay the same, so no migration is needed).
class LocalExpenseSheetPrefs implements ExpenseSheetPrefs {
  LocalExpenseSheetPrefs(this._store);

  final LocalStore _store;

  static const currencyKey = 'money.last_currency';
  static const categoriesKey = 'money.categories';

  @override
  Currency? lastCurrency() => Currency.values.asNameMap()[_store.getString(currencyKey)];

  @override
  Future<void> setLastCurrency(Currency currency) => _store.setString(currencyKey, currency.name);

  @override
  CategoryPrefs categories() => CategoryPrefs.fromJson(_store.get('settings', categoriesKey));

  @override
  Future<void> setCategories(CategoryPrefs prefs) =>
      _store.put('settings', categoriesKey, prefs.toJson());
}
