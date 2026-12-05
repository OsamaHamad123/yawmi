import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../core/models/day_log.dart';
import '../../../core/models/expense.dart';
import '../../../core/models/money_enums.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/program/area.dart';
import '../../../core/program/areas_repository.dart';
import '../../../core/program/program_calendar.dart';
import '../../../core/time/day_clock.dart';
import '../../../core/utils/dates.dart';
import '../../notifications/domain/notification_scheduler.dart';
import '../../profile/domain/profile_repository.dart';
import '../domain/day_repository.dart';
import '../domain/expense_repository.dart';
import 'today_state.dart';

/// Drives the Today screen: one day's log + its expenses.
///
/// Every action is optimistic: emit the new state first, then persist
/// (cache + sync queue). The UI never waits for the network.
class TodayCubit extends Cubit<TodayState> {
  // Private named params (Dart 3.10+): callers still write `days:` etc.
  TodayCubit({
    required this._days,
    required this._expenses,
    required this._profile,
    required this._areas,
    required this._prayers,
    required this._notifications,
    DateTime Function()? clock,
    DayClock? dayClock,
  }) :
        // Injectable "now" so tests can be 02:00 or 23:00 on demand.
        _clock = clock ?? DateTime.now,
        super(TodayState.initial(Dates.dateOnly((clock ?? DateTime.now)()))) {
    // Day rollover while open / on resume (see _rollOver).
    _daySub = dayClock?.changes.listen((_) => _rollOver());
  }

  StreamSubscription<DayInfo>? _daySub;

  /// The logical date at the last check; Today follows the day only if the
  /// user was looking at it (not at an older date they navigated to).
  DateTime? _lastLogical;

  final DayRepository _days;
  final ExpenseRepository _expenses;
  final ProfileRepository _profile;
  final AreasRepository _areas;
  final PrayerTimesService _prayers;
  final NotificationScheduler _notifications;
  final DateTime Function() _clock;
  static const _uuid = Uuid();

  /// Before the areas cache is filled, assume both start in phase 2
  /// (matches the seeded plan) rather than showing them too early.
  static const _fallbackPhaseStart = 2;
  static const englishStep = 5;

  DateTime get _today => Dates.dateOnly(_clock());

  /// Synchronous first paint from cache, then a network refresh.
  Future<void> load() {
    _lastLogical = Dates.logicalDate(_clock());
    _emitFromCache(_today);
    return refresh();
  }

  /// Day rollover (app left open, or resumed the next morning).
  ///
  /// The screen moves to the new day at the 05:00 logical boundary, not at
  /// midnight: at 00:30 you are still logging last night's Isha. A cold start
  /// still opens on the calendar date (so Fajr before 05:00 lands on the
  /// right day), and `today` (how far forward you can navigate) follows the
  /// calendar. Only moves if the user was on the current day.
  /// Returns true if it emitted.
  bool _rollOver() {
    final last = _lastLogical;
    if (isClosed || !state.loaded || last == null) return false;
    final now = _clock();
    final logical = Dates.logicalDate(now);
    if (logical == last && Dates.key(state.today) == Dates.key(_today)) return false;
    _lastLogical = logical;
    final shown = state.date;
    if (!shown.isBefore(last) && shown.isBefore(logical)) {
      _emitFromCache(logical);
      unawaited(refresh());
    } else {
      _emitFromCache(shown, day: state.day, expenses: state.expenses);
    }
    return true;
  }

  @override
  Future<void> close() async {
    await _daySub?.cancel();
    return super.close();
  }

  /// Pulls the selected date from Supabase. Network errors keep the cache.
  Future<void> refresh() async {
    final date = state.date;
    emit(state.copyWith(refreshing: true));
    try {
      final results = await Future.wait<Object>([
        _days.fetchDay(date),
        _expenses.fetchForDate(date),
      ]);
      // The user may have switched day while we were waiting.
      if (isClosed || Dates.key(state.date) != Dates.key(date)) return;
      // Profile/areas were likely refreshed by app warm-up meanwhile:
      // re-read them so week/phase/steppers are up to date.
      _emitFromCache(date, day: results[0] as DayLog, expenses: results[1] as List<Expense>);
    } catch (_) {
      // Keep showing the cache.
    } finally {
      if (!isClosed && state.refreshing) emit(state.copyWith(refreshing: false));
    }
  }

  void _emitFromCache(DateTime date, {DayLog? day, List<Expense>? expenses}) {
    final profile = _profile.current();
    final calendar = ProgramCalendar(profile.programStart);
    final phase = calendar.phase(date);
    final areas = _areas.cached();
    final times = _prayers.forDate(date, city: PrayerCities.byId(profile.city));
    final today = _today;
    emit(
      state.copyWith(
        loaded: true,
        date: date,
        today: today,
        day: day ?? _days.cachedDay(date),
        expenses: expenses ?? _expenses.cachedForDate(date),
        prayerTimes: times,
        nextPrayer: () => _nextPrayer(date, times),
        programStarted: calendar.hasStarted(date),
        week: calendar.week(date),
        phase: phase,
        showFocus: _isActive(areas, 'discipline', phase),
        showEnglish: _isActive(areas, 'english', phase),
      ),
    );
  }

  bool _isActive(List<Area> areas, String id, int phase) {
    final start = areas
        .where((a) => a.id == id)
        .map((a) => a.phaseStart)
        .firstOrNull;
    return ProgramCalendar.isAreaActive(
      phase: phase,
      areaPhaseStart: start ?? _fallbackPhaseStart,
    );
  }

  Prayer? _nextPrayer(DateTime date, DayPrayerTimes times) {
    if (Dates.key(date) != Dates.key(_today)) return null;
    return times.nextAfter(_clock());
  }

  /// Called every minute by the page so the next-prayer highlight moves
  /// and "today" rolls over at midnight.
  void tick() {
    if (!state.loaded || state.prayerTimes == null) return;
    if (_rollOver()) return;
    emit(
      state.copyWith(
        today: _today,
        nextPrayer: () => _nextPrayer(state.date, state.prayerTimes!),
      ),
    );
  }

  /// Moves by [delta] days; never into the future.
  Future<void> changeDate(int delta) async {
    final d = state.date;
    // DateTime(y, m, d + n) instead of add(Duration): safe across DST.
    final target = DateTime(d.year, d.month, d.day + delta);
    if (target.isAfter(_today)) return;
    _emitFromCache(target);
    await refresh();
  }

  // ---------------------------------------------------------------- day log

  Future<void> _update(DayLog Function(DayLog d) change) async {
    final next = change(state.day);
    emit(state.copyWith(day: next));
    await _days.saveDay(next);
    unawaited(_notifications.onDayLogged(next.date));
  }

  Future<void> togglePrayer(Prayer p) => _update(
        (d) => switch (p) {
          Prayer.fajr => d.copyWith(fajr: !d.fajr),
          Prayer.dhuhr => d.copyWith(dhuhr: !d.dhuhr),
          Prayer.asr => d.copyWith(asr: !d.asr),
          Prayer.maghrib => d.copyWith(maghrib: !d.maghrib),
          Prayer.isha => d.copyWith(isha: !d.isha),
        },
      );

  Future<void> incrementQuran() => _update((d) => d.copyWith(quranPages: d.quranPages + 1));

  Future<void> decrementQuran() async {
    if (state.day.quranPages <= 0) return;
    await _update((d) => d.copyWith(quranPages: d.quranPages - 1));
  }

  Future<void> toggleGym() => _update((d) => d.copyWith(gym: !d.gym));

  Future<void> incrementFocus() =>
      _update((d) => d.copyWith(focusSessions: d.focusSessions + 1));

  Future<void> decrementFocus() async {
    if (state.day.focusSessions <= 0) return;
    await _update((d) => d.copyWith(focusSessions: d.focusSessions - 1));
  }

  Future<void> incrementEnglish() =>
      _update((d) => d.copyWith(englishMinutes: d.englishMinutes + englishStep));

  Future<void> decrementEnglish() async {
    if (state.day.englishMinutes <= 0) return;
    await _update(
      (d) => d.copyWith(
        englishMinutes: (d.englishMinutes - englishStep).clamp(0, 1 << 30),
      ),
    );
  }

  /// Time pickers edit the date currently on screen.
  Future<void> setSleepAt(int hour, int minute) =>
      _update((d) => d.copyWith(sleepAt: _time(hour, minute)));

  Future<void> setWakeAt(int hour, int minute) =>
      _update((d) => d.copyWith(wakeAt: _time(hour, minute)));

  /// "رايح أنام": before 05:00 it belongs to last night (CLAUDE.md →
  /// logical day), regardless of which date is on screen.
  /// Returns the date it was written on so the UI can say so.
  Future<DateTime> sleepNow() async {
    final now = _clock();
    final target = Dates.logicalDate(now);
    await _writeOn(target, (d) => d.copyWith(sleepAt: Dates.timeKey(now)));
    return target;
  }

  /// "صحيت هلأ": waking always starts the calendar day. (Using the logical
  /// date here would put a 04:00 wake-up for Fajr on yesterday.)
  Future<DateTime> wakeNow() async {
    final now = _clock();
    final target = Dates.dateOnly(now);
    await _writeOn(target, (d) => d.copyWith(wakeAt: Dates.timeKey(now)));
    return target;
  }

  Future<void> _writeOn(DateTime target, DayLog Function(DayLog d) change) async {
    if (Dates.key(target) == Dates.key(state.date)) return _update(change);
    // Another date than the one on screen: edit its cached copy directly.
    final next = change(_days.cachedDay(target));
    await _days.saveDay(next);
    unawaited(_notifications.onDayLogged(target));
  }

  String _time(int hour, int minute) => Dates.timeKey(DateTime(2000, 1, 1, hour, minute));

  // ---------------------------------------------------------------- expenses

  /// Saves an expense on the date on screen. Returns false for a bad amount.
  Future<bool> addExpense({
    required double amount,
    required Currency currency,
    required ExpenseCategory category,
    String? note,
  }) async {
    if (amount.isNaN || amount <= 0) return false;
    final trimmed = note?.trim();
    final expense = Expense(
      id: _uuid.v4(),
      userId: state.day.userId,
      date: state.date,
      createdAt: _clock().toUtc(), // timestamptz: send an instant, not local wall time
      amount: amount,
      currency: currency,
      category: category,
      note: (trimmed == null || trimmed.isEmpty) ? null : trimmed,
    );
    emit(state.copyWith(expenses: [expense, ...state.expenses]));
    await _expenses.add(expense);
    return true;
  }

  /// Removes it optimistically; returns the row so the UI can offer undo.
  Future<Expense?> deleteExpense(String id) async {
    final removed = state.expenses.where((e) => e.id == id).firstOrNull;
    if (removed == null) return null;
    emit(state.copyWith(expenses: state.expenses.where((e) => e.id != id).toList()));
    await _expenses.delete(id);
    return removed;
  }

  /// Undo of [deleteExpense]: same id, so the server ends up unchanged.
  Future<void> restoreExpense(Expense expense) async {
    if (Dates.key(expense.date) == Dates.key(state.date) &&
        !state.expenses.any((e) => e.id == expense.id)) {
      final list = [...state.expenses, expense]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      emit(state.copyWith(expenses: list));
    }
    await _expenses.restore(expense);
  }
}
