import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/models/expense.dart';
import 'package:yawmi/core/models/income.dart';
import 'package:yawmi/core/models/money_enums.dart';
import 'package:yawmi/features/export/domain/csv_builder.dart';

void main() {
  test('days CSV: BOM, English header, 1/0 flags, sorted by date, CRLF', () {
    final csv = CsvBuilder.days([
      DayLog(userId: 'u', date: DateTime(2026, 12, 7), quranPages: 3, note: 'يوم حلو, الحمد لله'),
      DayLog(userId: 'u', date: DateTime(2026, 12, 6), fajr: true, gym: true, sleepAt: '23:30:00'),
    ]);
    expect(csv.startsWith('\ufeff'), isTrue);
    final lines = csv.substring(1).split('\r\n').where((l) => l.isNotEmpty).toList();
    expect(lines[0],
        'date,fajr,dhuhr,asr,maghrib,isha,quran_pages,gym,sleep_at,wake_at,focus_sessions,english_minutes,note');
    expect(lines[1], '2026-12-06,1,0,0,0,0,0,1,23:30:00,,0,0,');
    // A comma inside an Arabic note must be quoted.
    expect(lines[2], '2026-12-07,0,0,0,0,0,3,0,,,0,0,"يوم حلو, الحمد لله"');
  });

  test('expenses and income use Postgres enum values', () {
    final created = DateTime(2026, 12, 6, 10);
    final e = CsvBuilder.expenses([
      Expense(
        id: '1', userId: 'u', date: DateTime(2026, 12, 6), createdAt: created,
        amount: 45.5, category: ExpenseCategory.coffee,
      ),
    ]);
    expect(e, contains('date,amount,currency,category,note,created_at'));
    expect(e, contains('2026-12-06,45.5,EGP,coffee,,${created.toIso8601String()}'));

    final i = CsvBuilder.income([
      Income(
        id: '2', userId: 'u', date: DateTime(2026, 12, 6), createdAt: created,
        amount: 300, source: IncomeSource.ownClient, note: 'موقع',
      ),
    ]);
    expect(i, contains('2026-12-06,300.0,USD,own_client,موقع,'));
  });

  test('empty lists still produce a header', () {
    expect(CsvBuilder.income(const []).trimRight(), '\ufeff${CsvBuilder.incomeHeader.join(',')}');
  });
}
