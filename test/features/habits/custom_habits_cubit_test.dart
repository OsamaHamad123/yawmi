import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/features/habits/domain/custom_habit.dart';
import 'package:yawmi/features/habits/presentation/custom_habits_cubit.dart';

import 'habits_test_fakes.dart';

void main() {
  final today = DateTime(2026, 12, 10);
  late FakeCustomHabitsRepository repo;

  CustomHabitsCubit build() => CustomHabitsCubit(repo, today: () => today);

  setUp(() => repo = FakeCustomHabitsRepository());

  test('load: active habits in order, done today, x/7; archived hidden', () async {
    repo = FakeCustomHabitsRepository(
      habits: [habit('b', sort: 1), habit('a'), habit('old', archived: true)],
      checks: [
        check('a', today),
        check('a', DateTime(2026, 12, 9)),
        check('b', DateTime(2026, 12, 9)),
        check('old', today),
      ],
    );
    final c = build();
    await c.load();
    expect(c.state.habits.map((h) => h.id), ['a', 'b']);
    expect(c.state.doneOnDate, {'a'});
    expect(c.state.lastSeven, {'a': 2, 'b': 1});
    expect(repo.refreshes, 1);
    await c.close();
  });

  blocTest<CustomHabitsCubit, CustomHabitsState>(
    'toggle flips the shown day optimistically and persists it',
    setUp: () => repo = FakeCustomHabitsRepository(habits: [habit('a')]),
    build: build,
    act: (c) async {
      await c.load();
      await c.toggle('a');
    },
    verify: (c) {
      expect(c.state.doneOnDate, {'a'});
      expect(repo.checks.keys, [HabitCheck.keyOf('a', today)]);
    },
  );

  test('toggle on a past date writes that date', () async {
    repo = FakeCustomHabitsRepository(habits: [habit('a')]);
    final c = build();
    await c.load();
    c.showDate(DateTime(2026, 12, 8));
    expect(await c.toggle('a'), isTrue);
    expect(repo.checks.keys, [HabitCheck.keyOf('a', DateTime(2026, 12, 8))]);
    expect(await c.toggle('a'), isFalse);
    expect(repo.checks, isEmpty);
    await c.close();
  });

  test('add: trims, refuses an empty title, hard max of 3', () async {
    final c = build();
    await c.load();
    expect(await c.add('  '), HabitEditResult.invalidTitle);
    expect(await c.add(' قراءة '), HabitEditResult.saved);
    expect(await c.add('أذكار الصباح'), HabitEditResult.saved);
    expect(await c.add('أذكار المسا'), HabitEditResult.saved);
    expect(await c.add('رابعة'), HabitEditResult.full);
    expect(c.state.habits.map((h) => h.title), ['قراءة', 'أذكار الصباح', 'أذكار المسا']);
    expect(c.state.habits.map((h) => h.sort), [0, 1, 2]);
    expect(c.state.canAdd, isFalse);
    await c.close();
  });

  test('archive frees a slot; restore brings it back (undo)', () async {
    repo = FakeCustomHabitsRepository(
      habits: [habit('a'), habit('b', sort: 1), habit('c', sort: 2)],
    );
    final c = build();
    await c.load();
    final removed = await c.archive('b');
    expect(removed?.id, 'b');
    expect(repo.habits['b']!.archived, isTrue);
    expect(c.state.habits.map((h) => h.id), ['a', 'c']);
    expect(c.state.canAdd, isTrue);
    await c.restore(removed!);
    expect(c.state.habits.map((h) => h.id), ['a', 'b', 'c']);
    await c.close();
  });

  test('rename keeps the id; an invalid title changes nothing', () async {
    repo = FakeCustomHabitsRepository(habits: [habit('a')]);
    final c = build();
    await c.load();
    expect(await c.rename('a', 'قراءة ٢٠ دقيقة'), HabitEditResult.saved);
    expect(repo.habits['a']!.title, 'قراءة ٢٠ دقيقة');
    expect(await c.rename('a', ''), HabitEditResult.invalidTitle);
    expect(repo.habits['a']!.title, 'قراءة ٢٠ دقيقة');
    await c.close();
  });

  test('a cache change from elsewhere re-reads (debounced)', () async {
    repo = FakeCustomHabitsRepository(habits: [habit('a')]);
    final c = CustomHabitsCubit(repo, today: () => today, refreshDebounce: Duration.zero);
    await c.load();
    await repo.setDone('a', today, done: true);
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(c.state.doneOnDate, {'a'});
    await c.close();
  });
}
