import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/features/quick_entry/data/supabase_entry_inbox.dart';
import 'package:yawmi/features/quick_entry/domain/entry_inbox.dart';
import 'package:yawmi/features/quick_entry/domain/quick_entry.dart';
import 'package:yawmi/features/quick_entry/presentation/inbox_applier.dart';
import 'package:yawmi/features/today/presentation/today_cubit.dart';

class _MockCubit extends Mock implements TodayCubit {}

class _FakeInbox implements EntryInbox {
  _FakeInbox(this.lines);
  final List<InboxLine> lines;
  final applied = <String>[];

  @override
  Future<List<InboxLine>> processed() async => lines;

  @override
  Future<void> markApplied(Iterable<String> ids) async => applied.addAll(ids);

  @override
  Future<bool> send(
    String text, {
    required DateTime typedAt,
    Prayer? duePrayer,
    DateTime? dueDate,
  }) => throw UnimplementedError();
}

void main() {
  late _MockCubit cubit;

  setUp(() {
    cubit = _MockCubit();
    when(() => cubit.ensureLoaded()).thenReturn(null);
    when(
      () => cubit.addExpense(
        amount: any(named: 'amount'),
        currency: any(named: 'currency'),
        category: any(named: 'category'),
        note: any(named: 'note'),
        on: any(named: 'on'),
      ),
    ).thenAnswer((_) async => null);
    when(() => cubit.addQuran(any(), on: any(named: 'on'))).thenAnswer((_) async {});
    when(() => cubit.setWakeRaw(any(), on: any(named: 'on'))).thenAnswer((_) async {});
    when(() => cubit.setSleepRaw(any(), on: any(named: 'on'))).thenAnswer((_) async {});
    when(
      () => cubit.setGym(
        done: any(named: 'done'),
        on: any(named: 'on'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => cubit.setPrayer(
        any(),
        done: any(named: 'done'),
        late: any(named: 'late'),
        on: any(named: 'on'),
      ),
    ).thenAnswer((_) async {});
  });

  setUpAll(() {
    registerFallbackValue(Prayer.fajr);
    registerFallbackValue(Currency.egp);
    registerFallbackValue(ExpenseCategory.other);
    registerFallbackValue(DateTime(2026));
  });

  InboxLine line(DateTime at, List<QuickEntry> entries, {Prayer? due, DateTime? dueDate}) =>
      InboxLine(id: 'l', typedAt: at, entries: entries, duePrayer: due, dueDate: dueDate);

  test('lands on the day it was typed, not the day it was processed', () async {
    final at = DateTime(2026, 12, 6, 14, 30);
    await InboxApplier.apply(
      cubit,
      line(at, const []),
      const ExpenseEntry(amount: 120, category: ExpenseCategory.food),
    );
    verify(
      () => cubit.addExpense(
        amount: 120,
        currency: Currency.egp,
        category: ExpenseCategory.food,
        on: DateTime(2026, 12, 6),
      ),
    ).called(1);
  });

  test('"woke up" / "going to sleep" without a time mean when typed', () async {
    await InboxApplier.apply(
      cubit,
      line(DateTime(2026, 12, 7, 6, 40), const []),
      const WakeEntry(),
    );
    verify(() => cubit.setWakeRaw('06:40:00', on: DateTime(2026, 12, 7))).called(1);

    // 00:30 on Dec 7 belongs to Dec 6's night.
    await InboxApplier.apply(
      cubit,
      line(DateTime(2026, 12, 7, 0, 30), const []),
      const SleepEntry(),
    );
    verify(() => cubit.setSleepRaw('00:30:00', on: DateTime(2026, 12, 6))).called(1);
  });

  test('"صليت" alone logs the prayer that was due when typed', () async {
    final applied = await InboxApplier.apply(
      cubit,
      line(
        DateTime(2026, 12, 7, 0, 30),
        const [],
        due: Prayer.isha,
        dueDate: DateTime(2026, 12, 6),
      ),
      const PrayerEntry(),
    );
    expect(applied, isTrue);
    verify(() => cubit.setPrayer(Prayer.isha, done: true, on: DateTime(2026, 12, 6))).called(1);

    final none = await InboxApplier.apply(
      cubit,
      line(DateTime(2026, 12, 7, 9), const []),
      const PrayerEntry(),
    );
    expect(none, isFalse);
  });

  test('run saves every line once and marks each applied', () async {
    final inbox = _FakeInbox([
      InboxLine(
        id: 'a',
        typedAt: DateTime(2026, 12, 6, 13),
        entries: const [QuranEntry(3), GymEntry()],
      ),
      InboxLine(id: 'b', typedAt: DateTime(2026, 12, 6, 13), entries: const []),
    ]);
    final saved = await InboxApplier(() => cubit, inbox).run();
    expect(saved, 2);
    expect(inbox.applied, ['a', 'b']);
    verify(() => cubit.addQuran(3, on: DateTime(2026, 12, 6))).called(1);
    verify(() => cubit.setGym(done: true, on: DateTime(2026, 12, 6))).called(1);
  });

  group('table rows', () {
    test('typed_at is local wall-clock, due prayer by name', () {
      final row = SupabaseEntryInbox.row(
        ' paid 120 ',
        DateTime(2026, 12, 6, 15, 4, 5),
        Prayer.asr,
        DateTime(2026, 12, 6),
      );
      expect(row, {
        'text': 'paid 120',
        'typed_at': '2026-12-06T15:04:05.000',
        'due_prayer': 'asr',
        'due_date': '2026-12-06',
      });
    });

    test('reads a processed row back', () {
      final l = SupabaseEntryInbox.line({
        'id': 'x',
        'typed_at': '2026-12-06T15:04:05',
        'due_prayer': 'asr',
        'due_date': '2026-12-06',
        'entries': {
          'entries': [
            {'kind': 'quran', 'pages': 3},
          ],
        },
      });
      expect(
        l,
        InboxLine(
          id: 'x',
          typedAt: DateTime(2026, 12, 6, 15, 4, 5),
          entries: const [QuranEntry(3)],
          duePrayer: Prayer.asr,
          dueDate: DateTime(2026, 12, 6),
        ),
      );
      expect(SupabaseEntryInbox.line({'id': 'x', 'typed_at': 'junk'}), isNull);
    });
  });
}
