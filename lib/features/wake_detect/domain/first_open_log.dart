/// Remembers the first time the app was opened each day at or after Fajr:
/// the "detect, then confirm" guess for the wake-up time. Device-only
/// (never synced: it is a guess, not a log).
abstract interface class FirstOpenLog {
  /// The first open of [now]'s calendar day at or after [fajr]. When none
  /// is stored yet and the app is in the foreground, [now] is recorded and
  /// returned. Null before Fajr.
  DateTime? firstOpenAfter(DateTime now, DateTime fajr);
}

/// Pure rule behind [FirstOpenLog], kept apart so it is easy to test.
abstract final class FirstOpenRule {
  /// What to answer given the [stored] value; `record` = store [now].
  static ({DateTime? answer, bool record}) decide({
    required DateTime? stored,
    required DateTime now,
    required DateTime fajr,
    required bool foreground,
  }) {
    if (now.isBefore(fajr)) return (answer: null, record: false);
    final sameDay =
        stored != null &&
        stored.year == now.year &&
        stored.month == now.month &&
        stored.day == now.day &&
        !stored.isBefore(fajr);
    if (sameDay) return (answer: stored, record: false);
    if (!foreground) return (answer: null, record: false);
    return (answer: now, record: true);
  }
}
