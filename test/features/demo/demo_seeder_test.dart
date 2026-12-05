import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:yawmi/core/di/injection.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/models/expense.dart';
import 'package:yawmi/core/models/income.dart';
import 'package:yawmi/core/program/area.dart';
import 'package:yawmi/core/program/program_calendar.dart';
import 'package:yawmi/core/storage/local_store.dart';
import 'package:yawmi/core/sync/sync_queue.dart';
import 'package:yawmi/core/utils/dates.dart';
import 'package:yawmi/features/auth/domain/auth_repository.dart';
import 'package:yawmi/features/comeback/data/local_comeback_repository.dart';
import 'package:yawmi/features/comeback/domain/comeback.dart';
import 'package:yawmi/features/demo/data/demo_auth_repository.dart';
import 'package:yawmi/features/demo/data/demo_feature_seeder.dart';
import 'package:yawmi/features/demo/data/demo_seeder.dart';
import 'package:yawmi/features/demo/data/demo_sync_remote.dart';
import 'package:yawmi/features/demo/demo_injection.dart';
import 'package:yawmi/features/habits/domain/custom_habit.dart';
import 'package:yawmi/features/milestones/data/local_milestones_repository.dart';
import 'package:yawmi/features/milestones/domain/milestone_detector.dart';
import 'package:yawmi/features/milestones/presentation/milestones_cubit.dart';
import 'package:yawmi/features/money/domain/receivable.dart';
import 'package:yawmi/features/money/domain/recurring_expense.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/quran/domain/hifz_week.dart';
import 'package:yawmi/features/quran/domain/quran_progress.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_item.dart';
import 'package:yawmi/features/week/domain/task.dart';
import 'package:yawmi/features/week/domain/week_focus.dart';
import 'package:yawmi/features/weekly_log/domain/weekly_log_models.dart';

void main() {
  late Directory dir;
  late LocalStore store;
  final now = DateTime(2027, 1, 20, 14);

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('yawmi_demo');
    store = LocalStore();
    await store.initForTest(dir.path);
    await DemoSeeder(store, now: () => now).seed();
  });

  tearDown(() async {
    await Hive.deleteFromDisk();
    await Hive.close();
    if (dir.existsSync()) dir.deleteSync(recursive: true);
  });

  test('seeds a parseable month for the fake user, in demo week 6', () {
    final profile = Profile.fromJson(store.get('profile', 'me')!);
    final today = Dates.logicalDate(now);
    final calendar = ProgramCalendar(profile.programStart);
    expect(calendar.week(today), DemoSeeder.demoWeek);
    expect(store.get('meta', 'onboarding_done'), {'v': true});

    expect(store.values('areas').map(Area.fromJson), hasLength(10));
    final items = store.values('roadmap').map(RoadmapItem.fromJson).toList();
    expect(items.every((i) => i.period == DemoSeeder.demoWeek), isTrue);

    final days = store.values('days').map(DayLog.fromJson).toList();
    expect(days, hasLength(DemoSeeder.historyDays + 1));
    expect(days.every((d) => d.userId == DemoAuthRepository.demoUserId), isTrue);
    expect(days.any((d) => d.gym), isTrue);
    expect(days.any((d) => d.latePrayers.isNotEmpty), isTrue);

    expect(store.values('expenses').map(Expense.fromJson), isNotEmpty);
    expect(store.values('income').map(Income.fromJson), hasLength(2));
    final tasks = store.values('tasks').map(Task.fromJson).toList();
    expect(tasks.every((t) => t.weekStart == calendar.weekStart(today)), isTrue);
  });

  test("seeds the newer features into the repositories' boxes", () {
    final today = Dates.logicalDate(now);
    final profile = Profile.fromJson(store.get('profile', 'me')!);
    final weekStart = ProgramCalendar(profile.programStart).weekStart(today);
    final days = store.values('days').map(DayLog.fromJson).toList();
    expect(days.any((d) => d.englishChecks.isNotEmpty), isTrue);
    expect(days.any((d) => d.mainTask != null && d.mainTaskDone), isTrue);
    expect(days.any((d) => d.energy != null), isTrue);
    expect(days.every((d) => !d.tarawih), isTrue);
    expect(days.every((d) => d.mainTask != null || !d.mainTaskDone), isTrue);

    final khatma = QuranProgress.fromJson(store.get('quran_progress', QuranProgress.cacheKey)!);
    expect(khatma.currentPage, inInclusiveRange(200, 400));
    expect(store.values('hifz_weeks').map(HifzWeek.fromJson), hasLength(4));

    expect(store.values('habits').map(CustomHabit.fromJson), hasLength(2));
    expect(store.values('habit_checks').map(HabitCheck.fromJson).length, greaterThan(30));

    final wins = store.values('wins').map(WinEntry.fromJson).toList();
    expect(wins.map((w) => w.weekStart).toSet(), hasLength(3));
    expect(store.values('area_counters').map(AreaCounterEntry.fromJson), isNotEmpty);
    expect(store.values('body_checkins').map(BodyCheckin.fromJson), hasLength(3));

    final focus = WeekFocus.fromJson(store.get('week_plans', Dates.key(weekStart))!);
    expect(focus.focusItemIds, DemoFeatureSeeder.focusItemIds);
    final itemIds = store.keys('roadmap').toSet();
    expect(focus.focusItemIds.every(itemIds.contains), isTrue);

    expect(store.values('receivables').map(Receivable.fromJson), hasLength(2));
    expect(store.values('recurring_expenses').map(RecurringExpense.fromJson), hasLength(2));
  });

  test('a fresh milestone shows on Today and no comeback offer does', () {
    final today = Dates.logicalDate(now);
    final milestones = LocalMilestonesRepository(store);
    final reached = MilestoneDetector.detect(
      days: milestones.cachedDays(),
      expenseDates: milestones.cachedExpenseDates(),
      today: today,
    );
    expect(
      reached.any((m) => Dates.daysBetween(m.reachedOn, today) < MilestonesCubit.freshFor),
      isTrue,
    );

    final comeback = LocalComebackRepository(store);
    final last = ComebackDetector.lastLoggedBefore(
      days: comeback.cachedDays(),
      expenseDates: comeback.cachedExpenseDates(),
      today: today,
    );
    expect(ComebackDetector.offer(lastLoggedOn: last, today: today), isNull);
  });

  test('deterministic: same seed, same data', () async {
    const boxes = ['expenses', 'days', 'habit_checks', 'area_counters'];
    final first = {for (final b in boxes) b: store.entries(b)};
    await store.clearAll();
    await DemoSeeder(store, now: () => now).seed();
    for (final b in boxes) {
      expect(store.entries(b), first[b], reason: b);
    }
  });

  test('demo sync drains the queue without a network', () async {
    final queue = SyncQueue.withRemote(store, DemoSyncRemote());
    await queue.upsert('days', {'date': '2027-01-20'});
    await queue.flush(force: true);
    expect(queue.pendingCount, 0);
    expect(queue.deadLetterCount, 0);
    queue.dispose();
  });

  test('DI overrides: fake auth, offline sync, no notifications', () async {
    configureDependencies(store: store, client: SupabaseClient('http://127.0.0.1:9', 'demo'));
    registerDemoOverrides(sl);
    addTearDown(sl.reset);
    expect(sl<AuthRepository>(), isA<DemoAuthRepository>());
    expect(sl<AuthRepository>().isSignedIn, isTrue);
    expect(sl<NotificationScheduler>(), isA<NoopNotificationScheduler>());
    await sl<SyncQueue>().upsert('days', {'date': '2027-01-20'});
    await sl<SyncQueue>().flush(force: true);
    expect(sl<SyncQueue>().pendingCount, 0);
    sl<SyncQueue>().dispose();
  });
}
