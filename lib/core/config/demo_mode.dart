/// Screenshot / demo build: `--dart-define=DEMO=true` (see docs/demo-mode.md).
///
/// The app then runs on realistic fake data in its own cache folder, never
/// talks to Supabase, and shows a small "تجريبي" badge, so README
/// screenshots can't leak real prayers, money or tasks. A compile-time
/// constant: a normal build tree-shakes the whole demo path away.
abstract final class DemoMode {
  static const enabled = bool.fromEnvironment('DEMO');
}
