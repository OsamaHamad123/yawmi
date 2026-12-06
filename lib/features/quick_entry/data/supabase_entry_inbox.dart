import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/utils/dates.dart';
import '../domain/entry_inbox.dart';
import 'entry_json.dart';

/// `entry_inbox` table (RLS: own rows only).
class SupabaseEntryInbox implements EntryInbox {
  SupabaseEntryInbox(this._client);

  final SupabaseClient _client;
  static const _table = 'entry_inbox';

  @override
  Future<bool> send(
    String text, {
    required DateTime typedAt,
    Prayer? duePrayer,
    DateTime? dueDate,
  }) async {
    try {
      await _client.from(_table).insert(row(text, typedAt, duePrayer, dueDate));
      return true;
    } catch (e) {
      debugPrint('entry_inbox send failed: $e');
      return false;
    }
  }

  @override
  Future<List<InboxLine>> processed() async {
    final rows = await _client
        .from(_table)
        .select('id, typed_at, due_prayer, due_date, entries')
        .neq('status', 'pending')
        .isFilter('applied_at', null)
        .order('created_at');
    return [for (final r in rows) ?line(r)];
  }

  @override
  Future<void> markApplied(Iterable<String> ids) async {
    if (ids.isEmpty) return;
    await _client
        .from(_table)
        .update({'applied_at': DateTime.now().toUtc().toIso8601String()})
        .inFilter('id', ids.toList());
  }

  /// typed_at is a local wall-clock `timestamp` (no zone), like the app's
  /// date keys: never converted to UTC.
  @visibleForTesting
  static Map<String, Object?> row(
    String text,
    DateTime typedAt,
    Prayer? duePrayer,
    DateTime? dueDate,
  ) => {
    'text': text.trim(),
    'typed_at': DateTime(
      typedAt.year,
      typedAt.month,
      typedAt.day,
      typedAt.hour,
      typedAt.minute,
      typedAt.second,
    ).toIso8601String(),
    'due_prayer': duePrayer?.name,
    'due_date': dueDate == null ? null : Dates.key(dueDate),
  };

  @visibleForTesting
  static InboxLine? line(Map<String, dynamic> r) {
    final typedAt = DateTime.tryParse('${r['typed_at']}');
    if (r['id'] is! String || typedAt == null) return null;
    return InboxLine(
      id: r['id'] as String,
      typedAt: typedAt,
      entries: EntryJson.parse(r['entries']) ?? const [],
      duePrayer: Prayer.values.where((p) => p.name == r['due_prayer']).firstOrNull,
      dueDate: r['due_date'] == null ? null : DateTime.tryParse('${r['due_date']}'),
    );
  }
}
