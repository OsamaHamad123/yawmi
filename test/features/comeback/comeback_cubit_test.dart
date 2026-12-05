import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/theme/app_theme.dart';
import 'package:yawmi/features/comeback/domain/comeback.dart';
import 'package:yawmi/features/comeback/domain/comeback_repository.dart';
import 'package:yawmi/features/comeback/presentation/comeback_card.dart';
import 'package:yawmi/features/comeback/presentation/comeback_cubit.dart';

class _FakeRepo implements ComebackRepository {
  List<DayLog> days = [];
  ComebackWeek? current;
  String? answered;

  @override
  List<DayLog> cachedDays() => days;

  @override
  List<DateTime> cachedExpenseDates() => const [];

  @override
  ({int quranPages, int gymDays}) targets() => (quranPages: 10, gymDays: 3);

  @override
  ComebackWeek? week() => current;

  @override
  Future<void> startWeek(DateTime on) async => current = ComebackWeek(on);

  @override
  Future<void> endWeek() async => current = null;

  @override
  String? answeredFor() => answered;

  @override
  Future<void> setAnsweredFor(String key) async => answered = key;
}

void main() {
  final today = DateTime(2026, 12, 20);
  late _FakeRepo repo;

  ComebackCubit build() => ComebackCubit(repo, today: () => today);

  setUp(() {
    repo = _FakeRepo()..days = [DayLog(userId: 'u', date: DateTime(2026, 12, 14), fajr: true)];
  });

  blocTest<ComebackCubit, ComebackState>(
    'after 5 quiet days: the welcome with the halved targets ready',
    build: build,
    act: (c) => c.load(),
    expect: () => [
      ComebackState(
        offer: ComebackOffer(lastLoggedOn: DateTime(2026, 12, 14), quietDays: 5),
        quranPages: 5,
        gymDays: 2,
      ),
    ],
  );

  blocTest<ComebackCubit, ComebackState>(
    'accept: the week starts today, the offer is gone',
    build: build,
    act: (c) async {
      c.load();
      await c.accept();
    },
    skip: 1,
    expect: () => [const ComebackState(daysLeft: 7, quranPages: 5, gymDays: 2)],
    verify: (_) {
      expect(repo.current, ComebackWeek(today));
      expect(repo.answered, '2026-12-14');
    },
  );

  blocTest<ComebackCubit, ComebackState>(
    'decline: no week, and the same gap never asks again',
    build: build,
    act: (c) async {
      c.load();
      await c.decline();
      c.load();
    },
    skip: 1,
    expect: () => [const ComebackState(quranPages: 5, gymDays: 2)],
    verify: (_) => expect(repo.current, isNull),
  );

  blocTest<ComebackCubit, ComebackState>(
    'end the week early',
    setUp: () => repo.current = ComebackWeek(DateTime(2026, 12, 18)),
    build: build,
    act: (c) async {
      c.load();
      await c.endWeek();
    },
    verify: (c) {
      expect(c.state.inWeek, isFalse);
      expect(repo.current, isNull);
    },
  );

  testWidgets('welcome card → one tap → the comeback week hint', (tester) async {
    final c = build();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: Scaffold(
            body: ComebackCard(date: today, cubit: c),
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('comeback-welcome')), findsOneWidget);
    expect(find.textContaining('٥ أيام'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('comeback-accept')));
    await tester.pump();
    expect(find.byKey(const ValueKey('comeback-welcome')), findsNothing);
    expect(find.byKey(const ValueKey('comeback-week')), findsOneWidget);
    expect(find.textContaining('٥ صفحات'), findsOneWidget);
    // Let the haptic pattern and the snackbar run out.
    await tester.pump(const Duration(seconds: 5));
    await tester.runAsync(c.close);
  });
}
