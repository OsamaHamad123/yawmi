import 'package:equatable/equatable.dart';

import '../../../core/models/expense.dart';
import '../../../core/models/money_enums.dart';

/// One "usual" expense: the same amount + currency + category, logged
/// again and again (coffee 45, the bus 20).
class ExpenseUsual extends Equatable {
  const ExpenseUsual({required this.amount, required this.currency, required this.category});

  final double amount;
  final Currency currency;
  final ExpenseCategory category;

  @override
  List<Object?> get props => [amount, currency, category];
}

/// Device-only category tweaks: a custom label, or hidden from the sheet.
/// The enum ids (and the `expenses.category` column) never change.
class CategoryPrefs extends Equatable {
  const CategoryPrefs({this.labels = const {}, this.hidden = const {}});

  static const none = CategoryPrefs();

  /// The catch-all can't be hidden: there must always be somewhere to put
  /// an expense.
  static const alwaysVisible = ExpenseCategory.other;
  static const maxLabelLength = 20;

  final Map<ExpenseCategory, String> labels;
  final Set<ExpenseCategory> hidden;

  /// The custom label of [c], or null for the default one.
  String? labelOf(ExpenseCategory c) => labels[c];

  bool isHidden(ExpenseCategory c) => c != alwaysVisible && hidden.contains(c);

  /// [label] blank = back to the default.
  CategoryPrefs rename(ExpenseCategory c, String label) {
    final clean = label.trim();
    final short = clean.length > maxLabelLength ? clean.substring(0, maxLabelLength) : clean;
    return CategoryPrefs(
      labels: {
        for (final e in labels.entries)
          if (e.key != c) e.key: e.value,
        if (short.isNotEmpty) c: short,
      },
      hidden: hidden,
    );
  }

  CategoryPrefs setHidden(ExpenseCategory c, {required bool hide}) {
    if (c == alwaysVisible) return this;
    return CategoryPrefs(labels: labels, hidden: hide ? {...hidden, c} : ({...hidden}..remove(c)));
  }

  Map<String, Object?> toJson() => {
    'labels': {for (final e in labels.entries) e.key.name: e.value},
    'hidden': [
      for (final c in ExpenseCategory.values)
        if (hidden.contains(c)) c.name,
    ],
  };

  /// Unknown names and malformed values are dropped.
  factory CategoryPrefs.fromJson(Map<String, dynamic>? json) {
    if (json == null) return none;
    final byName = ExpenseCategory.values.asNameMap();
    final labels = json['labels'];
    final hidden = json['hidden'];
    return CategoryPrefs(
      labels: {
        if (labels is Map)
          for (final e in labels.entries)
            if (byName[e.key] != null && e.value is String && (e.value as String).isNotEmpty)
              byName[e.key]!: e.value as String,
      },
      hidden: {
        if (hidden is List)
          for (final n in hidden)
            if (byName[n] case final c? when c != alwaysVisible) c,
      },
    );
  }

  @override
  List<Object?> get props => [labels, hidden];
}

/// Pure rules behind the smarter expense sheet (UX audit wave B).
abstract final class ExpenseHabits {
  /// How far back the habits look.
  static const lookbackDays = 30;

  /// "Similar time of day": within this many hours of now (either way).
  static const hoursAround = 3;

  /// A pair needs this many uses before it is offered as "usual".
  static const minUses = 2;

  static const maxUsuals = 3;

  /// The [maxUsuals] most frequent amount + category pairs logged within
  /// [hoursAround] of [now]'s time of day, most used first (ties: the most
  /// recent first). Work expenses and hidden categories are left out.
  static List<ExpenseUsual> usuals(
    Iterable<Expense> recent,
    DateTime now, {
    CategoryPrefs prefs = CategoryPrefs.none,
  }) {
    final counts = <ExpenseUsual, int>{};
    final last = <ExpenseUsual, DateTime>{};
    for (final e in recent) {
      if (e.isWork || prefs.isHidden(e.category)) continue;
      final at = e.createdAt.toLocal();
      if (!_near(at, now)) continue;
      final key = ExpenseUsual(amount: e.amount, currency: e.currency, category: e.category);
      counts[key] = (counts[key] ?? 0) + 1;
      final seen = last[key];
      if (seen == null || at.isAfter(seen)) last[key] = at;
    }
    final keys = counts.keys.where((k) => counts[k]! >= minUses).toList()
      ..sort((a, b) {
        final byCount = counts[b]!.compareTo(counts[a]!);
        return byCount != 0 ? byCount : last[b]!.compareTo(last[a]!);
      });
    return keys.take(maxUsuals).toList();
  }

  /// Visible categories, most used in [recent] first; unused ones keep
  /// the enum order, and "other" always comes last.
  static List<ExpenseCategory> byUse(
    Iterable<Expense> recent, {
    CategoryPrefs prefs = CategoryPrefs.none,
  }) {
    final uses = <ExpenseCategory, int>{};
    for (final e in recent) {
      uses[e.category] = (uses[e.category] ?? 0) + 1;
    }
    final visible = ExpenseCategory.values
        .where((c) => c != CategoryPrefs.alwaysVisible && !prefs.isHidden(c))
        .toList();
    // List.sort isn't stable: break ties by the enum index.
    visible.sort((a, b) {
      final byUses = (uses[b] ?? 0).compareTo(uses[a] ?? 0);
      return byUses != 0 ? byUses : a.index.compareTo(b.index);
    });
    return [...visible, CategoryPrefs.alwaysVisible];
  }

  /// Clock distance (wrapping at midnight) of [at] and [now] ≤ [hoursAround].
  static bool _near(DateTime at, DateTime now) {
    final a = at.hour * 60 + at.minute;
    final b = now.hour * 60 + now.minute;
    final d = (a - b).abs();
    return (d < 720 ? d : 1440 - d) <= hoursAround * 60;
  }
}
