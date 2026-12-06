import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/di/injection.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/models/expense.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/features/today/presentation/today_cubit.dart';
import 'package:yawmi/features/today/presentation/today_page.dart';

import 'today_test_harness.dart';

void main() {
  late TodayFixture f;
  final dec10 = DateTime(2026, 12, 10);

  setUpAll(TodayFixture.registerFallbacks);

  setUp(() {
    f = TodayFixture()
      ..put(DayLog.empty('u', dec10).copyWith(fajr: true, quranPages: 2, wakeAt: '06:40:00'))
      ..expenseList.add(
        Expense(
          id: 'e1',
          userId: 'u',
          date: dec10,
          createdAt: DateTime(2026, 12, 10, 9),
          amount: 75,
          category: ExpenseCategory.coffee,
          note: 'مع صاحبي',
        ),
      );
    sl.registerSingleton<TodayCubit>(f.cubit);
  });

  tearDown(() async {
    await sl.reset();
    await f.cubit.close();
  });

  /// A 6" phone: 360×740 dp of content between status bar and bottom nav.
  const phone = Size(360, 740);

  testWidgets('RTL, and every daily action is above the fold on a 6" phone', (tester) async {
    setPhone(tester, phone);
    await tester.pumpWidget(todayApp(const TodayPage()));
    await tester.pump();

    expect(Directionality.of(tester.element(find.byType(ListView))), TextDirection.rtl);

    // 14:00 with Dhuhr unlogged: the NowCard offers exactly that.
    final cta = find.text(TodayStrings.nowPrayerCta(TodayStrings.dhuhr));
    final mustBeVisible = <Finder>[
      cta,
      for (final p in [
        TodayStrings.fajr,
        TodayStrings.dhuhr,
        TodayStrings.asr,
        TodayStrings.maghrib,
        TodayStrings.isha,
      ])
        find.text(p),
      find.byKey(const ValueKey('tile-quran')),
      find.byKey(const ValueKey('tile-gym')),
      find.byKey(const ValueKey('tile-wake')),
      find.byKey(const ValueKey('expense-summary')),
    ];
    for (final finder in mustBeVisible) {
      expect(finder, findsOneWidget);
      expect(
        tester.getRect(finder).bottom,
        lessThanOrEqualTo(phone.height),
        reason: '$finder is below the fold',
      );
    }
    // Fajr (start) is on the right in RTL.
    expect(
      tester.getCenter(find.text(TodayStrings.fajr)).dx,
      greaterThan(tester.getCenter(find.text(TodayStrings.isha)).dx),
    );
    // Only one of sleep/wake at 14:00; focus/English inactive in phase 1.
    expect(find.byKey(const ValueKey('tile-sleep')), findsNothing);
    expect(find.byKey(const ValueKey('tile-focus')), findsNothing);
    expect(find.text('٧٥ ج.م'), findsWidgets);
  });

  testWidgets('no overflow on a small phone at 130% text', (tester) async {
    setPhone(tester, const Size(320, 640));
    await tester.pumpWidget(todayApp(const TodayPage(), textScale: 1.3));
    await tester.pump();
    expect(tester.takeException(), isNull);
    await tester.drag(find.byType(ListView), const Offset(0, -1500));
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.text(TodayStrings.expensesToday), findsOneWidget);
  });

  testWidgets('no overflow at 200% text either', (tester) async {
    setPhone(tester, const Size(360, 740));
    await tester.pumpWidget(todayApp(const TodayPage(), textScale: 2));
    await tester.pump();
    expect(tester.takeException(), isNull);
  });

  testWidgets('TalkBack: pills, tiles and the stepper actions are labelled', (tester) async {
    final semantics = tester.ensureSemantics();
    setPhone(tester, phone);
    await tester.pumpWidget(todayApp(const TodayPage()));
    await tester.pump();

    expect(find.bySemanticsLabel(RegExp('صلاة الفجر.*مسجّلة')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('صلاة الظهر.*دخل وقتها')), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp('صلاة العشاء.*لسا ما دخل وقتها')), findsOneWidget);
    expect(find.bySemanticsLabel('القرآن، صفحتين من ٥'), findsOneWidget);
    final quran = tester.getSemantics(find.bySemanticsLabel('القرآن، صفحتين من ٥'));
    expect(
      quran.getSemanticsData().customSemanticsActionIds,
      isNotEmpty,
      reason: 'نقّص / عدّل as custom actions',
    );
    expect(find.bySemanticsLabel(RegExp('صحيت الساعة ٦:٤٠')), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('NowCard logs Dhuhr with an undo toast; tile tap adds a page', (tester) async {
    setPhone(tester, phone);
    await tester.pumpWidget(todayApp(const TodayPage()));
    await tester.pump();

    await tester.tap(find.text(TodayStrings.nowPrayerCta(TodayStrings.dhuhr)));
    await tester.pumpAndSettle();
    expect(f.cubit.state.day.dhuhr, isTrue);
    expect(find.text(TodayStrings.loggedPrayer(TodayStrings.dhuhr)), findsOneWidget);

    await tester.tap(find.text(S.undo));
    await tester.pumpAndSettle();
    expect(f.cubit.state.day.dhuhr, isFalse);

    await tester.tap(find.byKey(const ValueKey('tile-quran')));
    await tester.pump();
    expect(f.cubit.state.day.quranPages, 3);
    expect(find.bySemanticsLabel('القرآن، ٣ صفحات من ٥'), findsOneWidget);
  });

  testWidgets('a past day shows the banner and no NowCard', (tester) async {
    setPhone(tester, phone);
    await tester.pumpWidget(todayApp(const TodayPage()));
    await tester.pump();
    await tester.tap(find.bySemanticsLabel(TodayStrings.previousDay));
    await tester.pumpAndSettle();
    expect(find.text(TodayStrings.backToToday), findsOneWidget);
    expect(find.text(TodayStrings.nowPrayerCta(TodayStrings.dhuhr)), findsNothing);
    // Both sleep and wake are editable on a past day.
    expect(find.byKey(const ValueKey('tile-sleep')), findsOneWidget);
    expect(find.byKey(const ValueKey('tile-wake')), findsOneWidget);

    await tester.tap(find.text(TodayStrings.backToToday));
    await tester.pumpAndSettle();
    expect(f.cubit.state.date, dec10);
  });
}
