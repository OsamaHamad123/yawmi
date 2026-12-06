import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/features/quick_entry/data/supabase_entry_interpreter.dart';
import 'package:yawmi/features/quick_entry/domain/quick_entry.dart';

Map<String, Object?> _e(String kind, [Map<String, Object?> fields = const {}]) => {
  'kind': kind,
  'amount': null,
  'currency': null,
  'category': null,
  'note': null,
  'pages': null,
  'time': null,
  'prayers': <String>[],
  'late': false,
  ...fields,
};

void main() {
  List<QuickEntry>? parse(List<Object?> entries) =>
      SupabaseEntryInterpreter.parse({'entries': entries});

  test('maps every kind', () {
    expect(
      parse([
        _e('expense', {'amount': 120, 'category': 'food'}),
        _e('expense', {'amount': 9.5, 'currency': 'USD', 'category': 'other', 'note': ' كتاب '}),
        _e('quran', {'pages': 3}),
        _e('wake', {'time': '06:30'}),
        _e('sleep'),
        _e('gym'),
        _e('prayer', {
          'prayers': ['dhuhr', 'asr'],
          'late': true,
        }),
        _e('prayer'),
      ]),
      const [
        ExpenseEntry(amount: 120, category: ExpenseCategory.food),
        ExpenseEntry(amount: 9.5, currency: Currency.usd, note: 'كتاب'),
        QuranEntry(3),
        WakeEntry(EntryTime(6, 30)),
        SleepEntry(),
        GymEntry(),
        PrayerEntry([Prayer.dhuhr, Prayer.asr], true),
        PrayerEntry(),
      ],
    );
  });

  test('drops what it cannot trust', () {
    expect(
      parse([
        _e('expense'), // no amount
        _e('expense', {'amount': -5}),
        _e('quran', {'pages': 0}),
        _e('income', {'amount': 100}),
        'junk',
      ]),
      isEmpty,
    );
    expect(
      parse([
        _e('wake', {'time': '25:00'}),
      ]),
      const [WakeEntry()],
    );
    expect(
      parse([
        _e('prayer', {
          'prayers': ['brunch', 'isha'],
        }),
      ]),
      const [
        PrayerEntry([Prayer.isha]),
      ],
    );
    expect(
      parse([
        _e('expense', {'amount': 10, 'category': 'yachts'}),
      ]),
      const [ExpenseEntry(amount: 10)],
    );
  });

  test('a malformed answer is a failure, not an empty list', () {
    expect(SupabaseEntryInterpreter.parse(null), isNull);
    expect(SupabaseEntryInterpreter.parse({'error': 'x'}), isNull);
    expect(SupabaseEntryInterpreter.parse({'entries': <Object?>[]}), isEmpty);
  });
}
