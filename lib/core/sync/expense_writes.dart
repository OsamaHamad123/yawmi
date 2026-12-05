import '../models/expense.dart';
import 'sync_queue.dart';

/// Queues the server write of [expense] (the cache is the caller's job).
/// Used by every feature that writes expenses (Today, Money).
///
/// Why two ops: `is_work` arrives with migration 20261207000300. An upsert
/// that mentions an unknown column fails as a whole (PGRST204 → dead
/// letter), so the main op never carries it. The flag goes in a second,
/// full-row upsert tagged `requiresColumn`, which the queue parks until the
/// column exists. It is only sent when it matters: the expense is a work
/// expense, or it was one before ([wasWork]: an edit back to personal).
/// Personal expenses get the column default (false) on the server.
Future<void> enqueueExpenseUpsert(
  SyncQueue sync,
  Expense expense, {
  bool wasWork = false,
}) async {
  await sync.upsert(_table, expense.toServerRow(), onConflict: 'id');
  if (expense.isWork || wasWork) {
    await sync.upsert(
      _table,
      expense.toJson(),
      onConflict: 'id',
      requiresColumn: Expense.workColumn,
    );
  }
}

const _table = 'expenses';
