import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/habits/domain/custom_habit.dart';
import 'package:yawmi/features/habits/presentation/custom_habits_cubit.dart';
import 'package:yawmi/features/habits/presentation/widgets/custom_habit_tiles.dart';
import 'package:yawmi/features/habits/presentation/widgets/custom_habits_settings_section.dart';

import 'habits_test_fakes.dart';

Widget _app(Widget child) => MaterialApp(
  theme: AppTheme.light(),
  home: Directionality(
    textDirection: TextDirection.rtl,
    child: Scaffold(body: ListView(children: [child])),
  ),
);

void main() {
  final today = DateTime(2026, 12, 10);

  testWidgets('Today: a tile per habit, tap marks it done', (tester) async {
    final repo = FakeCustomHabitsRepository(habits: [habit('a'), habit('b', sort: 1)]);
    final c = CustomHabitsCubit(repo, today: () => today);
    await tester.runAsync(c.load);
    await tester.pumpWidget(_app(CustomHabitTiles(date: today, cubit: c)));
    expect(find.text('عادة a'), findsOneWidget);
    expect(find.text('عادة b'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('tile-habit-a')));
    await tester.pump(const Duration(seconds: 1));
    expect(repo.checks.keys, [HabitCheck.keyOf('a', today)]);
    expect(find.text('تمّ'), findsOneWidget);
    await tester.runAsync(c.close);
  });

  testWidgets('Today: nothing at all without habits', (tester) async {
    final c = CustomHabitsCubit(FakeCustomHabitsRepository(), today: () => today);
    await tester.pumpWidget(_app(CustomHabitTiles(date: today, cubit: c)));
    expect(find.byType(GridView), findsNothing);
    expect(find.textContaining('عادة'), findsNothing);
    await tester.runAsync(c.close);
  });

  testWidgets('Settings: add a habit from a suggestion; full at 3', (tester) async {
    final repo = FakeCustomHabitsRepository(habits: [habit('a'), habit('b', sort: 1)]);
    await tester.pumpWidget(
      _app(CustomHabitsSettingsSection(cubit: () => CustomHabitsCubit(repo, today: () => today))),
    );
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('settings-habit-add')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('قراءة'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('habit-save')));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(repo.habits.values.map((h) => h.title), contains('قراءة'));
    // Three habits: the add row turns into "full".
    expect(find.byKey(const ValueKey('settings-habit-add')), findsNothing);
    expect(find.text('عندك ٣ عادات. شيل وحدة لتضيف غيرها.'), findsOneWidget);
    // Unmounting closes the provider's cubit.
    await tester.pumpWidget(const SizedBox());
  });
}
