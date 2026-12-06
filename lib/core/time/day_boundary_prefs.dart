import '../storage/local_store.dart';
import 'local_date.dart';

/// The user's day-boundary hour (03:00 to 06:00): before it, "now" still
/// belongs to yesterday (going to bed at 02:00 is part of last night).
///
/// Device-only (LocalStore `settings` box), like the other phone settings.
/// Pure date code reads the process-wide [LocalDate.boundaryHour], so every
/// isolate calls [apply] right after opening the store (main and
/// `BackgroundStore.run`).
abstract final class DayBoundaryPrefs {
  static const key = 'day.boundary_hour';

  /// Saved hour, or 05:00 when never set (clamped to the allowed range).
  static int read(LocalStore store) => (store.getInt(key) ?? LocalDate.defaultBoundaryHour).clamp(
    LocalDate.minBoundaryHour,
    LocalDate.maxBoundaryHour,
  );

  /// Makes the saved hour the one in effect for this isolate.
  static void apply(LocalStore store) => LocalDate.boundaryHour = read(store);

  /// Saves [hour] and applies it at once.
  static Future<void> save(LocalStore store, int hour) async {
    LocalDate.boundaryHour = hour;
    await store.setInt(key, LocalDate.boundaryHour);
  }
}
