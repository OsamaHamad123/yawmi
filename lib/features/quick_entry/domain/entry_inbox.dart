import 'package:equatable/equatable.dart';

import '../../../core/prayer/prayer_times_service.dart';
import 'quick_entry.dart';

/// Lines the on-device parser couldn't read, queued for Claude (AI track,
/// step 2). Claude reads them on the owner's plan (an hourly Claude Code
/// scheduled task), not through the paid API; the app then applies what
/// came back. Optional: only registered when the app talks to Supabase.
abstract interface class EntryInbox {
  /// Queues [text]. [duePrayer] / [dueDate] = the prayer whose time it was
  /// when typed ("صليت" alone means that one). False when it couldn't be
  /// sent (offline).
  Future<bool> send(String text, {required DateTime typedAt, Prayer? duePrayer, DateTime? dueDate});

  /// Lines Claude has read and the app hasn't applied yet.
  Future<List<InboxLine>> processed();

  Future<void> markApplied(Iterable<String> ids);
}

/// One processed line. Empty [entries] = nothing to log in it.
class InboxLine extends Equatable {
  const InboxLine({
    required this.id,
    required this.typedAt,
    required this.entries,
    this.duePrayer,
    this.dueDate,
  });

  final String id;

  /// Local wall-clock time of typing: "صحيت" with no time means then.
  final DateTime typedAt;
  final List<QuickEntry> entries;
  final Prayer? duePrayer;
  final DateTime? dueDate;

  @override
  List<Object?> get props => [id, typedAt, entries, duePrayer, dueDate];
}
