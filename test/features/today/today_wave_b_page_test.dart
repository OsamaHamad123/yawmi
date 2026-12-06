import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/di/injection.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/models/day_mode.dart';
import 'package:yawmi/core/models/expense.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/features/comeback/domain/comeback.dart';
import 'package:yawmi/features/comeback/presentation/comeback_cubit.dart';
import 'package:yawmi/features/milestones/domain/milestone_detector.dart';
import 'package:yawmi/features/milestones/presentation/milestones_cubit.dart';
import 'package:yawmi/features/notifications/domain/anti_nag.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/notifications/presentation/anti_nag_cubit.dart';
import 'package:yawmi/features/ramadan/domain/ramadan_prefs.dart';
import 'package:yawmi/features/today/domain/today_tile_prefs.dart';
import 'package:yawmi/features/today/presentation/settings/today_tiles_settings_cubit.dart';
import 'package:yawmi/features/today/presentation/settings/today_tiles_settings_section.dart';
import 'package:yawmi/features/today/presentation/today_cubit.dart';
import 'package:yawmi/features/today/presentation/today_page.dart';
import 'package:yawmi/features/today/presentation/widgets/today_message_slot.dart';

import 'domain/fixed_times.dart';
import 'today_test_harness.dart';

class _MockComeback extends MockCubit<ComebackState> implements ComebackCubit {}

class _MockMilestones extends MockCubit<MilestonesState> implements MilestonesCubit {}

class _MockNag extends MockCubit<AntiNagState> implements AntiNagCubit {}

class _MockTilesSettings extends MockCubit<TodayTilePrefs> implements TodayTilesSettingsCubit {}

void main() {
  late TodayFixture f;
  final dec10 = DateTime(2026, 12, 10);
  const phone = Size(360, 740);

  setUpAll(() {
    TodayFixture.registerFallbacks();
    registerFallbackValue(TodayTileKind.quran);
    registerFallbackValue(TileVisibility.auto);
  });

  TodayCubit cubitFor(TodayFixture f, {RamadanPrefs? ramadan}) => TodayCubit(
    days: f.days,
    expenses: f.expenses,
    profile: f.profile,
    areas: f.areas,
    prayers: FixedPrayerTimes(),
    notifications: NoopNotificationScheduler(),
    clock: () => f.now,
    ramadanPrefs: ramadan == null ? null : () => ramadan,
  );

  setUp(() {
    f = TodayFixture()
      ..put(DayLog.empty('u', DateTime(2026, 12, 9)).copyWith(quranPages: 4))
      ..put(DayLog.empty('u', DateTime(2026, 12, 8)).copyWith(quranPages: 4))
      ..expenseList.add(
        Expense(
          id: 'e1',
          userId: 'u',
          date: dec10,
          createdAt: DateTime(2026, 12, 10, 9),
          amount: 75,
          category: ExpenseCategory.coffee,
        ),
      );
  });

  tearDown(() async {
    await sl.reset();
    await f.cubit.close();
  });

  Future<void> pumpToday(WidgetTester tester, TodayCubit cubit) async {
    sl.registerSingleton<TodayCubit>(cubit);
    setPhone(tester, phone);
    await tester.pumpWidget(todayApp(const TodayPage()));
    await tester.pump();
  }

  testWidgets('Quran tap adds the usual 4 pages; "+١ بس" keeps just one', (tester) async {
    await pumpToday(tester, f.cubit);
    await tester.tap(find.byKey(const ValueKey('tile-quran')));
    await tester.pumpAndSettle();
    expect(f.cubit.state.day.quranPages, 4);
    expect(find.text(TodayStrings.quranAdded(4, 4)), findsOneWidget);
    await tester.tap(find.text(TodayStrings.quranJustOne));
    await tester.pumpAndSettle();
    expect(f.cubit.state.day.quranPages, 1);
  });

  testWidgets('day mode: the top-bar button opens the sheet; sick shows its line', (tester) async {
    await pumpToday(tester, f.cubit);
    expect(find.byKey(const ValueKey('day-mode-hint')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('day-mode-chip')));
    await tester.pumpAndSettle();
    expect(find.text(TodayStrings.dayModeTitle), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('day-mode-sick')));
    await tester.pumpAndSettle();
    expect(f.cubit.state.dayMode, DayMode.sick);
    expect(f.days.cachedDay(dec10).dayMode, 'sick');
    expect(find.byKey(const ValueKey('day-mode-hint')), findsOneWidget);
    expect(find.textContaining(TodayStrings.dayModeSickHint), findsOneWidget);
    // Halved Quran target on the tile.
    expect(find.text(TodayStrings.pagesOfTarget(3)), findsOneWidget);
  });

  testWidgets('expenses: one line with the total, the list folds out', (tester) async {
    await pumpToday(tester, f.cubit);
    expect(find.text('٧٥ ج.م'), findsOneWidget);
    expect(find.byKey(const ValueKey('expense-row-e1')), findsNothing);
    await tester.ensureVisible(find.byKey(const ValueKey('expense-expand')));
    await tester.tap(find.byKey(const ValueKey('expense-expand')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('expense-row-e1')), findsOneWidget);
  });

  testWidgets('live day: no main task / reflection cards; gym value in title style', (
    tester,
  ) async {
    await pumpToday(tester, f.cubit);
    expect(find.byKey(const ValueKey('main-task-toggle')), findsNothing);
    expect(find.text(TodayStrings.gymToday), findsOneWidget);
  });

  testWidgets('Ramadan: a tarawih tile, no Ramadan card', (tester) async {
    final c = cubitFor(f, ramadan: const RamadanPrefs(mode: RamadanMode.on));
    await pumpToday(tester, c);
    expect(find.byKey(const ValueKey('ramadan-card')), findsNothing);
    expect(find.byKey(const ValueKey('tile-tarawih')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tile-tarawih')));
    await tester.pump();
    expect(c.state.day.tarawih, isTrue);
    await c.close();
  });

  group('TodayMessageSlot', () {
    late _MockComeback comeback;
    late _MockMilestones milestones;
    late _MockNag nag;

    setUp(() {
      comeback = _MockComeback();
      milestones = _MockMilestones();
      nag = _MockNag();
      when(() => milestones.load()).thenAnswer((_) async {});
      when(() => milestones.state)
          .thenReturn(MilestonesState(card: ReachedMilestone(MilestoneId.values.first, dec10)));
      when(() => nag.state).thenReturn(const AntiNagState(kind: NagKind.evening, days: 5));
    });

    final milestoneKey = ValueKey('milestone-${MilestoneId.values.first.name}');

    Widget slot() => todayApp(
      Scaffold(
        body: TodayMessageSlot(
          date: dec10,
          onMoveNag: () {},
          nag: nag,
          comeback: comeback,
          milestones: milestones,
        ),
      ),
    );

    testWidgets('only a milestone: it shows', (tester) async {
      when(() => comeback.state).thenReturn(const ComebackState());
      when(() => nag.state).thenReturn(const AntiNagState());
      await tester.pumpWidget(slot());
      expect(find.byKey(milestoneKey), findsOneWidget);
    });

    testWidgets('comeback wins over anti-nag and milestone', (tester) async {
      when(() => comeback.state).thenReturn(
        ComebackState(offer: ComebackOffer(lastLoggedOn: DateTime(2026, 12, 5), quietDays: 4)),
      );
      await tester.pumpWidget(slot());
      expect(find.byKey(const ValueKey('comeback-welcome')), findsOneWidget);
      expect(find.byKey(const ValueKey('anti-nag')), findsNothing);
      expect(find.byKey(milestoneKey), findsNothing);
    });

    testWidgets('no comeback: anti-nag only; then nothing else that day', (tester) async {
      when(() => comeback.state).thenReturn(const ComebackState());
      whenListen(
        nag,
        Stream.fromIterable([const AntiNagState()]),
        initialState: const AntiNagState(kind: NagKind.evening, days: 5),
      );
      await tester.pumpWidget(slot());
      expect(find.byKey(const ValueKey('anti-nag')), findsOneWidget);
      // The nag goes away (answered): the milestone does not take its place.
      await tester.pump();
      expect(find.byKey(const ValueKey('anti-nag')), findsNothing);
      expect(find.byKey(milestoneKey), findsNothing);
    });
  });

  testWidgets('settings: tiles section lists the five tiles and picks a value', (tester) async {
    final cubit = _MockTilesSettings();
    when(() => cubit.state)
        .thenReturn(const TodayTilePrefs({TodayTileKind.english: TileVisibility.hidden}));
    when(() => cubit.set(any(), any())).thenAnswer((_) async {});
    setPhone(tester, const Size(360, 900));
    await tester.pumpWidget(
      todayApp(
        Scaffold(
          body: BlocProvider<TodayTilesSettingsCubit>.value(
            value: cubit,
            child: const SingleChildScrollView(child: TodayTilesRows()),
          ),
        ),
      ),
    );
    expect(find.text(TodayStrings.tilesSection), findsOneWidget);
    for (final k in TodayTileKind.values) {
      expect(find.byKey(ValueKey('row-tile-${k.name}')), findsOneWidget);
    }
    expect(find.text(TodayStrings.tileHidden), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('row-tile-focus')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('tile-vis-focus-always')));
    verify(() => cubit.set(TodayTileKind.focus, TileVisibility.always)).called(1);
  });

  testWidgets('settings section hides itself without DI', (tester) async {
    await tester.pumpWidget(todayApp(const Scaffold(body: TodayTilesSettingsSection())));
    expect(find.text(TodayStrings.tilesSection), findsNothing);
  });
}
