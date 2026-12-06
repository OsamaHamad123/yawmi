import 'quick_entry.dart';

/// Reads a typed line the on-device parser could not (AI track, step 2):
/// "صرفت ١٢٠ على غدا وقرأت ٣ صفحات" -> an expense and a Quran entry.
///
/// Optional: only registered when the app talks to Supabase (not in demo
/// mode). Returns an empty list when the line is nothing to log, null when
/// the call failed.
abstract interface class EntryInterpreter {
  Future<List<QuickEntry>?> interpret(String text, {required DateTime now});
}
