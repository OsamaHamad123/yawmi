import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../core/models/expense.dart';
import '../../../core/models/income.dart';
import '../../../core/models/money_enums.dart';
import '../../../core/utils/dates.dart';
import '../domain/money_calculator.dart';
import '../domain/money_repository.dart';
import 'money_state.dart';

class MoneyCubit extends Cubit<MoneyState> {
  /// [today] is injectable so tests don't depend on the real clock.
  MoneyCubit(this._repo, {DateTime Function()? today})
      : _today = today ?? Dates.today,
        super(const MoneyState());

  final MoneyRepository _repo;
  final DateTime Function() _today;
  static const _uuid = Uuid();

  List<Expense> _expenses = const [];
  List<Income> _income = const [];

  Future<void> load() async {
    final today = _today();
    final from = MoneyCalculator.rangeStart(today);

    // 1) Cache first: synchronous, so the first frame already has numbers.
    _expenses = _repo.cachedExpenses(from, today);
    _income = _repo.cachedIncome(from, today);
    _emit();

    // 2) Then the network; on failure the repo just returns the cache.
    final results = await Future.wait<Object>([
      _repo.refreshExpenses(from, today),
      _repo.refreshIncome(from, today),
    ]);
    if (isClosed) return;
    _expenses = results[0] as List<Expense>;
    _income = results[1] as List<Income>;
    _emit();
  }

  Future<void> addIncome({
    required double amount,
    required Currency currency,
    required IncomeSource source,
    required DateTime date,
    String? note,
  }) {
    final income = Income(
      id: _uuid.v4(),
      userId: _repo.userId,
      date: Dates.dateOnly(date),
      createdAt: DateTime.now().toUtc(), // timestamptz: send an instant, not local wall time
      amount: amount,
      currency: currency,
      source: source,
      note: (note == null || note.trim().isEmpty) ? null : note.trim(),
    );
    return restoreIncome(income);
  }

  /// Adds an existing income back (used by add and by "undo" after delete).
  Future<void> restoreIncome(Income income) async {
    // Optimistic: the UI updates before the cache/network writes finish.
    _income = [..._income.where((i) => i.id != income.id), income];
    _emit();
    await _repo.addIncome(income);
  }

  Future<void> deleteIncome(Income income) async {
    _income = _income.where((i) => i.id != income.id).toList();
    _emit();
    await _repo.deleteIncome(income.id);
  }

  void _emit() {
    if (isClosed) return;
    final today = _today();
    final from = MoneyCalculator.rangeStart(today);
    final visibleIncome = _income
        .where((i) => !i.date.isBefore(from) && !i.date.isAfter(today))
        .toList()
      ..sort((a, b) {
        final byDate = b.date.compareTo(a.date);
        return byDate != 0 ? byDate : b.createdAt.compareTo(a.createdAt);
      });
    emit(MoneyState(
      status: MoneyStatus.ready,
      income: visibleIncome,
      overview: MoneyCalculator.overview(
        expenses: _expenses,
        income: _income,
        today: today,
        rate: _repo.usdEgpRate,
      ),
    ));
  }
}
