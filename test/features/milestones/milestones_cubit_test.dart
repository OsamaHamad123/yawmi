import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/milestones/domain/milestone_detector.dart';
import 'package:yawmi/features/milestones/domain/milestones_repository.dart';
import 'package:yawmi/features/milestones/presentation/milestones_cubit.dart';
import 'package:yawmi/features/milestones/presentation/widgets/milestone_card.dart';

class _FakeRepo implements MilestonesRepository {
  List<DayLog> days = [];
  final seenIds = <MilestoneId>{};
  final _changes = StreamController<void>.broadcast();

  @override
  Stream<void> get changes => _changes.stream;

  @override
  List<DayLog> cachedDays() => days;

  @override
  List<DateTime> cachedExpenseDates() => const [];

  @override
  int get gymTarget => 3;

  @override
  Set<MilestoneId> seen() => {...seenIds};

  @override
  Future<void> markSeen(Iterable<MilestoneId> ids) async => seenIds.addAll(ids);
}

List<DayLog> fajrWeekEndingOn(DateTime end, {bool all = false}) => [
  for (var i = 6; i >= 0; i--)
    DayLog(
      userId: 'u',
      date: DateTime(end.year, end.month, end.day - i),
      fajr: true,
      dhuhr: all,
      asr: all,
      maghrib: all,
      isha: all,
    ),
];

void main() {
  final today = DateTime(2026, 12, 20);
  late _FakeRepo repo;

  MilestonesCubit build() => MilestonesCubit(repo, today: () => today);

  setUp(() => repo = _FakeRepo());

  test('a fresh milestone shows once; dismiss remembers it', () async {
    repo.days = fajrWeekEndingOn(DateTime(2026, 12, 19));
    final c = build();
    await c.load();
    expect(c.state.card?.id, MilestoneId.fajrWeek);
    await c.dismiss();
    expect(c.state.card, isNull);
    expect(c.state.reached, hasLength(1)); // still listed in Stats
    await c.load();
    expect(c.state.card, isNull);
    await c.close();
  });

  test('two at once: only the newest card, dismiss covers both (no parade)', () async {
    repo.days = fajrWeekEndingOn(DateTime(2026, 12, 19), all: true);
    final c = build();
    await c.load();
    expect(c.state.reached, hasLength(2));
    expect(c.state.card, isNotNull);
    await c.dismiss();
    expect(repo.seenIds, {MilestoneId.fajrWeek, MilestoneId.prayersWeek});
    await c.close();
  });

  test('an old milestone is listed but never pops up', () async {
    repo.days = fajrWeekEndingOn(DateTime(2026, 12));
    final c = build();
    await c.load();
    expect(c.state.card, isNull);
    expect(c.state.reached.single.id, MilestoneId.fajrWeek);
    expect(repo.seenIds, {MilestoneId.fajrWeek});
    await c.close();
  });

  testWidgets('the card says one calm line and closes with تمام', (tester) async {
    repo.days = fajrWeekEndingOn(DateTime(2026, 12, 20));
    final c = build();
    await tester.runAsync(c.load);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(body: MilestoneCard(cubit: c)),
        ),
      ),
    );
    expect(find.text('أسبوع كامل الفجر بوقته.'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('milestone-ok')));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pump();
    expect(find.byKey(const ValueKey('milestone-fajrWeek')), findsNothing);
    await tester.runAsync(c.close);
  });
}
