import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/features/catch_up/presentation/catch_up_page.dart';

import '../today/today_test_harness.dart';

void main() {
  setUpAll(TodayFixture.registerFallbacks);

  late TodayFixture f;
  final dec10 = DateTime(2026, 12, 10);

  setUp(() async {
    // Friday-free Thursday 21:30, only Isha and Quran missing.
    f = TodayFixture(now: DateTime(2026, 12, 10, 21, 30));
    f.put(
      DayLog.empty(
        'u',
        dec10,
      ).copyWith(fajr: true, dhuhr: true, asr: true, maghrib: true, gym: true, wakeAt: '06:00:00'),
    );
    await f.cubit.load();
  });

  testWidgets('buttons answer each card, then the done screen', (tester) async {
    setPhone(tester, const Size(400, 800));
    await tester.pumpWidget(todayApp(CatchUpPage(today: f.cubit)));
    expect(find.text(CatchUpStrings.prayerQuestion(TodayStrings.isha)), findsOneWidget);
    expect(find.text(CatchUpStrings.progress(1, 2)), findsOneWidget);

    await tester.tap(find.text(CatchUpStrings.prayerOnTime));
    await tester.pumpAndSettle();
    expect(f.cubit.dayOn(dec10).isha, isTrue);
    expect(find.text(CatchUpStrings.quranQuestion), findsOneWidget);

    await tester.tap(find.text(CatchUpStrings.quranNone));
    await tester.pumpAndSettle();
    expect(f.cubit.dayOn(dec10).quranPages, 0);
    expect(find.text(CatchUpStrings.doneTitle), findsOneWidget);
    expect(find.text(CatchUpStrings.doneSaved(1)), findsOneWidget);
  });

  testWidgets('a right swipe = yes; TalkBack gets every answer as an action', (tester) async {
    setPhone(tester, const Size(400, 800));
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(todayApp(CatchUpPage(today: f.cubit)));

    final question = find.text(CatchUpStrings.prayerQuestion(TodayStrings.isha));
    final node = tester.getSemantics(
      find.ancestor(of: question, matching: find.byType(Semantics)).first,
    );
    final labels = node.getSemanticsData().customSemanticsActionIds!.map(
      (id) => CustomSemanticsAction.getAction(id)!.label,
    );
    expect(
      labels,
      containsAll([
        CatchUpStrings.prayerOnTime,
        CatchUpStrings.prayerLate,
        CatchUpStrings.prayerMissed,
      ]),
    );

    await tester.drag(question, const Offset(200, 0));
    await tester.pumpAndSettle();
    expect(f.cubit.dayOn(dec10).isha, isTrue);
    expect(find.text(CatchUpStrings.quranQuestion), findsOneWidget);

    // "رجوع" brings Isha back and unlogs it.
    await tester.tap(find.text(CatchUpStrings.back));
    await tester.pumpAndSettle();
    expect(f.cubit.dayOn(dec10).isha, isFalse);
    expect(question, findsOneWidget);
    handle.dispose();
  });

  testWidgets('nothing missing: the done screen says so', (tester) async {
    f.put(f.cubit.dayOn(dec10).copyWith(isha: true, quranPages: 2));
    await tester.runAsync(f.cubit.refresh);
    await tester.pumpWidget(todayApp(CatchUpPage(today: f.cubit)));
    expect(find.text(CatchUpStrings.doneNothing), findsOneWidget);
  });
}
