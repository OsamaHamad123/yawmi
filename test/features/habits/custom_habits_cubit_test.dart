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
    expect(c.state.lastSeven, {'a': (done: 2, due: 7), 'b': (done: 1, due: 7)});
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

  test('add: trims, refuses an empty title, hard max of 5', () async {
    final c = build();
    await c.load();
    expect(await c.add('  '), HabitEditResult.invalidTitle);
    expect(await c.add(' قراءة '), HabitEditResult.saved);
    expect(await c.add('أذكار الصباح'), HabitEditResult.saved);
    expect(await c.add('أذكار المسا'), HabitEditResult.saved);
    expect(await c.add('رابعة'), HabitEditResult.saved);
    expect(await c.add('خامسة'), HabitEditResult.saved);
    expect(await c.add('سادسة'), HabitEditResult.full);
    expect(c.state.habits.map((h) => h.title), [
      'قراءة',
      'أذكار الصباح',
      'أذكار المسا',
      'رابعة',
      'خامسة',
    ]);
    expect(c.state.habits.map((h) => h.sort), [0, 1, 2, 3, 4]);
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

  test('add with a schedule: Friday only, hidden on other days', () async {
    final c = build(); // today = Thursday
    await c.load();
    expect(await c.add('سورة الكهف', weekdays: 32), HabitEditResult.saved);
    expect(c.state.habits.single.weekdays, 32);
    expect(c.state.dueOnDate, isEmpty);
    c.showDate(DateTime(2026, 12, 11)); // Friday
    expect(c.state.dueOnDate.map((h) => h.title), ['سورة الكهف']);
    // No day at all would hide it forever: every day instead.
    expect(await c.add('x', weekdays: 0), HabitEditResult.saved);
    expect(c.state.habits.last.weekdays, CustomHabit.everyDay);
    await c.close();
  });

  test('count habit: +1 steps toward the target, done when reached', () async {
    repo = FakeCustomHabitsRepository(habits: [habit('p', target: 3)]);
    final c = build();
    await c.load();
    expect(c.state.counts, {'p': 0});
    expect(await c.addCount('p', 1), 1);
    expect(await c.addCount('p', 1), 2);
    expect(c.state.doneOnDate, isEmpty);
    expect(await c.addCount('p', 1), 3);
    expect(c.state.doneOnDate, {'p'});
    expect(repo.checks.values.single.count, 3);
    expect(await c.addCount('p', -5), 0);
    expect(repo.checks, isEmpty);
    expect(c.state.doneOnDate, isEmpty);
    await c.close();
  });

  test('rename can change the schedule and drop the target', () async {
    repo = FakeCustomHabitsRepository(habits: [habit('p', target: 10)]);
    final c = build();
    await c.load();
    await c.rename('p', 'قراءة', weekdays: 1 | 32);
    expect(repo.habits['p']!.weekdays, 33);
    expect(repo.habits['p']!.target, 10);
    await c.rename('p', 'قراءة', clearTarget: true);
    expect(repo.habits['p']!.target, isNull);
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
