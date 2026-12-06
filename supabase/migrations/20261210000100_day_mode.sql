-- APPLIED 2026-12-06 (Supabase MCP apply_migration). Before it was, the app keeps `day_mode` on the device: the
-- column is sent in its own upsert tagged `requiresColumn`, and the
-- SyncQueue parks it (instead of dead-lettering it) while the server says
-- the column is unknown. Applying late loses nothing.
--
-- Why: UX audit wave B (docs/redesign/05-ux-audit.md), "Day mode". Some
-- days are not normal days, and the app should bend instead of nagging:
--   * light   a lighter day on purpose: Today halves the targets.
--   * travel  on the road: Today shows a short hint, targets stay.
--   * sick    ill: targets halved, streaks skip the day instead of
--             breaking, and the 21:30 "what is missing" nudge is skipped.
--   * off     a day off: streaks skip it and the 21:30 nudge is skipped.
--   * normal  the default (the app writes null for it).
--
-- Reading guide (for humans and the Friday Claude review):
--   * day_mode  text, null = a normal day. One of
--               'normal' | 'light' | 'travel' | 'sick' | 'off'.
--   Example: select date, day_mode, quran_pages, gym from days
--            where date >= current_date - 14 order by date;
--
-- Backward compatible and idempotent: a nullable column is a metadata-only
-- change (no table rewrite); old clients never send it and PostgREST
-- upserts only touch the columns in the payload.
-- RLS: `days` already has per-user policies on the whole row
-- (user_id = auth.uid()); the new column inherits them. No grants needed.
-- The updated_at touch trigger (20261206000200) covers it too.

alter table public.days
  add column if not exists day_mode text;

alter table public.days drop constraint if exists days_day_mode_valid;
alter table public.days
  add constraint days_day_mode_valid
  check (day_mode in ('normal', 'light', 'travel', 'sick', 'off'));

comment on column public.days.day_mode is
  'Kind of day: normal | light | travel | sick | off (null = normal). '
  'light/sick halve the targets; sick/off skip streaks and the 21:30 nudge.';
