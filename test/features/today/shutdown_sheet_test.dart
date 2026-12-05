import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/l10n/strings_ar.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/today/domain/day_ritual.dart';
import 'package:yawmi/features/today/presentation/ritual/ritual_cubit.dart';
import 'package:yawmi/features/today/presentation/ritual/shutdown_sheet.dart';
import 'package:yawmi/features/today/presentation/widgets/day_reflection_card.dart';

import 'today_test_harness.dart';

/// A button that opens the sheet; the saved answers land in [onSaved].
Widget _opener(RitualCubit cubit, void Function(ShutdownAnswers?) onSaved) => Scaffold(
  body: Builder(
    builder: (context) => Center(
      child: TextButton(
        onPressed: () async => onSaved(await showShutdownSheet(context, cubit)),
        child: const Text('open'),
      ),
    ),
  ),
);

void main() {
  testWidgets('the shutdown sheet walks done? → tomorrow → energy and saves', (tester) async {
    setPhone(tester, const Size(400, 860));
    ShutdownAnswers? finished;
    ShutdownAnswers? popped;
    final cubit = RitualCubit(
      onFinish: (a) async => finished = a,
      todayTask: 'API',
      ideas: const ['Write tests'],
    );
    await tester.pumpWidget(todayApp(_opener(cubit, (a) => popped = a)));
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    // Step 1 of 3, RTL, answered by one tap.
    expect(find.text(RitualStrings.todayDoneQuestion), findsOneWidget);
    expect(find.text(RitualStrings.stepOf(1, 3)), findsOneWidget);
    expect(
      Directionality.of(tester.element(find.text(RitualStrings.todayDoneQuestion))),
      TextDirection.rtl,
    );
    await tester.tap(find.byKey(const ValueKey('ritual-done-yes')));
    await tester.pumpAndSettle();

    // Step 2: pick an idea from this week.
    expect(find.text(RitualStrings.tomorrowQuestion), findsOneWidget);
    await tester.tap(find.text('Write tests'));
    await tester.pump();
    expect(find.widgetWithText(TextField, 'Write tests'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('ritual-next')));
    await tester.pumpAndSettle();

    // Step 3: energy (optional), then finish.
    expect(find.text(RitualStrings.energyQuestion), findsOneWidget);
    final four = find.byKey(const ValueKey('energy-4'));
    expect(tester.getSize(four).height, greaterThanOrEqualTo(48));
    await tester.tap(four);
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('ritual-finish')));
    await tester.pumpAndSettle();

    const expected = ShutdownAnswers(todayDone: true, tomorrowTask: 'Write tests', energy: 4);
    expect(finished, expected);
    expect(popped, expected);
    expect(find.text(RitualStrings.energyQuestion), findsNothing);
  });

  testWidgets('no main task today: starts at tomorrow; back works; dark theme', (tester) async {
    setPhone(tester, const Size(360, 720));
    final cubit = RitualCubit(onFinish: (_) async {});
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.dark(),
        locale: const Locale('ar'),
        supportedLocales: const [Locale('ar')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(
          body: BlocProvider.value(value: cubit, child: const ShutdownSheetBody()),
        ),
      ),
    );
    expect(find.text(RitualStrings.tomorrowQuestion), findsOneWidget);
    expect(find.text(RitualStrings.stepOf(1, 2)), findsOneWidget);
    expect(find.byKey(const ValueKey('ritual-back')), findsNothing);
    await tester.enterText(find.byKey(const ValueKey('ritual-tomorrow-field')), 'Gym plan');
    await tester.tap(find.byKey(const ValueKey('ritual-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('ritual-back')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextField, 'Gym plan'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.runAsync(cubit.close);
  });

  testWidgets('the day note saves 1 s after the last keystroke', (tester) async {
    final saved = <String>[];
    await tester.pumpWidget(todayApp(Scaffold(body: DayNoteField(note: null, onSave: saved.add))));
    final field = find.byKey(const ValueKey('day-note-field'));
    await tester.enterText(field, 'أكبر');
    await tester.pump(const Duration(milliseconds: 600));
    await tester.enterText(field, 'أكبر مشتت');
    await tester.pump(const Duration(milliseconds: 600));
    expect(saved, isEmpty);
    await tester.pump(const Duration(milliseconds: 500));
    expect(saved, ['أكبر مشتت']);
  });

  testWidgets('a pending note is saved when the field goes away', (tester) async {
    final saved = <String>[];
    await tester.pumpWidget(todayApp(Scaffold(body: DayNoteField(note: null, onSave: saved.add))));
    await tester.enterText(find.byKey(const ValueKey('day-note-field')), 'x');
    await tester.pumpWidget(todayApp(const SizedBox()));
    await tester.pump();
    expect(saved, ['x']);
  });
}
