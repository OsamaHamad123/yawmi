import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/program/area.dart';
import 'package:yawmi/core/program/areas_repository.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/weekly_log/domain/weekly_log_models.dart';
import 'package:yawmi/features/weekly_log/presentation/body_trend_card.dart';
import 'package:yawmi/features/weekly_log/presentation/weekly_log_cubit.dart';
import 'package:yawmi/features/weekly_log/presentation/weekly_log_pages.dart';

import 'fake_weekly_log_repository.dart';

class _Areas extends Mock implements AreasRepository {}

class _Profile extends Mock implements ProfileRepository {}

final start = DateTime(2026, 12, 6);

WinEntry win(String id, DateTime week, String text, int sort) => WinEntry(
  id: id,
  userId: 'u',
  weekStart: week,
  text: text,
  sort: sort,
  createdAt: DateTime.utc(2026),
);

void main() {
  late FakeWeeklyLogRepository repo;
  late _Areas areas;
  late _Profile profile;

  setUp(() {
    repo = FakeWeeklyLogRepository();
    areas = _Areas();
    profile = _Profile();
    when(areas.cached).thenReturn(const [
      Area(id: 'business', nameAr: 'البزنس', sort: 5, phaseStart: 1),
      Area(id: 'content', nameAr: 'المحتوى', sort: 10, phaseStart: 1),
    ]);
    when(profile.current).thenReturn(Profile(userId: 'u', programStart: start));
    repo
      ..wins.addAll([
        win('a', start, 'أول أسبوع', 1),
        win('c', DateTime(2026, 12, 13), 'تاني', 2),
        win('b', DateTime(2026, 12, 13), 'أول', 1),
      ])
      ..counters['2026-12-06|business'] = AreaCounterEntry(
        userId: 'u',
        weekStart: start,
        areaId: 'business',
        counts: const {'offers': 2, 'replies': 1},
        note: 'سؤال بالأول',
      )
      ..counters['2026-12-13|business'] = AreaCounterEntry(
        userId: 'u',
        weekStart: DateTime(2026, 12, 13),
        areaId: 'business',
        counts: const {'offers': 5},
      )
      ..body['2027-01-01'] = BodyCheckin(userId: 'u', month: DateTime(2027), weightKg: 82);
  });

  tearDown(() => repo.dispose());

  blocTest<WeeklyLogCubit, WeeklyLogState>(
    'groups wins by week and counters by area, newest first',
    build: () => WeeklyLogCubit(repo, areas, profile),
    act: (c) => c.load(),
    verify: (c) {
      final s = c.state;
      expect(s.loading, isFalse);
      expect(s.wins.map((w) => w.week), [2, 1]);
      expect(s.wins.first.wins.map((w) => w.text), ['أول', 'تاني']);
      expect(s.winCount, 3);
      expect(s.counters.single.area.id, 'business');
      expect(s.counters.single.entries.map((e) => e.counts['offers']), [5, 2]);
      expect(s.body.weight!.latest, 82);
      expect(repo.refreshes, 1);
    },
  );

  test('countersLine follows the config order and quotes the note', () {
    expect(
      countersLine(repo.counters['2026-12-06|business']!),
      'عروض اتبعتت ٢ · ردود ١\n«سؤال بالأول»',
    );
  });

  Widget app(Widget child) => MaterialApp(
    theme: AppTheme.light(),
    builder: (context, c) => Directionality(textDirection: TextDirection.rtl, child: c!),
    home: Scaffold(body: child),
  );

  testWidgets('wins archive lists every week', (tester) async {
    final cubit = WeeklyLogCubit(repo, areas, profile);
    await tester.pumpWidget(app(WinsArchivePage(cubit: cubit)));
    await tester.pump();
    expect(find.text('أول أسبوع'), findsOneWidget);
    expect(find.text(WeeklyLogStrings.winsCount(3)), findsOneWidget);
    expect(find.textContaining(WeeklyLogStrings.weekN(2)), findsOneWidget);
    await tester.runAsync(cubit.close);
  });

  testWidgets('counters history shows each week of an area', (tester) async {
    final cubit = WeeklyLogCubit(repo, areas, profile);
    await tester.pumpWidget(app(CountersHistoryPage(cubit: cubit)));
    await tester.pump();
    expect(find.text('البزنس'), findsOneWidget);
    expect(find.text('عروض اتبعتت ٥'), findsOneWidget);
    await tester.runAsync(cubit.close);
  });

  testWidgets('body card: hidden without data, shows the latest + change', (tester) async {
    final empty = FakeWeeklyLogRepository();
    addTearDown(empty.dispose);
    final none = WeeklyLogCubit(empty, areas, profile);
    await tester.pumpWidget(app(BodyTrendCard(cubit: none)));
    await tester.pump();
    expect(find.text(WeeklyLogStrings.bodyCardTitle), findsNothing);
    await tester.runAsync(none.close);

    repo.body['2027-02-01'] = BodyCheckin(userId: 'u', month: DateTime(2027, 2), weightKg: 81.2);
    final cubit = WeeklyLogCubit(repo, areas, profile);
    await tester.pumpWidget(app(BodyTrendCard(key: UniqueKey(), cubit: cubit)));
    await tester.pump();
    expect(find.text(WeeklyLogStrings.bodyCardTitle), findsOneWidget);
    expect(find.text(WeeklyLogStrings.kg(81.2)), findsOneWidget);
    expect(find.text(WeeklyLogStrings.down('٠٫٨')), findsOneWidget);
    await tester.runAsync(cubit.close);
  });
}
