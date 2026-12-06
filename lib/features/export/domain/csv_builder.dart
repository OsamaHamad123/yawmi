import 'package:csv/csv.dart';

import '../../../core/models/day_log.dart';
import '../../../core/models/expense.dart';
import '../../../core/models/income.dart';
import '../../../core/utils/dates.dart';
import '../../habits/domain/custom_habit.dart';

/// Pure CSV builders (no IO) for the export: header row in English, one row
/// per record, oldest first.
abstract final class CsvBuilder {
  /// The BOM makes Excel open the file as UTF-8, otherwise Arabic notes show
  /// up as mojibake. CRLF line endings are what Excel/RFC 4180 expect.
  static final _csv = Csv(addBom: true);

  static const daysHeader = [
    'date',
    'fajr',
    'dhuhr',
    'asr',
    'maghrib',
    'isha',
    'quran_pages',
    'gym',
    'sleep_at',
    'wake_at',
    'focus_sessions',
    'english_minutes',
    'note',
    'late_prayers',
    'english_checks',
    'main_task',
    'main_task_done',
    'energy',
    'tarawih',
    'day_mode',
  ];
  static const expensesHeader = [
    'date',
    'amount',
    'currency',
    'category',
    'note',
    'created_at',
    'is_work',
  ];
  static const incomeHeader = ['date', 'amount', 'currency', 'source', 'note', 'created_at'];

  static const habitsHeader = ['date', 'habit', 'done'];

  // 1/0 instead of true/false: sums and averages work directly in Excel.
  static int _b(bool v) => v ? 1 : 0;

  static String days(List<DayLog> days) {
    final sorted = [...days]..sort((a, b) => a.date.compareTo(b.date));
    return _csv.encode([
      daysHeader,
      for (final d in sorted)
        [
          Dates.key(d.date),
          _b(d.fajr),
          _b(d.dhuhr),
          _b(d.asr),
          _b(d.maghrib),
          _b(d.isha),
          d.quranPages,
          _b(d.gym),
          _text(d.sleepAt),
          _text(d.wakeAt),
          d.focusSessions,
          d.englishMinutes,
          _text(d.note),
          d.latePrayers.join(' '),
          d.englishChecks.join(' '),
          _text(d.mainTask),
          _b(d.mainTaskDone),
          d.energy ?? '',
          _b(d.tarawih),
          _text(d.dayMode),
        ],
    ]);
  }

  static String expenses(List<Expense> items) {
    final sorted = [...items]..sort((a, b) => a.date.compareTo(b.date));
    return _csv.encode([
      expensesHeader,
      for (final e in sorted)
        [
          Dates.key(e.date),
          e.amount,
          _json(e.toJson(), 'currency'),
          _json(e.toJson(), 'category'),
          _text(e.note),
          e.createdAt.toIso8601String(),
          _b(e.isWork),
        ],
    ]);
  }

  static String income(List<Income> items) {
    final sorted = [...items]..sort((a, b) => a.date.compareTo(b.date));
    return _csv.encode([
      incomeHeader,
      for (final i in sorted)
        [
          Dates.key(i.date),
          i.amount,
          _json(i.toJson(), 'currency'),
          _json(i.toJson(), 'source'),
          _text(i.note),
          i.createdAt.toIso8601String(),
        ],
    ]);
  }

  /// Custom habits as one row per habit per day, from each habit's first
  /// day (its creation or first check) to its last check: `done` is 1/0, so
  /// a pivot table or AVERAGE gives "x of 7" directly.
  static String habits(List<CustomHabit> habits, List<HabitCheck> checks) {
    final rows = <List<Object>>[];
    for (final h in habits) {
      final done = {
        for (final c in checks)
          if (c.habitId == h.id && h.isDone(c)) Dates.key(c.date),
      };
      if (done.isEmpty) continue;
      final keys = done.toList()..sort();
      var day = Dates.dateOnly(h.createdAt.toLocal());
      final first = Dates.parse(keys.first);
      if (first.isBefore(day)) day = first;
      final last = Dates.parse(keys.last);
      for (; !day.isAfter(last); day = Dates.addDays(day, 1)) {
        // Off days (weekdays schedule) are not "0": no row at all.
        if (!h.dueOn(day)) continue;
        final key = Dates.key(day);
        rows.add([key, _text(h.title), _b(done.contains(key))]);
      }
    }
    rows.sort((a, b) => (a[0] as String).compareTo(b[0] as String));
    return _csv.encode([habitsHeader, ...rows]);
  }

  /// Enum values exactly as stored in Postgres (`EGP`, `own_client`, …).
  static String _json(Map<String, dynamic> json, String key) => _text('${json[key]}');

  /// First characters that make Excel / Sheets / LibreOffice read a cell as
  /// a formula (`=HYPERLINK(...)`, `+1+cmd|...`, `@SUM(...)`), or that some
  /// of them strip before doing so (tab, CR).
  static const _formulaStarts = {'=', '+', '-', '@', '\t', '\r'};

  /// Every text cell goes through here (OWASP "CSV injection"): a leading
  /// `'` makes the spreadsheet show the text as typed instead of running it.
  /// Only strings: numbers are passed as `num`, so a negative amount stays
  /// a number you can sum.
  static String escapeText(String value) =>
      value.isNotEmpty && _formulaStarts.contains(value[0]) ? "'$value" : value;

  static String _text(String? value) => escapeText(value ?? '');
}
