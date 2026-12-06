import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/models/money_enums.dart';
import '../domain/expense_habits.dart';
import '../domain/expense_quick_picks.dart';
import 'widgets/money_format.dart';

/// Settings → "أنواع المصاريف": rename or hide expense categories on this
/// device. Optimistic: emit, save, and refresh [MoneyFormat.labels] so the
/// Money screens show the new names at once.
class ExpenseCategoriesCubit extends Cubit<CategoryPrefs> {
  ExpenseCategoriesCubit(this._prefs) : super(_prefs.categories());

  final ExpenseSheetPrefs _prefs;

  Future<void> rename(ExpenseCategory c, String label) => _save(state.rename(c, label));

  Future<void> setVisible(ExpenseCategory c, {required bool visible}) =>
      _save(state.setHidden(c, hide: !visible));

  Future<void> _save(CategoryPrefs next) async {
    if (next == state) return;
    emit(next);
    MoneyFormat.labels = next;
    await _prefs.setCategories(next);
  }
}
