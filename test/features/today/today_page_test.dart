import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/di/injection.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/models/expense.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/core/program/areas_repository.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/today/domain/day_repository.dart';
import 'package:yawmi/features/today/domain/expense_repository.dart';
import 'package:yawmi/features/today/presentation/today_cubit.dart';
import 'package:yawmi/features/today/presentation/today_page.dart';

class _MockDays extends Mock implements DayRepository {}

class _MockExpenses extends Mock implements ExpenseRepository {}

class _MockProfile extends Mock implements ProfileRepository {}

class _MockAreas extends Mock implements AreasRepository {}

void main() {
  final day = DateTime(2026, 12, 10);

  setUpAll(() {
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(DayLog.empty('u', DateTime(2026)));
  });

  setUp(() {
    final days = _MockDays();
    final expenses = _MockExpenses();
    final profile = _MockProfile();
    final areas = _MockAreas();
    final expense = Expense(
      id: 'e1',
      userId: 'u',
      date: day,
      createdAt: DateTime(2026, 12, 10, 9),
      amount: 75,
      category: ExpenseCategory.coffee,
      note: 'مع صاحبي',
    );
    when(() => days.cachedDay(any())).thenReturn(DayLog.empty('u', day).copyWith(fajr: true));
    when(() => days.fetchDay(any())).thenAnswer((_) async => DayLog.empty('u', day));
    when(() => days.saveDay(any())).thenAnswer((_) async {});
    when(() => expenses.cachedForDate(any())).thenReturn([expense]);
    when(() => expenses.fetchForDate(any())).thenAnswer((_) async => [expense]);
    when(profile.current)
        .thenReturn(Profile(userId: 'u', programStart: DateTime(2026, 12, 6)));
    when(areas.cached).thenReturn(const []);
    sl.registerFactory<TodayCubit>(
      () => TodayCubit(
        days: days,
        expenses: expenses,
        profile: profile,
        areas: areas,
        prayers: PrayerTimesService(),
        notifications: NoopNotificationScheduler(),
        clock: () => DateTime(2026, 12, 10, 14),
      ),
    );
  });

  tearDown(sl.reset);

  testWidgets('renders all sections on a small phone without overflow', (tester) async {
    tester.view
      ..physicalSize = const Size(360, 780)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      const MaterialApp(
        locale: Locale('ar'),
        supportedLocales: [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: TodayPage(),
      ),
    );
    await tester.pump();

    expect(find.text(TodayStrings.fajr), findsOneWidget);
    expect(find.text(TodayStrings.isha), findsOneWidget);
    expect(find.text(TodayStrings.wakeNow), findsOneWidget);

    // Scroll to the expense card and save one with an empty amount → snackbar.
    await tester.drag(find.byType(ListView), const Offset(0, -2000));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text(TodayStrings.categoryFood));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text(TodayStrings.invalidAmount), findsOneWidget);
    expect(find.text('75 ج.م'), findsWidgets);
  });
}
