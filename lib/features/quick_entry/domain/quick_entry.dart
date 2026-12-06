import 'package:equatable/equatable.dart';

import '../../../core/models/money_enums.dart';
import '../../../core/prayer/prayer_times_service.dart';

/// What one typed line ("قهوة ٤٥", "٥ صفحات", "صحيت ٦") means. Produced by
/// `QuickEntryParser.parse`, saved by the quick-entry actions.
sealed class QuickEntry extends Equatable {
  const QuickEntry();
}

/// An expense on the live day. [note] keeps the words that were not a
/// known category (only when the category is "other").
final class ExpenseEntry extends QuickEntry {
  const ExpenseEntry({
    required this.amount,
    this.currency = Currency.egp,
    this.category = ExpenseCategory.other,
    this.note,
  });

  final double amount;
  final Currency currency;
  final ExpenseCategory category;
  final String? note;

  @override
  List<Object?> get props => [amount, currency, category, note];
}

/// "+N" Quran pages on the live day.
final class QuranEntry extends QuickEntry {
  const QuranEntry(this.pages);
  final int pages;

  @override
  List<Object?> get props => [pages];
}

/// A clock time typed in a line. Null on [WakeEntry] / [SleepEntry] = "now".
class EntryTime extends Equatable {
  const EntryTime(this.hour, this.minute);
  final int hour;
  final int minute;

  @override
  List<Object?> get props => [hour, minute];

  @override
  String toString() => '$hour:${minute.toString().padLeft(2, '0')}';
}

/// "صحيت ٦:٣٠"; [time] null = "صحيت" alone (now).
final class WakeEntry extends QuickEntry {
  const WakeEntry([this.time]);
  final EntryTime? time;

  @override
  List<Object?> get props => [time];
}

/// "نمت ١٢"; [time] null = "رايح أنام" (now).
final class SleepEntry extends QuickEntry {
  const SleepEntry([this.time]);
  final EntryTime? time;

  @override
  List<Object?> get props => [time];
}

/// "جيم".
final class GymEntry extends QuickEntry {
  const GymEntry();

  @override
  List<Object?> get props => const [];
}

/// "صليت العصر" (or several: "صليت الظهر والعصر"). Empty [prayers] = the
/// prayer due now. [late] = "متأخر" / "قضا" was said.
final class PrayerEntry extends QuickEntry {
  const PrayerEntry([this.prayers = const [], this.late = false]);
  final List<Prayer> prayers;
  final bool late;

  @override
  List<Object?> get props => [prayers, late];
}
