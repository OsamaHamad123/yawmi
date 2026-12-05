/// How long a focus session is, and how many a day, per program week.
///
/// Source: the discipline plan (roadmap 04), "بروتوكول جلسة التركيز (50/10)"
/// → التدرج, refined by its week-by-week table:
///
/// | week | session        | per day                       |
/// |------|----------------|-------------------------------|
/// | 1    | 25 min         | 1                             |
/// | 2    | 30 min         | 1                             |
/// | 3    | 30 min         | 2                             |
/// | 4    | 40 min         | 2                             |
/// | 5    | 50 min (50/10) | 2                             |
/// | 6–7  | 50 min         | 3                             |
/// | 8+   | 50 min         | 4 (the 4th is 45; we keep 50) |
///
/// Ramadan (weeks ~10–12) keeps 50 min × 3, but its exact dates move every
/// year, so it is not hard-coded: the duration stays editable anyway.
abstract final class FocusRamp {
  /// The plan's break between sessions (the "10" of 50/10).
  static const breakMinutes = 10;

  /// Bounds of the editable duration (and its step).
  static const minMinutes = 5;
  static const maxMinutes = 120;
  static const stepMinutes = 5;

  /// Session length for program [week] (weeks < 1 = the program's preview,
  /// treated as week 1).
  static int minutesForWeek(int week) => switch (week) {
    <= 1 => 25,
    2 || 3 => 30,
    4 => 40,
    _ => 50,
  };

  /// Target sessions per day for program [week].
  static int sessionsPerDay(int week) => switch (week) {
    <= 2 => 1,
    <= 5 => 2,
    <= 7 => 3,
    _ => 4,
  };

  /// Clamped to [minMinutes]..[maxMinutes].
  static int clampMinutes(int minutes) => minutes.clamp(minMinutes, maxMinutes);
}
