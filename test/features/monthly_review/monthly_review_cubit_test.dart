import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/program/area.dart';
import 'package:yawmi/core/program/areas_repository.dart';
import 'package:yawmi/features/monthly_review/domain/monthly_review.dart';
import 'package:yawmi/features/monthly_review/presentation/monthly_review_cubit.dart';
import 'package:yawmi/features/monthly_review/presentation/monthly_review_state.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/stats/domain/stats_repository.dart';
import 'package:yawmi/features/weekly_log/domain/weekly_log_models.dart';

import '../weekly_log/fake_weekly_log_repository.dart';
import 'fake_monthly_review_repository.dart';

class _Areas extends Mock implements AreasRepository {}

class _Profile extends Mock implements ProfileRepository {}

class _Days extends Mock implements StatsRepository {}

final start = DateTime(2026, 12, 6);

const areas = [
  Area(id: 'religion', nameAr: 'الدين', sort: 1, phaseStart: 1),
  Area(id: 'health', nameAr: 'الصحة', sort: 2, phaseStart: 1),
  Area(id: 'english', nameAr: 'الإنجليزي', sort: 6, phaseStart: 2),
  Area(id: 'network', nameAr: 'العلاقات', sort: 9, phaseStart: 3),
];

void main() {
  late FakeMonthlyReviewRepository repo;
  late FakeWeeklyLogRepository log;
  late _Areas areasRepo;
  late _Profile profile;
  late _Days days;

  setUpAll(() => registerFallbackValue(DateTime(2026)));

  setUp(() {
    repo = FakeMonthlyReviewRepository();
    log = FakeWeeklyLogRepository();
    areasRepo = _Areas();
    profile = _Profile();
    days = _Days();
    when(areasRepo.cached).thenReturn(areas);
    when(profile.current).thenReturn(Profile(userId: 'u', programStart: start));
    when(() => days.changes).thenAnswer((_) => const Stream.empty());
    final logs = [
      DayLog(userId: 'u', date: DateTime(2026, 12, 6), fajr: true, quranPages: 3),
      DayLog(userId: 'u', date: DateTime(2026, 12, 20), fajr: true, gym: true),
      DayLog(userId: 'u', date: DateTime(2027, 1, 4), fajr: true),
    ];
    List<DayLog> range(DateTime a, DateTime b) =>
        logs.where((d) => !d.date.isBefore(a) && !d.date.isAfter(b)).toList();
    when(() => days.cachedDays(any(), any())).thenAnswer(
      (i) => range(i.positionalArguments[0] as DateTime, i.positionalArguments[1] as DateTime),
    );
    when(() => days.refreshDays(any(), any())).thenAnswer(
      (i) async =>
          range(i.positionalArguments[0] as DateTime, i.positionalArguments[1] as DateTime),
    );
    log.wins.add(
      WinEntry(id: 'w', userId: 'u', weekStart: start, text: 'x', createdAt: DateTime.utc(2026)),
    );
  });

  MonthlyReviewCubit build(DateTime today) =>
      MonthlyReviewCubit(repo, areasRepo, profile, days, log: log, today: () => today);

  test('last Friday of December: opens December with its numbers and active areas', () async {
    final c = build(DateTime(2026, 12, 25));
    await c.load();
    final s = c.state;
    expect(s.status, MonthlyReviewStatus.editing);
    expect(s.month, DateTime(2026, 12));
    expect(s.choices, [DateTime(2026, 12)]); // November is before the program
    expect(s.numbers!.daysCounted, 20); // Dec 6..25
    expect(s.numbers!.fajrDays, 2);
    expect(s.numbers!.quranPages, 3);
    expect(s.numbers!.gymDays, 1);
    expect(s.numbers!.wins, 1);
    // Week 3 = phase 1: only phase-1 areas are rated.
    expect(s.areas.map((a) => a.id), ['religion', 'health']);
    expect(repo.refreshes, 1);
    expect(log.refreshes, 1);
    await c.close();
  });

  test('early January opens December (it just ended); phase from its last day', () async {
    final c = build(DateTime(2027, 1, 10));
    await c.load();
    expect(c.state.month, DateTime(2026, 12));
    expect(c.state.choices, [DateTime(2026, 12), DateTime(2027)]);
    expect(c.state.numbers!.daysCounted, 26); // Dec 6..31
    await c.selectMonth(DateTime(2027));
    expect(c.state.month, DateTime(2027));
    expect(c.state.numbers!.daysCounted, 10);
    expect(c.state.numbers!.fajrDays, 1);
    // Jan 10 = week 6 = phase 2: English joins.
    expect(c.state.areas.map((a) => a.id), ['religion', 'health', 'english']);
    await c.close();
  });

  blocTest<MonthlyReviewCubit, MonthlyReviewState>(
    'rate (tap again clears), write, save: cached and in the archive',
    build: () => build(DateTime(2026, 12, 25)),
    act: (c) async {
      await c.load();
      c
        ..setRating('health', 6)
        ..setRating('religion', 8)
        ..setRating('religion', 8)
        ..setBest('الفجر')
        ..setOneChange('نوم أبكر');
      await c.save();
    },
    verify: (c) {
      final saved = repo.reviews['2026-12-01']!;
      expect(saved.ratings, {'health': 6});
      expect(saved.best, 'الفجر');
      expect(saved.oneChange, 'نوم أبكر');
      expect(c.state.status, MonthlyReviewStatus.saved);
      expect(c.state.wasSaved, isTrue);
      expect(c.state.archive.single.month, DateTime(2026, 12));
    },
  );

  test('an empty draft cannot be saved; a saved review prefills the form', () async {
    repo.reviews['2026-12-01'] = MonthlyReview(
      userId: 'u',
      month: DateTime(2026, 12),
      ratings: const {'health': 4},
    );
    final c = build(DateTime(2026, 12, 25));
    await c.load();
    expect(c.state.wasSaved, isTrue);
    expect(c.state.draft!.ratings, {'health': 4});
    c.setRating('health', 4); // cleared: nothing left
    expect(c.state.canSave, isFalse);
    await c.save();
    expect(repo.reviews['2026-12-01']!.ratings, {'health': 4}); // untouched
    await c.close();
  });
}
