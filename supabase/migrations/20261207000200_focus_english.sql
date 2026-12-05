-- NOT APPLIED YET. Apply with the Supabase MCP `apply_migration`, or paste
-- into the SQL editor. Verify afterwards:
--   select column_name, data_type, column_default
--   from information_schema.columns
--   where table_schema = 'public' and table_name = 'days' and column_name = 'english_checks';
--
-- Why (feature K2, "English daily check"): the English plan
-- (roadmap 06, daily routine) is a list of blocks you either did or not
-- (shadowing, Claude roleplay, writing), not a number of minutes. Today now
-- shows 3 yes/no checks instead of the minutes stepper.
--
-- Design: ONE array column, `english_checks text[]`, listing the blocks done
-- that day, e.g. '{shadowing,roleplay}' (same shape as `late_prayers`):
-- readable in SQL by a human or Claude's Friday review without a legend.
-- No CHECK constraint on the values on purpose: the plan may add a block
-- later (e.g. pronunciation in week 7) and that should not need a migration.
-- Known values today: shadowing, roleplay, writing.
--
-- `english_minutes` stays untouched (column and data) so history, Stats and
-- the CSV export keep working; the app just stops writing it.
--
-- Backward compatible: NOT NULL with a constant default is metadata-only
-- (no table rewrite); old clients never send it and get '{}'. RLS on `days`
-- is per row (user_id = auth.uid()), so the new column inherits it.
--
-- The app sends english_checks in its own upsert tagged `requiresColumn`
-- and parks it locally while this column is missing (see SyncQueue), so
-- applying this late loses nothing and never blocks other writes.
--
-- Focus timer (E1) needs no schema change: it increments the existing
-- `days.focus_sessions`.

alter table public.days
  add column if not exists english_checks text[] not null default '{}';

comment on column public.days.english_checks is
  'English daily practice blocks done that day (roadmap 06), e.g. {shadowing,roleplay,writing}. '
  'Replaces english_minutes for new data; english_minutes is kept for history.';
