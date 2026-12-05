import 'digits.dart';

/// An Arabic countable noun with the forms a count needs.
///
/// Arabic picks the noun form from the number (CLDR plural rules for `ar`):
///
/// | n (and n % 100)        | form   | example        |
/// |------------------------|--------|----------------|
/// | 1                      | one    | صفحة وحدة      |
/// | 2                      | two    | صفحتين         |
/// | 0, n % 100 in 3..10    | few    | ٣ صفحات        |
/// | n % 100 in 11..99      | one    | ١١ صفحة        |
/// | 100, 101, 102, 200, …  | one    | ١٠٠ صفحة       |
///
/// The dialect is the app's (Levantine/Egyptian-friendly): "وحدة" / "واحد"
/// for one, the colloquial dual ("صفحتين", not "صفحتان").
class ArNoun {
  const ArNoun({
    required this.one,
    required this.two,
    required this.few,
    this.feminine = true,
  });

  /// Singular: "صفحة".
  final String one;

  /// Dual: "صفحتين".
  final String two;

  /// Plural used for 3..10: "صفحات".
  final String few;

  /// Picks "وحدة" vs "واحد" for [count] of 1.
  final bool feminine;

  /// The whole phrase: "صفحة وحدة", "صفحتين", "٣ صفحات", "١١ صفحة".
  String count(int n) => switch (n) {
    1 => '$one ${feminine ? 'وحدة' : 'واحد'}',
    2 => two,
    _ => '${arNum(n)} ${unit(n)}',
  };

  /// The word to put after a numeral shown separately (a big "٣" and a
  /// small "صفحات" under it). 1 and 2 use the singular / plural, because
  /// "٢ صفحتين" reads twice.
  String unit(int n) {
    final r = n.abs() % 100;
    if (n == 0 || n == 2 || (r >= 3 && r <= 10)) return few;
    return one;
  }
}

/// Nouns the app counts. Add new ones here so every screen agrees.
abstract final class ArNouns {
  static const page = ArNoun(one: 'صفحة', two: 'صفحتين', few: 'صفحات');
  static const session = ArNoun(one: 'جلسة', two: 'جلستين', few: 'جلسات');
  static const minute = ArNoun(one: 'دقيقة', two: 'دقيقتين', few: 'دقايق');
  static const hour = ArNoun(one: 'ساعة', two: 'ساعتين', few: 'ساعات');
  static const prayer = ArNoun(one: 'صلاة', two: 'صلاتين', few: 'صلوات');
  static const expense = ArNoun(
    one: 'مصروف',
    two: 'مصروفين',
    few: 'مصاريف',
    feminine: false,
  );
}
