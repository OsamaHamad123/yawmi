import 'dart:math';

import '../../../core/models/money_enums.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/utils/dates.dart';
import '../../habits/data/supabase_custom_habits_repository.dart';
import '../../habits/domain/custom_habit.dart';
import '../../money/data/supabase_money_plan_repository.dart';
import '../../money/domain/receivable.dart';
import '../../money/domain/recurring_expense.dart';
import '../../quran/data/supabase_quran_repository.dart';
import '../../quran/domain/hifz_week.dart';
import '../../quran/domain/quran_progress.dart';
import '../../week/data/supabase_week_focus_repository.dart';
import '../../week/domain/week_focus.dart';
import '../../weekly_log/data/supabase_weekly_log_repository.dart';
import '../../weekly_log/domain/weekly_log_models.dart';
import '../../work_hours/data/local_work_timer_store.dart';
import '../../work_hours/data/supabase_work_hours_repository.dart';
import '../../work_hours/domain/work_client.dart';
import '../../work_hours/domain/work_session.dart';
import 'demo_auth_repository.dart';

/// The newer features' demo data (khatma, hifz, own habits, weekly log,
/// week focus, receivables, subscriptions, client hours), split from [DemoSeeder] to keep
/// both files small. Same rules: fictional, deterministic, written with the
/// real models' `toJson` into the boxes / keys the repositories read.
class DemoFeatureSeeder {
  DemoFeatureSeeder(
    this._store, {
    required this.today,
    required this.weekStart,
    required this.created,
    required this.historyDays,
    int seed = 7,
  }) : _rnd = Random(seed);

  final LocalStore _store;
  final DateTime today;
  final DateTime weekStart;
  final DateTime created;
  final int historyDays;
  final Random _rnd;

  static const _uid = DemoAuthRepository.demoUserId;

  /// Week focus picked "last Friday": offers, sleep, English listening
  /// (ids from [DemoSeeder]'s week items).
  static const focusItemIds = ['demo-item-6', 'demo-item-2', 'demo-item-7'];

  Future<void> seed() async {
    await _seedQuran();
    await _seedHabits();
    await _seedWeeklyLog();
    await _seedWeekFocus();
    await _seedMoneyPlan();
    await _seedWorkHours();
  }

  // ----------------------------------------------------------------- quran

  Future<void> _seedQuran() async {
    // Mid-mushaf, second khatma.
    await _store.put(
      SupabaseQuranRepository.progressTable,
      QuranProgress.cacheKey,
      QuranProgress(
        userId: _uid,
        khatmaStarted: Dates.addDays(today, -60),
        currentPage: 287,
        khatmasDone: 1,
      ).toJson(),
    );
    // Surat al-Mulk over four weeks, one of them a review week.
    const weeks = [(-21, 10, false), (-14, 14, false), (-7, 0, true), (0, 6, false)];
    await _store.putAll(SupabaseQuranRepository.hifzTable, {
      for (final (offset, lines, review) in weeks)
        Dates.key(Dates.addDays(weekStart, offset)): HifzWeek(
          userId: _uid,
          weekStart: Dates.addDays(weekStart, offset),
          surah: 67,
          newLines: lines,
          reviewWeek: review,
        ).toJson(),
    });
  }

  // ---------------------------------------------------------------- habits

  static const _habits = [('أذكار الصباح', .85), ('قراءة ١٠ صفحات', .6)];

  Future<void> _seedHabits() async {
    final habits = <String, Map<String, dynamic>>{};
    final checks = <String, Map<String, dynamic>>{};
    for (final (i, (title, p)) in _habits.indexed) {
      final id = 'demo-habit-$i';
      habits[id] = CustomHabit(
        id: id,
        userId: _uid,
        title: title,
        sort: i,
        createdAt: Dates.addDays(today, -historyDays).toUtc(),
      ).toJson();
      for (var back = historyDays; back >= 0; back--) {
        final date = Dates.addDays(today, -back);
        // Today: only the morning one so far.
        final done = back == 0 ? i == 0 : _rnd.nextDouble() < p;
        if (!done) continue;
        final check = HabitCheck(userId: _uid, habitId: id, date: date);
        checks[check.cacheKey] = check.toJson();
      }
    }
    await _store.putAll(SupabaseCustomHabitsRepository.habitsTable, habits);
    await _store.putAll(SupabaseCustomHabitsRepository.checksTable, checks);
  }

  // ------------------------------------------------------------ weekly log

  static const _wins = [
    ['أول عرض لعميل جديد انبعت', 'ولا فجر فات'],
    ['خلّصت شاشة الإحصائيات', 'ثلاث حصص جيم', 'نمت قبل ١٢ أربع ليالي'],
    ['مكالمة إنجليزي ربع ساعة بلا توقف', 'دفعة من عميل المتجر وصلت'],
  ];

  Future<void> _seedWeeklyLog() async {
    final wins = <String, Map<String, dynamic>>{};
    final counters = <String, Map<String, dynamic>>{};
    for (var w = 0; w < 3; w++) {
      // Three finished weeks, oldest first (program weeks 3..5).
      final week = Dates.addDays(weekStart, -7 * (3 - w));
      for (final (i, text) in _wins[w].indexed) {
        final id = 'demo-win-$w-$i';
        wins[id] = WinEntry(
          id: id,
          userId: _uid,
          weekStart: week,
          text: text,
          sort: i + 1,
          createdAt: Dates.addDays(week, 5).toUtc(),
        ).toJson();
      }
      final byArea = <String, Map<String, num>>{
        'business': {
          'offers': 2 + _rnd.nextInt(3),
          'replies': 1 + _rnd.nextInt(2),
          'calls': _rnd.nextInt(3),
          'deals': w == 2 ? 1 : 0,
          'collected_usd': w == 2 ? 250 : 0,
        },
        'content': {'videos': 1 + _rnd.nextInt(2), 'leads': _rnd.nextInt(3)},
        // Phase 2 areas start in week 5, the last of the three.
        if (w == 2) ...{
          'english': {'routine_days': 5, 'conversations': 2, 'confidence': 6},
          'discipline': {'phone_hours': 3.5, 'outcomes_hit': 2},
        },
      };
      for (final MapEntry(key: area, value: counts) in byArea.entries) {
        final entry = AreaCounterEntry(
          userId: _uid,
          weekStart: week,
          areaId: area,
          counts: counts,
          note: area == 'business' && w == 2 ? 'المتابعة بعد يومين جابت رد' : null,
        );
        counters[entry.cacheKey] = entry.toJson();
      }
    }
    await _store.putAll(SupabaseWeeklyLogRepository.winsTable, wins);
    await _store.putAll(SupabaseWeeklyLogRepository.countersTable, counters);

    // One body check-in per month, the last three months.
    const body = [(84.6, 92.0, 6), (83.9, 91.0, 7), (83.1, 90.0, 7)];
    await _store.putAll(SupabaseWeeklyLogRepository.bodyTable, {
      for (final (i, (kg, waist, energy)) in body.indexed)
        if (DateTime(today.year, today.month - (2 - i)) case final month)
          Dates.key(month): BodyCheckin(
            userId: _uid,
            month: month,
            weightKg: kg,
            waistCm: waist,
            energy: energy,
          ).toJson(),
    });
  }

  // ------------------------------------------------------------ week focus

  Future<void> _seedWeekFocus() => _store.put(
    SupabaseWeekFocusRepository.box,
    Dates.key(weekStart),
    WeekFocus(userId: _uid, weekStart: weekStart, focusItemIds: focusItemIds).toJson(),
  );

  // ------------------------------------------------------------ money plan

  /// Matches DemoSeeder's monthly USD subscription expense (today − 12).
  static const subscriptionDaysAgo = 12;

  Future<void> _seedMoneyPlan() async {
    await _store.putAll(SupabaseMoneyPlanRepository.receivablesTable, {
      'demo-receivable-0': Receivable(
        id: 'demo-receivable-0',
        userId: _uid,
        amount: 400,
        fromWhom: 'عميل المتجر',
        expectedOn: Dates.addDays(today, 6),
        note: 'الدفعة التانية',
        createdAt: created,
      ).toJson(),
      'demo-receivable-1': Receivable(
        id: 'demo-receivable-1',
        userId: _uid,
        amount: 1500,
        currency: Currency.egp,
        fromWhom: 'صديق (تصميم لوجو)',
        expectedOn: Dates.addDays(today, -2),
        lastFollowUpOn: Dates.addDays(today, -5),
        createdAt: created,
      ).toJson(),
    });

    final subDate = Dates.addDays(today, -subscriptionDaysAgo);
    await _store.putAll(SupabaseMoneyPlanRepository.recurringTable, {
      'demo-recurring-0': RecurringExpense(
        id: 'demo-recurring-0',
        userId: _uid,
        name: 'اشتراك أدوات',
        amount: 20,
        currency: Currency.usd,
        dayOfMonth: subDate.day,
        isWork: true,
        lastLoggedMonth: DateTime(subDate.year, subDate.month),
        createdAt: created,
      ).toJson(),
      'demo-recurring-1': RecurringExpense(
        id: 'demo-recurring-1',
        userId: _uid,
        name: 'نت البيت',
        amount: 450,
        dayOfMonth: 1,
        category: ExpenseCategory.other,
        lastLoggedMonth: DateTime(today.year, today.month),
        createdAt: created,
      ).toJson(),
    });
  }

  // ------------------------------------------------------------ work hours

  /// Two hourly clients, three weeks of Sunday..Thursday sessions (the
  /// oldest week already invoiced) and a timer that has been running for
  /// 1h35m, so the Today card shows it live.
  Future<void> _seedWorkHours() async {
    const clients = [
      ('demo-client-0', 'متجر إلكتروني', 15.0),
      ('demo-client-1', 'تطبيق حجوزات', 20.0),
    ];
    await _store.putAll(SupabaseWorkHoursRepository.clientsTable, {
      for (final (id, name, rate) in clients)
        id: WorkClient(
          id: id,
          userId: _uid,
          name: name,
          hourlyRate: rate,
          createdAt: created,
        ).toJson(),
    });

    final sessions = <String, Map<String, dynamic>>{};
    for (var d = 21; d >= 1; d--) {
      final date = Dates.addDays(today, -d);
      if (date.weekday == DateTime.friday || date.weekday == DateTime.saturday) continue;
      for (var c = 0; c < clients.length; c++) {
        if (_rnd.nextInt(3) == 0) continue;
        final id = 'demo-session-$d-$c';
        sessions[id] = WorkSession(
          id: id,
          userId: _uid,
          clientId: clients[c].$1,
          date: date,
          minutes: 60 + 15 * _rnd.nextInt(13),
          billedAt: d > 14 ? Dates.addDays(today, -14) : null,
          createdAt: date,
        ).toJson();
      }
    }
    await _store.putAll(SupabaseWorkHoursRepository.sessionsTable, sessions);

    await LocalWorkTimerStore(_store)
        .start(clients.first.$1, DateTime.now().subtract(const Duration(hours: 1, minutes: 35)));
  }
}
