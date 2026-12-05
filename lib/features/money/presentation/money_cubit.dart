import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../core/models/expense.dart';
import '../../../core/models/income.dart';
import '../../../core/models/money_enums.dart';
import '../../../core/utils/dates.dart';
import '../../profile/domain/profile_repository.dart';
import '../data/allocation_settings_store.dart';
import '../data/budget_limits_store.dart';
import '../domain/allocation.dart';
import '../domain/money_repository.dart';
import '../domain/month_money.dart';
import 'money_state.dart';

class MoneyCubit extends Cubit<MoneyState> {
  /// [today] is injectable so tests don't depend on the real clock.
  ///
  ///
  /// The Money tab stays alive in the shell's IndexedStack, so it listens to
  /// [MoneyRepository.changes]: an expense logged on Today or from the (+)
  /// sheet, a pull done by another screen or the sign-out wipe shows up here
  /// without a manual refresh. Bursts are debounced by [refreshDebounce],
  /// then the cache is re-read silently (no loading state; equal states are
  /// skipped by the Cubit).
  MoneyCubit(
    this._repo, {
    // Private named parameter: callers still write `profiles:`.
    this._profiles,
    BudgetLimitsStore? limits,
    AllocationSettingsStore? allocation,
    DateTime Function()? today,
    Duration refreshDebounce = const Duration(milliseconds: 200),
  }) : _limitsStore = limits,
       _allocationStore = allocation,
       _today = today ?? Dates.today,
       super(const MoneyState()) {
    _changes = _repo.changes.listen((_) {
      _debounce?.cancel();
      _debounce = Timer(refreshDebounce, _reloadCache);
    });
  }

  final MoneyRepository _repo;
  final ProfileRepository? _profiles;
  final BudgetLimitsStore? _limitsStore;
  final AllocationSettingsStore? _allocationStore;
  final DateTime Function() _today;
  late final StreamSubscription<void> _changes;
  Timer? _debounce;
  static const _uuid = Uuid();

  List<Expense> _expenses = const [];
  List<Income> _income = const [];

  /// Last month is loaded too: it feeds the "اقترح لي" limits.
  DateTime get _from => MonthMoneyCalculator.previousMonthStart(_today());

  Future<void> load() async {
    final today = _today();
    // 1) Cache first: synchronous, so the first frame already has numbers.
    _reloadCache();
    // 2) Then the network; on failure the repo just returns the cache.
    final results = await Future.wait<Object>([
      _repo.refreshExpenses(_from, today),
      _repo.refreshIncome(_from, today),
    ]);
    if (isClosed) return;
    _expenses = results[0] as List<Expense>;
    _income = results[1] as List<Income>;
    _emit();
  }

  void _reloadCache() {
    if (isClosed) return;
    final today = _today();
    _expenses = _repo.cachedExpenses(_from, today);
    _income = _repo.cachedIncome(_from, today);
    _emit();
  }

  /// A new income row (also used by the (+) quick-log handler).
  static Income buildIncome({
    required String userId,
    required double amount,
    required Currency currency,
    required IncomeSource source,
    required DateTime date,
    String? note,
  }) => Income(
    id: _uuid.v4(),
    userId: userId,
    date: Dates.dateOnly(date),
    createdAt: DateTime.now().toUtc(), // timestamptz: an instant, not wall time
    amount: amount,
    currency: currency,
    source: source,
    note: (note == null || note.trim().isEmpty) ? null : note.trim(),
  );

  Future<Income> addIncome({
    required double amount,
    required Currency currency,
    required IncomeSource source,
    required DateTime date,
    String? note,
  }) async {
    final income = buildIncome(
      userId: _repo.userId,
      amount: amount,
      currency: currency,
      source: source,
      date: date,
      note: note,
    );
    await restoreIncome(income);
    return income;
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

  Future<void> deleteExpense(Expense expense) async {
    _expenses = _expenses.where((e) => e.id != expense.id).toList();
    _emit();
    await _repo.deleteExpense(expense.id);
  }

  Future<void> restoreExpense(Expense expense) async {
    _expenses = [..._expenses.where((e) => e.id != expense.id), expense];
    _emit();
    await _repo.restoreExpense(expense);
  }

  /// J6: flags an expense as work (left out of personal totals) or back.
  Future<void> setWork(Expense expense, {required bool isWork}) async {
    if (expense.isWork == isWork) return;
    final next = expense.copyWith(isWork: isWork);
    _expenses = [for (final e in _expenses) e.id == next.id ? next : e];
    _emit();
    await _repo.saveExpense(next, wasWork: expense.isWork);
  }

  /// J4: records how [income] was split ([parts] null = clear). Returns
  /// the updated income.
  Future<Income> setAllocation(
    Income income,
    Map<Envelope, double>? parts,
  ) async {
    final json = parts == null || parts.isEmpty
        ? null
        : AllocationMath.toJson(parts);
    final current = _income.firstWhere(
      (i) => i.id == income.id,
      orElse: () => income,
    );
    final next = current.copyWith(allocation: json);
    _income = [..._income.where((i) => i.id != next.id), next];
    _emit();
    await _repo.setAllocation(current, json);
    return next;
  }

  /// The split percentages (device setting).
  AllocationSettings get allocationSettings =>
      _allocation ??= _allocationStore?.read() ?? AllocationSettings.defaults;
  AllocationSettings? _allocation;

  Future<void> setAllocationSettings(AllocationSettings settings) async {
    if (!settings.isValid) return;
    _allocation = settings;
    await _allocationStore?.write(settings);
    _emit();
  }

  /// Replaces the monthly limits (zero = no limit for that category).
  Future<void> setLimits(Map<ExpenseCategory, double> limits) async {
    final clean = {
      for (final e in limits.entries)
        if (e.value > 0) e.key: e.value,
    };
    await _limitsStore?.write(clean);
    _emit(limits: clean);
  }

  /// The inline "حطّه هلأ" when there is no exchange rate.
  Future<void> setRate(double rate) async {
    final profiles = _profiles;
    if (profiles == null || rate <= 0) return;
    await profiles.update(profiles.current().copyWith(usdEgpRate: rate));
    _emit();
  }

  Map<ExpenseCategory, double>? _limits;

  void _emit({Map<ExpenseCategory, double>? limits}) {
    if (isClosed) return;
    if (limits != null) _limits = limits;
    final currentLimits = _limits ??= _limitsStore?.read() ?? const {};
    final today = _today();
    final monthStart = MonthMoneyCalculator.monthStart(today);
    bool inMonth(DateTime d) => !d.isBefore(monthStart) && !d.isAfter(today);
    int newestFirst(DateTime ad, DateTime ac, DateTime bd, DateTime bc) {
      final byDate = bd.compareTo(ad);
      return byDate != 0 ? byDate : bc.compareTo(ac);
    }

    final rate = _repo.usdEgpRate;
    emit(
      MoneyState(
        status: MoneyStatus.ready,
        month: MonthMoneyCalculator.compute(
          expenses: _expenses,
          income: _income,
          today: today,
          rate: rate,
          limits: currentLimits,
        ),
        expenses: _expenses.where((e) => inMonth(e.date)).toList()
          ..sort((a, b) => newestFirst(a.date, a.createdAt, b.date, b.createdAt)),
        income: _income.where((i) => inMonth(i.date)).toList()
          ..sort((a, b) => newestFirst(a.date, a.createdAt, b.date, b.createdAt)),
        limits: currentLimits,
        allocation: allocationSettings,
        suggestedLimits: MonthMoneyCalculator.suggestLimits(
          expenses: _expenses,
          today: today,
          rate: rate,
        ),
      ),
    );
  }

  @override
  Future<void> close() async {
    _debounce?.cancel();
    await _changes.cancel();
    return super.close();
  }
}
