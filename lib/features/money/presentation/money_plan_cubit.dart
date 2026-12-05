import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../core/models/expense.dart';
import '../../../core/models/money_enums.dart';
import '../../../core/utils/dates.dart';
import '../domain/due_subscriptions.dart';
import '../domain/money_plan_repository.dart';
import '../domain/money_repository.dart';
import '../domain/receivable.dart';
import '../domain/receivable_reminders.dart';
import '../domain/recurring_expense.dart';
import 'money_plan_state.dart';

/// Receivables (J5) and fixed monthly expenses (J7).
///
/// Kept out of [MoneyCubit] on purpose: that one is the month's numbers,
/// this one is two small lists with their own writes. Confirming a due
/// subscription writes an expense through [MoneyRepository]; MoneyCubit
/// picks it up from the cache-changes stream like any other expense.
///
/// Receivable reminders are re-armed after every load and every change
/// (the notification scheduler's daily rebuild clears them; see
/// LocalReceivableReminders).
class MoneyPlanCubit extends Cubit<MoneyPlanState> {
  MoneyPlanCubit(
    this._repo,
    this._money, {
    this._reminders,
    DateTime Function()? today,
    Duration refreshDebounce = const Duration(milliseconds: 200),
  }) : _today = today ?? Dates.today,
       super(const MoneyPlanState()) {
    _changes = _repo.changes.listen((_) {
      _debounce?.cancel();
      _debounce = Timer(refreshDebounce, _reloadCache);
    });
  }

  final MoneyPlanRepository _repo;
  final MoneyRepository _money;
  final ReceivableReminders? _reminders;
  final DateTime Function() _today;
  late final StreamSubscription<void> _changes;
  Timer? _debounce;
  static const _uuid = Uuid();

  List<Receivable> _receivables = const [];
  List<RecurringExpense> _recurring = const [];

  Future<void> load() async {
    _reloadCache();
    await _repo.refresh();
    _reloadCache();
  }

  void _reloadCache() {
    if (isClosed) return;
    _receivables = _repo.cachedReceivables();
    _recurring = _repo.cachedRecurring();
    _emit();
    unawaited(_rearm());
  }

  /// Arms the reminders for the current list.
  Future<void> rearmReminders() => _rearm();

  Future<void> _rearm() async => _reminders?.sync(_receivables);

  // ------------------------------------------------------------ receivables

  static Receivable newReceivable({
    required String userId,
    required double amount,
    required Currency currency,
    required String fromWhom,
    DateTime? expectedOn,
    String? note,
  }) => Receivable(
    id: _uuid.v4(),
    userId: userId,
    amount: amount,
    currency: currency,
    fromWhom: fromWhom.trim(),
    expectedOn: expectedOn == null ? null : Dates.dateOnly(expectedOn),
    note: (note == null || note.trim().isEmpty) ? null : note.trim(),
    createdAt: DateTime.now().toUtc(),
  );

  String get userId => _repo.userId;

  /// Add or edit (also the undo of [markPaid] / [deleteReceivable]).
  Future<void> saveReceivable(Receivable r) async {
    _receivables = [..._receivables.where((x) => x.id != r.id), r];
    _emit();
    await _repo.saveReceivable(r);
    await _rearm();
  }

  /// Returns the previous version, for undo.
  Future<Receivable> markPaid(Receivable r) async {
    await saveReceivable(
      r.copyWith(
        status: ReceivableStatus.paid,
        paidOn: Dates.dateOnly(_today()),
      ),
    );
    return r;
  }

  Future<void> followedUpToday(Receivable r) =>
      saveReceivable(r.copyWith(lastFollowUpOn: Dates.dateOnly(_today())));

  Future<void> deleteReceivable(Receivable r) async {
    _receivables = _receivables.where((x) => x.id != r.id).toList();
    _emit();
    await _repo.deleteReceivable(r.id);
    await _rearm();
  }

  // ---------------------------------------------------------- subscriptions

  static RecurringExpense newRecurring({
    required String userId,
    required String name,
    required double amount,
    required Currency currency,
    required ExpenseCategory category,
    required int dayOfMonth,
    bool isWork = false,
  }) => RecurringExpense(
    id: _uuid.v4(),
    userId: userId,
    name: name.trim(),
    amount: amount,
    currency: currency,
    category: category,
    dayOfMonth: dayOfMonth.clamp(1, 31),
    isWork: isWork,
    createdAt: DateTime.now().toUtc(),
  );

  Future<void> saveRecurring(RecurringExpense r) async {
    _recurring = [..._recurring.where((x) => x.id != r.id), r];
    _emit();
    await _repo.saveRecurring(r);
  }

  Future<void> deleteRecurring(RecurringExpense r) async {
    _recurring = _recurring.where((x) => x.id != r.id).toList();
    _emit();
    await _repo.deleteRecurring(r.id);
  }

  /// "سجّله": logs this month's expense (dated on its due day) and marks
  /// the month done. Returns what [undoConfirm] needs.
  Future<({Expense expense, RecurringExpense previous})> confirmDue(
    RecurringExpense r,
  ) async {
    final today = _today();
    final expense = Expense(
      id: _uuid.v4(),
      userId: _money.userId,
      date: DueSubscriptions.dueDate(r, today),
      createdAt: DateTime.now().toUtc(),
      amount: r.amount,
      currency: r.currency,
      category: r.category,
      note: r.name,
      isWork: r.isWork,
    );
    await saveRecurring(
      r.copyWith(lastLoggedMonth: DueSubscriptions.monthStart(today)),
    );
    await _money.saveExpense(expense);
    return (expense: expense, previous: r);
  }

  Future<void> undoConfirm(Expense expense, RecurringExpense previous) async {
    await saveRecurring(previous);
    await _money.deleteExpense(expense.id);
  }

  /// "مش هالشهر": no expense, just stop asking this month. Returns the
  /// previous version for undo ([saveRecurring]).
  Future<RecurringExpense> skipDue(RecurringExpense r) async {
    await saveRecurring(
      r.copyWith(lastLoggedMonth: DueSubscriptions.monthStart(_today())),
    );
    return r;
  }

  // ------------------------------------------------------------------ state

  void _emit() {
    if (isClosed) return;
    final today = _today();
    final open = _receivables.where((r) => r.isOpen).toList()
      ..sort((a, b) {
        final ae = a.expectedOn, be = b.expectedOn;
        if (ae == null && be == null) return a.createdAt.compareTo(b.createdAt);
        if (ae == null) return 1;
        if (be == null) return -1;
        return ae.compareTo(be);
      });
    final recurring = [..._recurring]
      ..sort((a, b) {
        final byDay = a.dayOfMonth.compareTo(b.dayOfMonth);
        return byDay != 0 ? byDay : a.name.compareTo(b.name);
      });
    emit(
      MoneyPlanState(
        loaded: true,
        receivables: open,
        recurring: recurring,
        due: DueSubscriptions.due(recurring, today),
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
