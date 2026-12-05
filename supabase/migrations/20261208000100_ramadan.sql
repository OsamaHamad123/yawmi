-- APPLIED 2026-12-05 (Supabase MCP apply_migration). Until it is, the app keeps `tarawih` on the device: the
-- column is sent in its own upsert tagged `requiresColumn`, and the
-- SyncQueue parks it (instead of dead-lettering it) while the server says
-- the column is unknown. Applying late loses nothing.
--
-- Why: v2.1 Ramadan mode (02-features F4). Ramadan 1448 is expected around
-- 2027-02-08, i.e. program weeks 10-12. The religion plan (roadmaps/01)
-- asks for tarawih "most nights", so while Ramadan mode is on, Today shows
-- a yes/no tarawih item next to suhoor (Fajr) and iftar (Maghrib) times.
-- Everything else of Ramadan mode (Hijri date offset, auto/on/off, suhoor
-- reminder, higher Quran target) is a device-only setting: no schema.
--
-- Reading guide (for humans and the Friday Claude review):
--   * tarawih  boolean, true = tarawih prayed on the night of that date
--              (the night after that day's iftar). False outside Ramadan.
--   Example: select date, tarawih, quran_pages from days
--            where date >= current_date - 7 order by date;
--
-- Backward compatible and idempotent: a constant-default column is a
-- metadata-only change (no table rewrite); old clients never send it and
-- PostgREST upserts only touch the columns in the payload.
-- RLS: `days` already has per-user policies on the whole row
-- (user_id = auth.uid()); the new column inherits them. No grants needed.
-- The updated_at touch trigger (20261206000200) covers it too.

alter table public.days
  add column if not exists tarawih boolean not null default false;

comment on column public.days.tarawih is
  'Tarawih prayed on the night of this date (Ramadan mode). False outside Ramadan.';
