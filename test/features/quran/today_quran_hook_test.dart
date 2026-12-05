import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/program/areas_repository.dart';
import 'package:yawmi/features/notifications/domain/notification_scheduler.dart';
import 'package:yawmi/features/profile/domain/profile.dart';
import 'package:yawmi/features/profile/domain/profile_repository.dart';
import 'package:yawmi/features/today/domain/day_repository.dart';
import 'package:yawmi/features/today/domain/expense_repository.dart';
import 'package:yawmi/features/today/presentation/today_cubit.dart';

import '../today/domain/fixed_times.dart';

class _MockDays extends Mock implements DayRepository {}

class _MockExpenses extends Mock implements ExpenseRepository {}

class _MockProfile extends Mock implements ProfileRepository {}

class _MockAreas extends Mock implements AreasRepository {}

class _MockNotifications extends Mock implements NotificationScheduler {}

/// F5: every change of a day's Quran pages tells the khatma tracker by how
/// much it moved (TodayCubit.onQuranPages).
void main() {
  final dec10 = DateTime(2026, 12, 10);
  final dec9 = DateTime(2026, 12, 9);
  late _MockDays days;
  late Map<DateTime, DayLog> cache;
  late List<int> moves;
  late TodayCubit cubit;

  setUpAll(() {
    registerFallbackValue(DayLog.empty('u', DateTime(2026)));
    registerFallbackValue(DateTime(2026));
  });

  setUp(() async {
    days = _MockDays();
    final expenses = _MockExpenses();
    final profile = _MockProfile();
    final areas = _MockAreas();
    final notifications = _MockNotifications();
    cache = {dec10: DayLog.empty('u', dec10).copyWith(quranPages: 2)};
    moves = [];
    when(profile.current).thenReturn(Profile(userId: 'u', programStart: DateTime(2026, 12, 6)));
    when(areas.cached).thenReturn(const []);
    when(() => days.cachedDay(any())).thenAnswer((i) {
      final d = i.positionalArguments.first as DateTime;
      return cache[d] ?? DayLog.empty('u', d);
    });
    when(() => days.fetchDay(any()))
        .thenAnswer((i) async => days.cachedDay(i.positionalArguments.first as DateTime));
    when(() => days.saveDay(any())).thenAnswer((i) async {
      final d = i.positionalArguments.first as DayLog;
      cache[d.date] = d;
    });
    when(days.migrateLegacyLateMarks).thenAnswer((_) async => 0);
    when(() => expenses.cachedForDate(any())).thenReturn(const []);
    when(() => expenses.fetchForDate(any())).thenAnswer((_) async => const []);
    when(() => notifications.onDayLogged(any())).thenAnswer((_) async {});
    cubit = TodayCubit(
      days: days,
      expenses: expenses,
      profile: profile,
      areas: areas,
      prayers: FixedPrayerTimes(),
      notifications: notifications,
      clock: () => DateTime(2026, 12, 10, 14),
      onQuranPages: (delta) async => moves.add(delta),
    );
    await cubit.load();
  });

  tearDown(() => cubit.close());

  test('+1, −1, a jump and an absolute set report the real change', () async {
    await cubit.incrementQuran(); // 2 -> 3
    await cubit.decrementQuran(); // 3 -> 2
    await cubit.addQuran(10); // 2 -> 12
    await cubit.setQuran(5); // 12 -> 5
    expect(moves, [1, -1, 10, -7]);
    expect(cubit.state.day.quranPages, 5);
  });

  test('no move when nothing changed or it would go below 0', () async {
    await cubit.setQuran(2);
    await cubit.addQuran(-9); // clamps 2 -> 0: moved −2, not −9
    await cubit.decrementQuran(); // already 0
    expect(moves, [-2]);
  });

  test('another date (yesterday from the quick log) moves it too', () async {
    await cubit.addQuran(4, on: dec9);
    expect(moves, [4]);
    expect(cache[dec9]!.quranPages, 4);
  });
}
