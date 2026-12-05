-- APPLIED 2026-12-05 (Supabase MCP apply_migration). Before that, the app kept these rows on the device and
-- the SyncQueue parks every write to this table (each op is tagged
-- `requiresColumn`, and "table not found" PGRST205 / 42P01 counts as a
-- missing column). The next app start after applying replays them.
--
-- Why: the monthly review (redesign 02-features I4; context I1 "Weekly
-- Check-in", M1 metrics). On the last Friday of a month (or any time from
-- Week / Stats, for the current or the previous month) Osama rates each
-- ACTIVE life area 1..10 and writes two short lines. The month's numbers
-- (prayers on time, Fajr, Quran pages, gym, sleep vs target, money logging
-- days, spend, wins) are computed by the app from `days`, `expenses` and
-- `wins`; they are NOT stored here (they can always be recomputed from
-- those tables, so storing them would only let them drift).
--
-- Reading guide (for humans and the Friday Claude review):
--   * month       first day of the month (2027-01-01 = January 2027).
--   * ratings     jsonb object, areas.id -> integer 1..10, e.g.
--                 {"religion": 7, "health": 5, "money": 6}.
--                 Only areas active that month can appear. A missing key =
--                 not rated (NOT zero).
--   * best        «أهم حاجة نجحت»: the most important thing that worked.
--   * one_change  «تعديل واحد»: the ONE adjustment for next month.
--   Examples:
--     select month, ratings, best, one_change from monthly_reviews
--      order by month desc;
--     select month, (ratings->>'health')::int as health
--       from monthly_reviews order by month;
--     -- the month's numbers, recomputed the same way the app does:
--     select count(*) filter (where fajr) as fajr_days,
--            sum(quran_pages) as quran_pages,
--            count(*) filter (where gym) as gym_days
--       from days where date >= '2027-01-01' and date < '2027-02-01';
--
-- Why jsonb for the ratings instead of one column per area: the set of
-- active areas grows with the program phases; a jsonb object keyed by
-- areas.id stays one row per month and needs no migration when areas
-- change. Still plain SQL to read (above).
--
-- Access: own rows only (RLS on user_id), like every user table here.
-- Claude's Friday review uses the service role, which bypasses RLS.
-- Backward compatible: one new table, nothing existing is touched.

create table if not exists public.monthly_reviews (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  month date not null check (extract(day from month) = 1),
  ratings jsonb not null default '{}'::jsonb
    check (jsonb_typeof(ratings) = 'object'),
  best text check (best is null or char_length(best) <= 300),
  one_change text check (one_change is null or char_length(one_change) <= 300),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, month)
);

comment on table public.monthly_reviews is
  'Monthly review (I4): ratings = areas.id -> 1..10 for the areas active that month (missing key = not rated); best = what worked most; one_change = the one adjustment for next month. month = first day of the month.';

-- updated_at + delta-sync index (same as 20261206000200) ----------------------
drop trigger if exists monthly_reviews_touch on public.monthly_reviews;
create trigger monthly_reviews_touch before update on public.monthly_reviews
  for each row execute function public.touch_updated_at();

create index if not exists monthly_reviews_user_updated_idx
  on public.monthly_reviews (user_id, updated_at);

-- RLS: own rows only (same policy shape as init_schema) ------------------------
alter table public.monthly_reviews enable row level security;

drop policy if exists "own monthly reviews" on public.monthly_reviews;
create policy "own monthly reviews" on public.monthly_reviews
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- Verify after applying:
--   select relname, relrowsecurity from pg_class where relname = 'monthly_reviews';  -- true
--   select tgname from pg_trigger where tgrelid = 'public.monthly_reviews'::regclass;  -- monthly_reviews_touch
