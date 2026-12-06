import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/models/money_enums.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../domain/entry_interpreter.dart';
import '../domain/quick_entry.dart';

/// Calls the `parse-entry` Edge Function (Claude) as the signed-in user.
/// The function only reads the line; saving stays on the app's normal path.
class SupabaseEntryInterpreter implements EntryInterpreter {
  SupabaseEntryInterpreter(this._client);

  final SupabaseClient _client;
  static const _function = 'parse-entry';

  @override
  Future<List<QuickEntry>?> interpret(String text, {required DateTime now}) async {
    try {
      final res = await _client.functions.invoke(
        _function,
        body: {'text': text, 'now': now.toIso8601String()},
      );
      return parse(res.data);
    } catch (e) {
      debugPrint('parse-entry failed: $e');
      return null;
    }
  }

  /// `{entries: [{kind, amount, currency, category, note, pages, time,
  /// prayers, late}]}` -> entries. Anything malformed is dropped, so a bad
  /// answer can only log less, never something wrong.
  @visibleForTesting
  static List<QuickEntry>? parse(Object? data) {
    if (data is! Map || data['entries'] is! List) return null;
    return [
      for (final e in data['entries'] as List)
        if (e is Map) ?_entry(e),
    ];
  }

  static QuickEntry? _entry(Map<dynamic, dynamic> e) => switch (e['kind']) {
    'expense' => switch (e['amount']) {
      final num a when a > 0 => ExpenseEntry(
        amount: a.toDouble(),
        currency: e['currency'] == 'USD' ? Currency.usd : Currency.egp,
        category: _byName(ExpenseCategory.values, e['category']) ?? ExpenseCategory.other,
        note: switch (e['note']) {
          final String n when n.trim().isNotEmpty => n.trim(),
          _ => null,
        },
      ),
      _ => null,
    },
    'quran' => switch (e['pages']) {
      final num p when p >= 1 && p <= 604 => QuranEntry(p.toInt()),
      _ => null,
    },
    'wake' => WakeEntry(_time(e['time'])),
    'sleep' => SleepEntry(_time(e['time'])),
    'gym' => const GymEntry(),
    'prayer' => PrayerEntry([
      if (e['prayers'] case final List<Object?> ps)
        for (final p in ps) ?_byName(Prayer.values, p),
    ], e['late'] == true),
    _ => null,
  };

  static T? _byName<T extends Enum>(List<T> values, Object? name) {
    for (final v in values) {
      if (v.name == name) return v;
    }
    return null;
  }

  /// "HH:MM" (24h) -> time; anything else -> null ("now").
  static EntryTime? _time(Object? raw) {
    if (raw is! String) return null;
    final m = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(raw.trim());
    if (m == null) return null;
    final h = int.parse(m[1]!);
    final min = int.parse(m[2]!);
    if (h > 23 || min > 59) return null;
    return EntryTime(h, min);
  }
}
