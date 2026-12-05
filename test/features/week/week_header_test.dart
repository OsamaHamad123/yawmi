import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/program/program_calendar.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/week/domain/week_plan.dart';
import 'package:yawmi/features/week/presentation/widgets/week_header.dart';

final _cal = ProgramCalendar(DateTime(2026, 12, 6));

Future<void> _pump(WidgetTester tester, DateTime today) => tester.pumpWidget(
  MaterialApp(
    theme: AppTheme.light(),
    home: Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(body: WeekHeader(position: WeekPosition.of(_cal, today), done: 1, total: 3)),
    ),
  ),
);

void main() {
  testWidgets('week 12: weekly headline, no month note', (tester) async {
    await _pump(tester, DateTime(2027, 2, 21)); // week 12
    expect(find.text(WeekStrings.weekN(12)), findsOneWidget);
    expect(find.text(WeekStrings.monthlyNote), findsNothing);
  });

  testWidgets('week 13: the headline is the month, the week moves to the caption', (tester) async {
    await _pump(tester, DateTime(2027, 2, 28)); // week 13
    expect(find.text(WeekStrings.monthN(4)), findsOneWidget);
    expect(find.text(WeekStrings.weekN(13)), findsNothing);
    expect(find.textContaining(WeekStrings.weekN(13)), findsOneWidget);
    expect(find.text(WeekStrings.monthlyNote), findsOneWidget);
  });

  testWidgets('week 17 is month 5; week 50 stays on month 12', (tester) async {
    await _pump(tester, DateTime(2027, 3, 28)); // week 17
    expect(find.text(WeekStrings.monthN(5)), findsOneWidget);
    await _pump(tester, DateTime(2027, 11, 14)); // week 50
    expect(find.text(WeekStrings.monthN(12)), findsOneWidget);
  });
}
