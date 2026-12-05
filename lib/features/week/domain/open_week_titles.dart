/// Cross-feature contract: titles of the still-open roadmap items + free
/// tasks of the program week [date] falls in, read from cache (synchronous).
/// Implemented by the week feature; Today offers them as one-tap picks for
/// the day's main task (02-features B7). Check `sl.isRegistered`.
abstract interface class OpenWeekTitles {
  /// "Doing" items first, then open items, then open free tasks; at most
  /// [limit], no duplicates.
  List<String> openTitles(DateTime date, {int limit = 6});
}
