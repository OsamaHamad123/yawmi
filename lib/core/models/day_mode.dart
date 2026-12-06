/// What kind of day a date is (`days.day_mode`, migration 20261210000100).
///
/// Shared: Today scales its targets by it, Stats skips sick/off days in
/// streaks, and the 21:30 nudge stays quiet on them. Stored as its [name];
/// [normal] is stored as null (the column's "nothing special").
enum DayMode {
  normal,
  light,
  travel,
  sick,
  off;

  /// Null / unknown values (a newer app's mode) read as [normal].
  static DayMode parse(String? raw) => DayMode.values.asNameMap()[raw] ?? normal;

  /// The value written to `days.day_mode`.
  String? get stored => this == normal ? null : name;

  /// Light and sick days lower the targets: a light day is the plan's
  /// "minimum day" (`TodayTargets.minimum`), a sick day halves them.
  bool get scalesTargets => this == light || this == sick;

  /// Sick and off days neither count nor break a streak, and get no
  /// "what is missing" nudge.
  bool get pausesStreaks => this == sick || this == off;
}
