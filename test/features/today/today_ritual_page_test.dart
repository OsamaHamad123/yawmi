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
  final dec10 = DateTime(2026, 12, 10);

  setUpAll(TodayFixture.registerFallbacks);

  setUp(() {
    // 21:00, every prayer logged: the evening card is up.
    f = TodayFixture(now: DateTime(2026, 12, 10, 21))
      ..put(
        DayLog.empty('u', dec10).copyWith(
          fajr: true,
          dhuhr: true,
          asr: true,
          maghrib: true,
          isha: true,
          gym: true,
          mainTask: 'Ship the API',
        ),
      );
    sl.registerSingleton<TodayCubit>(f.cubit);
  });

  tearDown(() async {
    await sl.reset();
    await f.cubit.close();
  });

  testWidgets('evening: "سكّر يومك" opens the ritual; "مش الليلة" hides it', (tester) async {
    setPhone(tester, const Size(360, 740));
    await tester.pumpWidget(todayApp(const TodayPage()));
    await tester.pump();

    expect(find.text(RitualStrings.shutdownTitle), findsOneWidget);
    expect(find.text(RitualStrings.shutdownSubtitleTask('Ship the API')), findsOneWidget);

    await tester.tap(find.text(RitualStrings.shutdownCta));
    await tester.pumpAndSettle();
    expect(find.text(RitualStrings.todayDoneQuestion), findsOneWidget);
    await tester.tapAt(const Offset(180, 20)); // dismiss the sheet
    await tester.pumpAndSettle();

    await tester.tap(find.text(RitualStrings.shutdownLater));
    await tester.pumpAndSettle();
    expect(find.text(RitualStrings.shutdownTitle), findsNothing);
  });

  testWidgets('main task card: tick it off with a toast, 48dp toggle', (tester) async {
    setPhone(tester, const Size(360, 740));
    await tester.pumpWidget(todayApp(const TodayPage()));
    await tester.pump();
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('main-task-toggle')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    // The card now sits lower (messages moved below the tiles):
    // scrollUntilVisible stops at the first visible pixel, so bring the
    // whole toggle into view before tapping it.
    await tester.ensureVisible(find.byKey(const ValueKey('main-task-toggle')));
    await tester.pumpAndSettle();
    expect(find.text('Ship the API'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('main-task-toggle')));
    await tester.pump();
    expect(f.days.cachedDay(dec10).mainTaskDone, isTrue);
    expect(find.text(RitualStrings.mainTaskDoneToast), findsOneWidget);
    expect(tester.getSize(find.byKey(const ValueKey('main-task-toggle'))).height, 48);
  });
}
