import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/models/expense.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/core/program/areas_repository.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/today/domain/day_repository.dart';
import 'package:yawmi/features/today/domain/expense_repository.dart';
import 'package:yawmi/features/today/presentation/today_cubit.dart';

import 'domain/fixed_times.dart';

class MockDays extends Mock implements DayRepository {}

class MockExpenses extends Mock implements ExpenseRepository {}

class _MockProfile extends Mock implements ProfileRepository {}

class _MockAreas extends Mock implements AreasRepository {}

/// A Today cubit over in-memory fakes: a mutable day cache (so writes on
/// other dates are visible), fixed prayer times and a settable clock.
class TodayFixture {
  TodayFixture({DateTime? now}) : now = now ?? DateTime(2026, 12, 10, 14) {
    when(() => days.cachedDay(any())).thenAnswer((i) {
      final d = i.positionalArguments.first as DateTime;
      return cache[_key(d)] ?? DayLog.empty('u', d);
    });
    when(() => days.fetchDay(any())).thenAnswer(
      (i) async => days.cachedDay(i.positionalArguments.first as DateTime),
    );
    when(() => days.saveDay(any())).thenAnswer((i) async {
      final d = i.positionalArguments.first as DayLog;
      cache[_key(d.date)] = d;
    });
    when(days.migrateLegacyLateMarks).thenAnswer((_) async => 0);
    when(() => expenses.cachedForDate(any())).thenAnswer((_) => [...expenseList]);
    when(() => expenses.fetchForDate(any())).thenAnswer((_) async => [...expenseList]);
    when(() => expenses.add(any())).thenAnswer((_) async {});
    when(() => expenses.delete(any())).thenAnswer((_) async {});
    when(() => expenses.restore(any())).thenAnswer((_) async {});
    when(profile.current).thenReturn(Profile(userId: 'u', programStart: DateTime(2026, 12, 6)));
    when(areas.cached).thenReturn(const []);
  }

  static void registerFallbacks() {
    registerFallbackValue(DateTime(2026));
    registerFallbackValue(DayLog.empty('u', DateTime(2026)));
    registerFallbackValue(
      Expense(
        id: 'f',
        userId: 'u',
        date: DateTime(2026),
        createdAt: DateTime(2026),
        amount: 1,
        category: ExpenseCategory.food,
      ),
    );
  }

  DateTime now;
  final days = MockDays();
  final expenses = MockExpenses();
  final profile = _MockProfile();
  final areas = _MockAreas();
  final cache = <String, DayLog>{};
  final expenseList = <Expense>[];

  static String _key(DateTime d) => '${d.year}-${d.month}-${d.day}';

  void put(DayLog d) => cache[_key(d.date)] = d;

  late final TodayCubit cubit = TodayCubit(
    days: days,
    expenses: expenses,
    profile: profile,
    areas: areas,
    prayers: FixedPrayerTimes(),
    notifications: NoopNotificationScheduler(),
    clock: () => now,
  );
}

/// The app's real theme (no network fonts), Arabic, with an optional text
/// scale. The locale makes it RTL.
Widget todayApp(Widget home, {double textScale = 1}) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: AppTheme.light(googleFonts: false),
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(textScale)),
    child: child!,
  ),
  home: home,
);

void setPhone(WidgetTester tester, Size size) {
  tester.view
    ..physicalSize = size
    ..devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}
