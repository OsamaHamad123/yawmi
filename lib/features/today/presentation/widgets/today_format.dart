import 'package:intl/intl.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/money_enums.dart';
import '../../../../core/prayer/prayer_times_service.dart';
import '../../../../core/utils/dates.dart';

/// Labels + Arabic date/time formatting for the Today widgets.
abstract final class TodayFormat {
  static String prayer(Prayer p) => switch (p) {
        Prayer.fajr => TodayStrings.fajr,
        Prayer.dhuhr => TodayStrings.dhuhr,
        Prayer.asr => TodayStrings.asr,
        Prayer.maghrib => TodayStrings.maghrib,
        Prayer.isha => TodayStrings.isha,
      };

  static String category(ExpenseCategory c) => switch (c) {
        ExpenseCategory.food => TodayStrings.categoryFood,
        ExpenseCategory.coffee => TodayStrings.categoryCoffee,
        ExpenseCategory.transport => TodayStrings.categoryTransport,
        ExpenseCategory.subs => TodayStrings.categorySubs,
        ExpenseCategory.wife => TodayStrings.categoryWife,
        ExpenseCategory.clothes => TodayStrings.categoryClothes,
        ExpenseCategory.outing => TodayStrings.categoryOuting,
        ExpenseCategory.tools => TodayStrings.categoryTools,
        ExpenseCategory.other => TodayStrings.categoryOther,
      };

  static String money(double amount, Currency c) =>
      TodayStrings.money(amount, usd: c == Currency.usd);

  /// "السبت ٥ ديسمبر". The `ar` date symbols are loaded by
  /// flutter_localizations; the fallback only matters in bare unit tests.
  static String longDate(DateTime d) =>
      _safe(() => DateFormat('EEEE d MMMM', 'ar').format(d), () => Dates.key(d));

  /// Prayer time, e.g. "٤:٥٢".
  static String shortTime(DateTime t) => _safe(
        () => DateFormat('h:mm', 'ar').format(t),
        () => arNum('${t.hour % 12 == 0 ? 12 : t.hour % 12}:${t.minute.toString().padLeft(2, '0')}'),
      );

  /// Postgres `HH:mm:ss` → "١١:٣٠ م", or `--:--` when not logged.
  static String clock(String? value) {
    final t = Dates.parseTime(value);
    if (t == null) return TodayStrings.noTime;
    final dt = DateTime(2000, 1, 1, t.hour, t.minute);
    return _safe(() => DateFormat('h:mm a', 'ar').format(dt), () => value!.substring(0, 5));
  }

  static String _safe(String Function() format, String Function() fallback) {
    try {
      return format();
    } catch (_) {
      return fallback();
    }
  }
}
