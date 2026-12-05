/// Compile-time configuration injected with
/// `--dart-define-from-file=env/dev.json`.
///
/// Why compile-time and not a bundled .env asset? Assets ship inside the APK
/// as plain files and are trivially readable; dart-defines are at least not a
/// separate file, and they keep the values out of git (env/dev.json is
/// gitignored). The publishable key is safe for clients anyway (RLS protects
/// data), this is about hygiene.
abstract final class Env {
  static const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const supabaseKey = String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');

  static bool get isConfigured =>
      supabaseUrl.isNotEmpty && supabaseKey.isNotEmpty;
}
