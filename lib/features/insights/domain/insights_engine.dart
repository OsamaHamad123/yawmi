import 'package:equatable/equatable.dart';

import '../../../core/l10n/insights_strings.dart';
import '../../../core/models/day_log.dart';
import '../../../core/models/expense.dart';
import '../../../core/models/money_enums.dart';
import '../../../core/utils/dates.dart';
import '../../stats/domain/sleep_target.dart';

enum InsightKind { sleepFajr, fajrTrend, quranPace, eatingOut, gymTarget, quranStreak }

/// up = better than before (shown with success), down = lower (shown
/// muted, never red: no self-flagellation), neutral = a plain fact.
enum InsightTone { up, down, neutral }

class Insight extends Equatable {
  const Insight(this.kind, this.text, this.tone);

  final InsightKind kind;
  final String text;
  final InsightTone tone;

  @override
  List<Object?> get props => [kind, text, tone];
}

/// I5: turns the cached logs into at most [maxInsights] short Arabic
/// sentences. Pure (no clock, no IO): every rule is unit-tested.
///
/// Windows: "last week" = the 7 days ending YESTERDAY (today is not over,
/// counting it would make every comparison look worse in the morning);
/// "the week before" = the 7 days before that. A rule only speaks when its
/// data supports it: each window needs [minLoggedDays] logged days, and a
/// change must be big enough to not be noise. Otherwise it stays silent;
/// with nothing to say the card shows "log a few more days".
abstract final class InsightsEngine {
  static const maxInsights = 3;

  /// Of 7 days, per window.
  static const minLoggedDays = 4;

  /// Sleep → Fajr: on-target nights (with the next day logged) needed.
  static const minTargetNights = 4;

  /// Fajr: change in days (of 7) that counts.
  static const minFajrChange = 2;

  /// Quran: pages change that counts, and at least this share of before.
  static const minQuranChange = 3;
  static const minQuranShare = 0.2;

  /// Eating out: days with any expense per window, a base worth comparing
  /// (EGP), and the change that counts.
  static const minMoneyDays = 3;
  static const minFoodBase = 50.0;
  static const minFoodShare = 0.2;

  static const minStreak = 3;

  static List<Insight> compute({
    required Iterable<DayLog> days,
    required DateTime today,
    Iterable<Expense> expenses = const [],
    PersonalTargets targets = const PersonalTargets(),
    double? rate,
  }) {
    final t = Dates.dateOnly(today);
    final byKey = {for (final d in days) Dates.key(d.date): d};
    DayLog? on(DateTime d) => byKey[Dates.key(d)];
    // Index 0 = yesterday, 13 = 14 days ago.
    final recent = [for (var i = 1; i <= 7; i++) Dates.addDays(t, -i)];
    final before = [for (var i = 8; i <= 14; i++) Dates.addDays(t, -i)];
    int logged(List<DateTime> w) => w.where((d) => !(on(d)?.isUntouched ?? true)).length;
    final comparable = logged(recent) >= minLoggedDays && logged(before) >= minLoggedDays;

    final out = <Insight>[
      ?_sleepFajr(on, t, targets.sleep),
      if (comparable) ?_fajrTrend(on, recent, before),
      if (comparable) ?_quranPace(on, recent, before),
      ?_eatingOut(expenses, recent, before, rate),
      ?_gym(on, t, targets.gymDaysPerWeek),
      ?_quranStreak(on, t),
    ];
    return out.take(maxInsights).toList();
  }

  /// Nights of the last 14 that were on target, and Fajr the morning after.
  /// `sleep_at` belongs to the logical day, so the night of day d is
  /// followed by the Fajr of day d+1. Only said when it is mostly true:
  /// it's encouragement, not a statistic about bad nights.
  static Insight? _sleepFajr(DayLog? Function(DateTime) on, DateTime t, SleepTarget target) {
    var nights = 0, fajr = 0;
    for (var i = 1; i <= 14; i++) {
      final morning = Dates.addDays(t, -i + 1);
      final night = on(Dates.addDays(morning, -1));
      final next = on(morning);
      if (night == null || next == null || next.isUntouched) continue;
      if (target.onTarget(night.sleepAt) != true) continue;
      // Today's Fajr may simply not be logged yet: only count it if done.
      if (i == 1 && !next.fajr) continue;
      nights++;
      if (next.fajr) fajr++;
    }
    if (nights < minTargetNights || fajr * 2 < nights) return null;
    return Insight(InsightKind.sleepFajr, InsightsStrings.sleepFajr(fajr, nights), InsightTone.up);
  }

  static Insight? _fajrTrend(
    DayLog? Function(DateTime) on,
    List<DateTime> recent,
    List<DateTime> before,
  ) {
    int count(List<DateTime> w) => w.where((d) => on(d)?.fajr ?? false).length;
    final now = count(recent), was = count(before);
    if ((now - was).abs() < minFajrChange) return null;
    return now > was
        ? Insight(InsightKind.fajrTrend, InsightsStrings.fajrUp(now), InsightTone.up)
        : Insight(InsightKind.fajrTrend, InsightsStrings.fajrDown(now, was), InsightTone.down);
  }

  static Insight? _quranPace(
    DayLog? Function(DateTime) on,
    List<DateTime> recent,
    List<DateTime> before,
  ) {
    int pages(List<DateTime> w) => w.fold(0, (s, d) => s + (on(d)?.quranPages ?? 0));
    final now = pages(recent), was = pages(before);
    final diff = now - was;
    if (diff.abs() < minQuranChange || diff.abs() < was * minQuranShare) return null;
    return diff > 0
        ? Insight(InsightKind.quranPace, InsightsStrings.quranUp(now, diff), InsightTone.up)
        : Insight(InsightKind.quranPace, InsightsStrings.quranDown(now, was), InsightTone.down);
  }

  /// "Eating out" = the food category (as the Money tab's G4 line), work
  /// expenses left out. Without a rate, USD food spend makes the
  /// comparison dishonest, so the rule stays silent.
  static Insight? _eatingOut(
    Iterable<Expense> expenses,
    List<DateTime> recent,
    List<DateTime> before,
    double? rate,
  ) {
    final recentKeys = {for (final d in recent) Dates.key(d)};
    final beforeKeys = {for (final d in before) Dates.key(d)};
    final recentDays = <String>{}, beforeDays = <String>{};
    var now = 0.0, was = 0.0;
    for (final e in expenses) {
      final k = Dates.key(e.date);
      final inRecent = recentKeys.contains(k), inBefore = beforeKeys.contains(k);
      if (!inRecent && !inBefore) continue;
      (inRecent ? recentDays : beforeDays).add(k);
      if (e.isWork || e.category != ExpenseCategory.food) continue;
      final double egp;
      if (e.currency == Currency.egp) {
        egp = e.amount;
      } else if (rate != null) {
        egp = e.amount * rate;
      } else {
        return null;
      }
      if (inRecent) {
        now += egp;
      } else {
        was += egp;
      }
    }
    if (recentDays.length < minMoneyDays || beforeDays.length < minMoneyDays) return null;
    if (was < minFoodBase) return null;
    final share = (now - was) / was;
    if (share.abs() < minFoodShare) return null;
    final pct = (share.abs() * 100).round();
    return share > 0
        ? Insight(InsightKind.eatingOut, InsightsStrings.eatingOutUp(pct), InsightTone.neutral)
        : Insight(InsightKind.eatingOut, InsightsStrings.eatingOutDown(pct), InsightTone.up);
  }

  /// This calendar week (Sunday start). Silent early in the week (no
  /// nagging on Sunday), and when the target can't be reached anymore
  /// (pointing at that helps nobody).
  static Insight? _gym(DayLog? Function(DateTime) on, DateTime t, int target) {
    if (target <= 0) return null;
    final sunday = Dates.addDays(t, -(t.weekday % 7));
    final elapsed = t.weekday % 7 + 1; // Sunday = 1 .. Saturday = 7
    var done = 0, logged = 0;
    for (var i = 0; i < elapsed; i++) {
      final d = on(Dates.addDays(sunday, i));
      if (d == null || d.isUntouched) continue;
      logged++;
      if (d.gym) done++;
    }
    if (done >= target) {
      return Insight(InsightKind.gymTarget, InsightsStrings.gymDone(done, target), InsightTone.up);
    }
    // From Tuesday, with a few logged days, and only while still reachable.
    final daysLeft = 7 - elapsed + 1; // today included
    final left = target - done;
    if (elapsed < 3 || logged < 2 || left > daysLeft) return null;
    return Insight(
      InsightKind.gymTarget,
      InsightsStrings.gymLeft(left, daysLeft),
      InsightTone.neutral,
    );
  }

  static Insight? _quranStreak(DayLog? Function(DateTime) on, DateTime t) {
    bool read(DateTime d) => (on(d)?.quranPages ?? 0) > 0;
    // Today not read yet doesn't break the streak (the day isn't over).
    var d = read(t) ? t : Dates.addDays(t, -1);
    var n = 0;
    while (read(d)) {
      n++;
      d = Dates.addDays(d, -1);
    }
    if (n < minStreak) return null;
    return Insight(InsightKind.quranStreak, InsightsStrings.quranStreak(n), InsightTone.up);
  }
}
