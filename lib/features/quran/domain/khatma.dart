import 'dart:math' as math;

import '../../../core/utils/dates.dart';
import 'quran_progress.dart';

/// Khatma math (F5), pure so it is unit-tested without Flutter.
///
/// Position model: [QuranProgress.currentPage] is the page he is on now
/// (next to read). Pages read in this khatma = `currentPage - 1`, so
/// finishing page 604 wraps straight to page 1 of a new khatma.
abstract final class Khatma {
  /// Madani mushaf.
  static const pages = 604;

  /// Pace window: average over the last 14 days.
  static const paceWindowDays = 14;

  /// A fresh khatma starting on [today] at page [page].
  static QuranProgress start(String userId, DateTime today, {int page = 1}) => QuranProgress(
    userId: userId,
    khatmaStarted: Dates.dateOnly(today),
    currentPage: page.clamp(1, pages),
  );

  /// Pages read in the current khatma (0..603).
  static int readPages(QuranProgress p) => p.currentPage.clamp(1, pages) - 1;

  /// Pages left in the current khatma (1..604).
  static int remaining(QuranProgress p) => pages - readPages(p);

  /// 0..1 progress of the current khatma.
  static double fraction(QuranProgress p) => readPages(p) / pages;

  /// Whole percent, floored (it never says 100% before the wrap).
  static int percent(QuranProgress p) => (fraction(p) * 100).floor();

  /// Moves the position by [delta] pages (the Today stepper's change).
  ///
  /// Forward past page 604 starts a new khatma on [today] and counts the
  /// finished one. Backward (an undo / a −1) unwinds a wrap if there was
  /// one, and never goes before page 1 of the first khatma. On an unwind
  /// the start date of the khatma it returns to is not known any more, so
  /// [QuranProgress.khatmaStarted] stays as it was (only an undo right
  /// after finishing can hit this).
  static QuranProgress advance(QuranProgress p, int delta, DateTime today) {
    if (delta == 0) return p;
    var read = readPages(p) + delta;
    var done = p.khatmasDone;
    var started = p.khatmaStarted;
    while (read >= pages) {
      read -= pages;
      done++;
      started = Dates.dateOnly(today);
    }
    while (read < 0 && done > 0) {
      read += pages;
      done--;
    }
    return p.copyWith(
      currentPage: math.max(0, read) + 1,
      khatmasDone: done,
      khatmaStarted: started,
    );
  }

  /// "I'm at page X": sets the position, keeping the khatma and its count.
  static QuranProgress setPage(QuranProgress p, int page) =>
      p.copyWith(currentPage: page.clamp(1, pages));

  /// Average pages per day over the last [window] days ending [today].
  ///
  /// Days before the first day with any reading in the window don't count
  /// (a new user who read 10 pages today reads 10 a day, not 10/14), but
  /// empty days after it do. Null when nothing was read in the window.
  static double? pace(
    Map<DateTime, int> pagesByDay,
    DateTime today, {
    int window = paceWindowDays,
  }) {
    final end = Dates.dateOnly(today);
    final from = Dates.addDays(end, -(window - 1));
    DateTime? first;
    var total = 0;
    for (final e in pagesByDay.entries) {
      final d = Dates.dateOnly(e.key);
      if (e.value <= 0 || d.isBefore(from) || d.isAfter(end)) continue;
      total += e.value;
      if (first == null || d.isBefore(first)) first = d;
    }
    if (first == null || total == 0) return null;
    final days = Dates.daysBetween(first, end) + 1;
    return total / days;
  }

  /// The day he finishes the current khatma at [pace] pages/day, counting
  /// [today] as day 1 (`ceil(remaining / pace) - 1` days from today).
  /// Null without a pace.
  static DateTime? forecast(QuranProgress p, double? pace, DateTime today) {
    if (pace == null || pace <= 0) return null;
    final days = (remaining(p) / pace).ceil();
    return Dates.addDays(Dates.dateOnly(today), math.max(0, days - 1));
  }
}
