import 'package:equatable/equatable.dart';

import '../../../core/models/income.dart';
import 'money_calculator.dart';

/// The "places" an income is split into (roadmap 03, "الأماكن الأربعة").
/// Only bookkeeping: the app never moves money.
enum Envelope {
  /// ② savings + emergency.
  savings,

  /// Debt payoff (snowball), while there are debts.
  debt,

  /// ④ work envelope: tools (Claude, ...) + tax reserve.
  work,

  /// ① the income vault: whatever is left, paid out as the monthly salary.
  vault,
}

/// Percent per envelope; [Envelope.vault] is always the remainder.
class AllocationSettings extends Equatable {
  const AllocationSettings(this.percents);

  /// Roadmap 03: 15% savings and 10% debts "the same day, before any
  /// spending". Tools are a fixed amount there ($60 of the $2,000 example
  /// = 3%), approximated as 3% here; editable.
  static const defaults = AllocationSettings({
    Envelope.savings: 15,
    Envelope.debt: 10,
    Envelope.work: 3,
  });

  /// Whole percents of [Envelope.savings], [Envelope.debt],
  /// [Envelope.work]. Missing = 0.
  final Map<Envelope, int> percents;

  static const splittable = [Envelope.savings, Envelope.debt, Envelope.work];

  int percentOf(Envelope e) =>
      e == Envelope.vault ? 100 - assigned : (percents[e] ?? 0);

  int get assigned => splittable.fold(0, (s, e) => s + (percents[e] ?? 0));

  bool get isValid =>
      assigned <= 100 && splittable.every((e) => (percents[e] ?? 0) >= 0);

  /// Nothing to split: the sheet after saving income is skipped.
  bool get isOff => assigned == 0;

  Map<String, int> toJson() => {
    for (final e in splittable) e.name: percents[e] ?? 0,
  };

  factory AllocationSettings.fromJson(Map<String, dynamic> json) {
    final byName = Envelope.values.asNameMap();
    final s = AllocationSettings({
      for (final e in json.entries)
        if (byName[e.key] != null &&
            byName[e.key] != Envelope.vault &&
            e.value is num)
          byName[e.key]!: (e.value as num).round(),
    });
    return s.isValid ? s : defaults;
  }

  @override
  List<Object?> get props => [for (final e in splittable) percents[e] ?? 0];
}

/// Pure split math (J4).
abstract final class AllocationMath {
  /// Splits [amount] by [settings], rounded to cents. The vault gets the
  /// exact remainder, so the parts always add up to [amount]. Zero-percent
  /// envelopes are left out.
  static Map<Envelope, double> split(
    double amount,
    AllocationSettings settings,
  ) {
    double cents(double v) => (v * 100).roundToDouble() / 100;
    final parts = <Envelope, double>{};
    var used = 0.0;
    for (final e in AllocationSettings.splittable) {
      final p = settings.percentOf(e);
      if (p <= 0) continue;
      final v = cents(amount * p / 100);
      parts[e] = v;
      used += v;
    }
    final rest = cents(amount - used);
    if (rest > 0) parts[Envelope.vault] = rest;
    return parts;
  }

  /// The JSON stored in `income.allocation`.
  static Map<String, double> toJson(Map<Envelope, double> parts) => {
    for (final e in parts.entries) e.key.name: e.value,
  };

  static Map<Envelope, double> fromJson(Map<String, double>? json) {
    if (json == null) return const {};
    final byName = Envelope.values.asNameMap();
    return {
      for (final e in json.entries)
        if (byName[e.key] != null) byName[e.key]!: e.value,
    };
  }

  /// Envelope totals of the split incomes in [income] (already filtered to
  /// the month), per currency. Unsplit income is not counted anywhere.
  static Map<Envelope, CurrencyAmounts> totals(Iterable<Income> income) {
    final out = <Envelope, CurrencyAmounts>{};
    for (final i in income) {
      for (final p in fromJson(i.allocation).entries) {
        out[p.key] = (out[p.key] ?? const CurrencyAmounts()).add(
          p.value,
          i.currency,
        );
      }
    }
    return out;
  }

  /// How many of [income] were split / not.
  static int unsplit(Iterable<Income> income) =>
      income.where((i) => i.allocation == null).length;
}
