/// When the app lock kicks in (A10): at a cold start, and when coming back
/// after [background] or more outside the app. A quick look at a message
/// and back doesn't ask again.
abstract final class AppLockPolicy {
  static const background = Duration(minutes: 5);

  static bool lockOnResume({
    required bool enabled,
    required DateTime? backgroundedAt,
    required DateTime now,
  }) =>
      enabled &&
      backgroundedAt != null &&
      now.difference(backgroundedAt) >= background;
}
