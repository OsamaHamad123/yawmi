import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/features/today/presentation/sheets/make_main_task_sheet.dart';

import 'today_test_harness.dart';

void main() {
  Future<List<(String, DateTime)>> pick(WidgetTester tester, String option) async {
    setPhone(tester, const Size(400, 860));
    final calls = <(String, DateTime)>[];
    await tester.pumpWidget(
      todayApp(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showMakeMainTaskSheet(
                context,
                task: 'أرسل ٣ عروض',
                // 02:00 still belongs to the 9th (the logical day).
                now: () => DateTime(2026, 12, 10, 2),
                setMainTask: (t, d) async => calls.add((t, d)),
              ),
              child: const Text('open'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(option));
    await tester.pumpAndSettle();
    return calls;
  }

  testWidgets('a plan item becomes today\'s main task', (tester) async {
    final calls = await pick(tester, RitualStrings.makeMainTaskToday);
    expect(calls, [('أرسل ٣ عروض', DateTime(2026, 12, 9))]);
    expect(find.text(RitualStrings.madeMainTaskToday), findsOneWidget);
  });

  testWidgets('or tomorrow\'s', (tester) async {
    final calls = await pick(tester, RitualStrings.makeMainTaskTomorrow);
    expect(calls, [('أرسل ٣ عروض', DateTime(2026, 12, 10))]);
  });
}
