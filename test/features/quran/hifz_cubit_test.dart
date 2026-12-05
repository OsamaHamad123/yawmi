import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/features/quran/domain/hifz_week.dart';
import 'package:yawmi/features/quran/presentation/hifz_cubit.dart';

import 'quran_test_fakes.dart';

void main() {
  final week = DateTime(2026, 12, 13);
  final last = DateTime(2026, 12, 6);
  late FakeQuranRepository repo;

  setUp(() => repo = FakeQuranRepository());
  tearDown(() => repo.dispose());

  HifzCubit build() => HifzCubit(repo, weekStart: week);

  blocTest<HifzCubit, HifzState>(
    'first week ever: no draft, no history',
    build: build,
    act: (c) => c.load(),
    verify: (c) {
      expect(c.state.week, isNull);
      expect(c.state.saved, isFalse);
      expect(c.state.history, isEmpty);
    },
  );

  blocTest<HifzCubit, HifzState>(
    "carries last week's surah over as an unsaved draft, with history",
    setUp: () =>
        repo.serverHifz.add(HifzWeek(userId: 'u1', weekStart: last, surah: 67, newLines: 12)),
    build: build,
    act: (c) => c.load(),
    verify: (c) {
      expect(c.state.week!.surah, 67);
      expect(c.state.week!.newLines, 0);
      expect(c.state.saved, isFalse);
      expect(c.state.history.single.weekStart, last);
      expect(repo.savedHifz, isEmpty);
    },
  );

  blocTest<HifzCubit, HifzState>(
    'every change saves the whole week at once; a review week has no new lines',
    build: build,
    act: (c) async {
      await c.load();
      await c.setSurah(18);
      await c.setNewLines(9);
      await c.setReviewWeek(review: true);
    },
    verify: (c) {
      expect(repo.savedHifz, hasLength(3));
      final saved = repo.savedHifz.last;
      expect(saved.weekStart, week);
      expect(saved.surah, 18);
      expect(saved.reviewWeek, isTrue);
      expect(saved.newLines, 0);
      expect(c.state.saved, isTrue);
    },
  );

  blocTest<HifzCubit, HifzState>(
    'clamps out-of-range input',
    build: build,
    act: (c) async {
      await c.setSurah(200);
      await c.setNewLines(-4);
    },
    verify: (c) {
      expect(c.state.week!.surah, 114);
      expect(c.state.week!.newLines, 0);
    },
  );
}
