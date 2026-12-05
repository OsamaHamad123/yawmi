import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/plural.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/models/money_enums.dart';
import '../../../../core/prayer/prayer_times_service.dart';
import '../../../../core/utils/dates.dart';
import '../../domain/prayer_status.dart';

/// Labels, icons + Arabic date/time formatting for the Today widgets.
abstract final class TodayFormat {
  static String prayer(Prayer p) => switch (p) {
    Prayer.fajr => TodayStrings.fajr,
    Prayer.dhuhr => TodayStrings.dhuhr,
    Prayer.asr => TodayStrings.asr,
    Prayer.maghrib => TodayStrings.maghrib,
    Prayer.isha => TodayStrings.isha,
  };

  static DsPrayerState prayerState(PrayerStatus s) => switch (s) {
    PrayerStatus.upcoming => DsPrayerState.upcoming,
    PrayerStatus.due => DsPrayerState.next,
    PrayerStatus.missed => DsPrayerState.missed,
    PrayerStatus.doneOnTime => DsPrayerState.doneOnTime,
    PrayerStatus.doneLate => DsPrayerState.doneLate,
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

  static IconData categoryIcon(ExpenseCategory c) => switch (c) {
    ExpenseCategory.food => DsIcons.forkKnife,
    ExpenseCategory.coffee => DsIcons.coffee,
    ExpenseCategory.transport => DsIcons.bus,
    ExpenseCategory.subs => DsIcons.repeat,
    ExpenseCategory.wife => DsIcons.heart,
    ExpenseCategory.clothes => DsIcons.tShirt,
    ExpenseCategory.outing => DsIcons.confetti,
    ExpenseCategory.tools => DsIcons.wrench,
    ExpenseCategory.other => DsIcons.dotsThree,
  };

  static String money(double amount, Currency c) =>
      TodayStrings.money(amount, usd: c == Currency.usd);

  /// "١٢٠ ج.م · $٥" — one figure per currency, EGP first.
  static String totals(Map<Currency, double> totals) {
    final parts = [
      for (final c in [Currency.egp, Currency.usd])
        if ((totals[c] ?? 0) > 0) money(totals[c]!, c),
    ];
    return parts.isEmpty ? money(0, Currency.egp) : parts.join(' · ');
  }

  /// "السبت ٥ ديسمبر". The `ar` date symbols are loaded by
  /// flutter_localizations; the fallback only matters in bare unit tests.
  static String longDate(DateTime d) =>
      _safe(() => DateFormat('EEEE d MMMM', 'ar').format(d), () => arNum(Dates.key(d)));

  /// "الجمعة ٤ ديسمبر" for the past-day banner (same format, kept apart so
  /// the copy can change independently).
  static String pastDay(DateTime d) => longDate(d);

  /// Prayer time, e.g. "٤:٥٢" (no ص/م: the prayer name says it).
  static String shortTime(DateTime t) =>
      arNum('${t.hour % 12 == 0 ? 12 : t.hour % 12}:${t.minute.toString().padLeft(2, '0')}');

  /// "٥ و ٤ دقايق الصبح" style reading for TalkBack.
  static String spokenTime(DateTime t) {
    final h = t.hour % 12 == 0 ? 12 : t.hour % 12;
    final part = t.hour < 12 ? 'الصبح' : (t.hour < 17 ? 'الضهر' : 'المسا');
    final m = t.minute == 0 ? '' : ' و ${arNum(t.minute)} ${ArNouns.minute.unit(t.minute)}';
    return '${arNum(h)}$m $part';
  }

  /// Postgres `HH:mm:ss` → "٦:٤٠", or null when not logged.
  static String? clock(String? value) {
    final t = Dates.parseTime(value);
    if (t == null) return null;
    return shortTime(DateTime(2000, 1, 1, t.hour, t.minute));
  }

  static String _safe(String Function() format, String Function() fallback) {
    try {
      return format();
    } catch (_) {
      return fallback();
    }
  }
}
