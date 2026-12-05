import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/di/injection.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/features/today/presentation/today_cubit.dart';
import 'package:yawmi/features/today/presentation/today_page.dart';

import 'today_test_harness.dart';

void main() {
  late TodayFixture f;
  // Week 5 (phase 2): the English and focus areas are active.
  final jan5 = DateTime(2027, 1, 5);

  setUpAll(TodayFixture.registerFallbacks);

  setUp(() {
    f = TodayFixture(now: DateTime(2027, 1, 5, 14))
      ..put(
        DayLog.empty(
          'u',
          jan5,
        ).copyWith(englishMinutes: 30, englishChecks: ['writing']),
      );
    sl.registerSingleton<TodayCubit>(f.cubit);
  });

  tearDown(sl.reset);

  Finder tileValue(String text) => find.descendant(
    of: find.byKey(const ValueKey('tile-english')),
    matching: find.text(text),
  );

  testWidgets(
    'the English tile shows checks, not minutes, and opens 3 yes/no rows',
    (tester) async {
      setPhone(tester, const Size(360, 800));
      await tester.pumpWidget(todayApp(const TodayPage()));
      await tester.pump();

      expect(tileValue(EnglishStrings.tileValue(1, 3)), findsOneWidget);
      expect(
        find.text(arNum(30)),
        findsNothing,
        reason: 'minutes are history only',
      );

      await tester.tap(find.byKey(const ValueKey('tile-english')));
      await tester.pumpAndSettle();
      expect(find.text(EnglishStrings.sheetTitle), findsOneWidget);
      for (final name in [
        EnglishStrings.shadowing,
        EnglishStrings.roleplay,
        EnglishStrings.writing,
      ]) {
        expect(find.text(name), findsOneWidget);
      }
      // Rows are full-width touch targets of at least 48dp.
      final row = find.byKey(const ValueKey('english-check-shadowing'));
      expect(tester.getSize(row).height, greaterThanOrEqualTo(48));

      await tester.tap(row);
      await tester.pump();
      expect(f.cubit.state.day.englishChecks, ['shadowing', 'writing']);
      expect(
        find.descendant(of: row, matching: find.text(EnglishStrings.doneMark)),
        findsOneWidget,
      );

      // Untick writing.
      await tester.tap(find.byKey(const ValueKey('english-check-writing')));
      await tester.pump();
      expect(f.cubit.state.day.englishChecks, ['shadowing']);
      expect(f.cubit.state.day.englishMinutes, 30);

      await tester.tap(find.text(TodayStrings.done));
      await tester.pumpAndSettle();
      expect(tileValue(EnglishStrings.tileValue(1, 3)), findsOneWidget);

      await tester.runAsync(f.cubit.close);
    },
  );
}
