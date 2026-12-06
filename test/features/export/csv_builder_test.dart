import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/models/expense.dart';
import 'package:yawmi/core/models/income.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/features/export/domain/csv_builder.dart';
import 'package:yawmi/features/habits/domain/custom_habit.dart';

void main() {
  test('days CSV: BOM, English header, 1/0 flags, sorted by date, CRLF', () {
    final csv = CsvBuilder.days([
      DayLog(
        userId: 'u',
        date: DateTime(2026, 12, 7),
        quranPages: 3,
        note: 'يوم حلو, الحمد لله',
        latePrayers: const ['fajr', 'isha'],
        mainTask: 'CV',
        mainTaskDone: true,
        energy: 4,
        tarawih: true,
        dayMode: 'sick',
      ),
      DayLog(userId: 'u', date: DateTime(2026, 12, 6), fajr: true, gym: true, sleepAt: '23:30:00'),
    ]);
    expect(csv.startsWith('\ufeff'), isTrue);
    final lines = csv.substring(1).split('\r\n').where((l) => l.isNotEmpty).toList();
    expect(
      lines[0],
      'date,fajr,dhuhr,asr,maghrib,isha,quran_pages,gym,sleep_at,wake_at,focus_sessions,english_minutes,note,late_prayers,english_checks,main_task,main_task_done,energy,tarawih,day_mode',
    );
    expect(lines[1], '2026-12-06,1,0,0,0,0,0,1,23:30:00,,0,0,,,,,0,,0,');
    // A comma inside an Arabic note must be quoted.
    expect(
      lines[2],
      '2026-12-07,0,0,0,0,0,3,0,,,0,0,"يوم حلو, الحمد لله",fajr isha,,CV,1,4,1,sick',
    );
  });

  test('expenses and income use Postgres enum values', () {
    final created = DateTime(2026, 12, 6, 10);
    final e = CsvBuilder.expenses([
      Expense(
        id: '1',
        userId: 'u',
        date: DateTime(2026, 12, 6),
        createdAt: created,
        amount: 45.5,
        category: ExpenseCategory.coffee,
      ),
      Expense(
        id: '3',
        userId: 'u',
        date: DateTime(2026, 12, 7),
        createdAt: created,
        amount: 20,
        currency: Currency.usd,
        category: ExpenseCategory.tools,
        note: '=Claude',
        isWork: true,
      ),
    ]);
    expect(e, contains('date,amount,currency,category,note,created_at,is_work'));
    expect(e, contains('2026-12-06,45.5,EGP,coffee,,${created.toIso8601String()},0'));
    // is_work as 1/0; the note is still formula-escaped.
    expect(e, contains("2026-12-07,20.0,USD,tools,'=Claude,${created.toIso8601String()},1"));

    final i = CsvBuilder.income([
      Income(
        id: '2',
        userId: 'u',
        date: DateTime(2026, 12, 6),
        createdAt: created,
        amount: 300,
        source: IncomeSource.ownClient,
        note: 'موقع',
      ),
    ]);
    expect(i, contains('2026-12-06,300.0,USD,own_client,موقع,'));
  });

  group('formula injection (OWASP CSV injection)', () {
    test('escapeText prefixes = + - @ tab CR with a quote, leaves the rest', () {
      for (final bad in ['=1+1', '+20', '-5', '@SUM(A1)', '\tx', '\rx']) {
        expect(CsvBuilder.escapeText(bad), "'$bad", reason: bad);
      }
      for (final ok in ['', 'قهوة', '5 pounds', "'already", 'a=b']) {
        expect(CsvBuilder.escapeText(ok), ok, reason: ok);
      }
    });

    test('notes are neutralised in every file; negative amounts stay numbers', () {
      final created = DateTime(2026, 12, 6, 10);
      const evil = '=HYPERLINK("http://x","click")';
      final e = CsvBuilder.expenses([
        Expense(
          id: '1',
          userId: 'u',
          date: DateTime(2026, 12, 6),
          createdAt: created,
          amount: -45,
          category: ExpenseCategory.food,
          note: evil,
        ),
      ]);
      // Quoted by the CSV encoder because of the inner quotes/comma; the
      // cell value itself starts with ' so Excel shows it as text.
      expect(e, contains('2026-12-06,-45.0,EGP,food,"\'=HYPERLINK(""http://x"",""click"")"'));

      final i = CsvBuilder.income([
        Income(
          id: '2',
          userId: 'u',
          date: DateTime(2026, 12, 6),
          createdAt: created,
          amount: 10,
          source: IncomeSource.friend,
          note: '@cmd',
        ),
      ]);
      expect(i, contains(",'@cmd,"));

      final d = CsvBuilder.days([DayLog(userId: 'u', date: DateTime(2026, 12, 6), note: '+1 يوم')]);
      expect(d, contains(",'+1 يوم,"));
    });
  });

  test('empty lists still produce a header', () {
    expect(CsvBuilder.income(const []).trimRight(), '\ufeff${CsvBuilder.incomeHeader.join(',')}');
  });

  test('habits CSV: one row per habit per day from its start to its last check', () {
    final habit = CustomHabit(
      id: 'h',
      userId: 'u',
      title: '=قراءة',
      createdAt: DateTime(2026, 12, 6, 10),
    );
    final never = CustomHabit(id: 'n', userId: 'u', title: 'x', createdAt: DateTime(2026, 12, 6));
    final csv = CsvBuilder.habits(
      [habit, never],
      [
        HabitCheck(userId: 'u', habitId: 'h', date: DateTime(2026, 12, 8)),
        HabitCheck(userId: 'u', habitId: 'h', date: DateTime(2026, 12, 6)),
      ],
    );
    final lines = csv.substring(1).split('\r\n').where((l) => l.isNotEmpty).toList();
    expect(lines, [
      'date,habit,done',
      "2026-12-06,'=قراءة,1",
      "2026-12-07,'=قراءة,0",
      "2026-12-08,'=قراءة,1",
    ]);
  });
}
