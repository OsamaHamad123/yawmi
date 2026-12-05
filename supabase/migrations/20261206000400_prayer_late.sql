-- APPLIED 2026-12-05 via Supabase MCP (checked in a rolled-back block: invalid names are rejected, existing rows got {}).
--
-- Why: v2 lets the user mark a prayed prayer as "late" (prayed after the
-- next prayer's adhan). Until now that mark lived only on the device
-- (settings key `today.late.<date>`), so it was lost on reinstall, never
-- reached a second device, and Claude's Friday review could not see it.
--
-- Design: ONE array column, `late_prayers text[]`, listing the prayers of
-- that day that were prayed late, e.g. '{fajr,isha}'.
--   * Readable in SQL by a human or an AI without a legend (a smallint
--     bitmask is not), and one column instead of five `*_late` booleans.
--   * The five booleans keep their exact meaning (prayed or not), so old
--     app versions, Stats and the Friday review keep working unchanged.
--   * Reading rule: a prayer is "late" only if its boolean is true AND its
--     name is in late_prayers. The app clears the name when a prayer is
--     unlogged; an older app version could leave a stale name behind, so
--     always combine it with the boolean. Queries:
--       on time: fajr and not ('fajr' = any(late_prayers))
--       late:    fajr and 'fajr' = any(late_prayers)
--
-- Backward compatible: NOT NULL with a constant default is a metadata-only
-- change (no table rewrite), and old clients that never send the column get
-- '{}' on insert and leave it untouched on update (PostgREST upserts only
-- the columns in the payload).
--
-- RLS: `days` already has per-user policies on the whole row
-- (user_id = auth.uid()); a new column inherits them. No grants needed.
--
-- The app sends late_prayers in its own upsert (never mixed with the other
-- columns) and parks it locally while this column is missing, so applying
-- this migration late loses nothing and never blocks other writes.
-- Independent of 20261206000200_sync_columns.sql (days already has
-- updated_at, and its touch trigger covers this column too).

alter table public.days
  add column if not exists late_prayers text[] not null default '{}';

alter table public.days drop constraint if exists days_late_prayers_valid;
alter table public.days
  add constraint days_late_prayers_valid
  check (late_prayers <@ array['fajr','dhuhr','asr','maghrib','isha']::text[]);

comment on column public.days.late_prayers is
  'Prayers of this day prayed late (after the next prayer''s adhan), e.g. {fajr,isha}. '
  'Only meaningful when the matching boolean (fajr, dhuhr, ...) is true.';
