-- APPLIED 2026-12-05 (Supabase MCP apply_migration). Before that, the app kept these rows on the device
-- and the SyncQueue parks every write to these three tables (each op is
-- tagged `requiresColumn`, and "table not found" PGRST205 / 42P01 counts as
-- a missing column). The next app start after applying replays them.
--
-- Why: the Friday check-in grows three optional parts (redesign
-- 02-features K1, K5, G3; context I1 "Weekly Check-in"):
--   K1  area_counters   3-5 weekly numbers per ACTIVE area (offers sent,
--                       replies, calls, money collected / connection
--                       requests, conversations / tech hours / videos
--                       published...) + one line "what worked".
--   K5  wins            3 wins per week (the personality plan asks for
--                       "3 wins every Friday"), plus an archive screen.
--   G3  body_checkins   once a month: weight, waist, energy 1..10. All
--                       optional. Asked on the FIRST Friday of a month.
--
-- Reading guide (for humans and the Friday Claude review):
--   * week_start   the Sunday of the program week (same key as
--                  weekly_reviews.week_start and tasks.week_start).
--   * area_counters.counts  jsonb object, counter key -> number. Keys are
--                  fixed by the app (lib/features/weekly_log/domain/
--                  area_counter_config.dart), English snake_case:
--        business    offers, replies, calls, deals, collected_usd
--        content     videos, leads, saves_shares
--        english     routine_days (of 7), conversations, confidence (1..10)
--        tech        tech_hours, katas, showcase_prs
--        network     requests, accepted, conversations, comments, calls
--        personality reading_days (of 7), courage_steps
--        discipline  phone_hours (avg per day), outcomes_hit (of 3)
--      A missing key = not answered (NOT zero). 0 means "I did none".
--      Only areas active in that week's phase get a row, and only if
--      something was typed.
--   * area_counters.note   "what worked" (one line), may be null.
--   * wins.sort    1..3, the order typed in the check-in.
--   * body_checkins.month  first day of the month (2027-01-01 = January).
--   Examples:
--     select week_start, area_id, counts, note from area_counters
--      order by week_start desc, area_id;
--     select week_start, counts->>'offers' as offers, counts->>'replies' as replies
--       from area_counters where area_id = 'business' order by week_start;
--     select week_start, sort, text from wins order by week_start desc, sort;
--     select month, weight_kg, waist_cm, energy from body_checkins order by month;
--
-- Why jsonb for the counter values instead of one column per counter: the
-- list differs per area and will be tuned as the plans evolve; a new
-- counter is an app change, not a migration. Still plain SQL to read (above).
-- The column is `counts`, not `values`: VALUES is a reserved word in SQL.
--
-- Access: own rows only (RLS on user_id), like every user table here.
-- Claude's Friday review uses the service role, which bypasses RLS.
-- Backward compatible: three new tables, nothing existing is touched.

-- K1 -------------------------------------------------------------------------
create table if not exists public.area_counters (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  week_start date not null,
  area_id text not null references public.areas(id),
  counts jsonb not null default '{}'::jsonb
    check (jsonb_typeof(counts) = 'object'),
  note text check (note is null or char_length(note) <= 300),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, week_start, area_id)
);

comment on table public.area_counters is
  'Weekly numbers per active area from the Friday check-in (K1). counts: counter key -> number; missing key = not answered.';

-- K5 -------------------------------------------------------------------------
create table if not exists public.wins (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  week_start date not null,
  text text not null check (char_length(trim(text)) between 1 and 200),
  sort smallint not null default 1 check (sort between 1 and 3),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create index if not exists wins_user_week_idx on public.wins (user_id, week_start);

comment on table public.wins is
  'Up to 3 wins per week, typed in the Friday check-in (K5). sort = 1..3.';

-- G3 -------------------------------------------------------------------------
create table if not exists public.body_checkins (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  month date not null check (extract(day from month) = 1),
  weight_kg numeric(5,1) check (weight_kg is null or weight_kg between 20 and 400),
  waist_cm numeric(5,1) check (waist_cm is null or waist_cm between 30 and 300),
  energy smallint check (energy is null or energy between 1 and 10),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, month)
);

comment on table public.body_checkins is
  'Monthly body check-in (G3), asked on the first Friday of a month. month = first day of the month. All values optional.';

-- updated_at + delta-sync index (same as 20261206000200) ----------------------
drop trigger if exists area_counters_touch on public.area_counters;
create trigger area_counters_touch before update on public.area_counters
  for each row execute function public.touch_updated_at();

drop trigger if exists wins_touch on public.wins;
create trigger wins_touch before update on public.wins
  for each row execute function public.touch_updated_at();

drop trigger if exists body_checkins_touch on public.body_checkins;
create trigger body_checkins_touch before update on public.body_checkins
  for each row execute function public.touch_updated_at();

create index if not exists area_counters_user_updated_idx
  on public.area_counters (user_id, updated_at);
create index if not exists wins_user_updated_idx
  on public.wins (user_id, updated_at);
create index if not exists body_checkins_user_updated_idx
  on public.body_checkins (user_id, updated_at);

-- RLS: own rows only (same policy shape as init_schema) ------------------------
alter table public.area_counters enable row level security;
alter table public.wins enable row level security;
alter table public.body_checkins enable row level security;

drop policy if exists "own area counters" on public.area_counters;
create policy "own area counters" on public.area_counters
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "own wins" on public.wins;
create policy "own wins" on public.wins
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "own body checkins" on public.body_checkins;
create policy "own body checkins" on public.body_checkins
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- Verify after applying:
--   select relname, relrowsecurity from pg_class
--    where relname in ('area_counters','wins','body_checkins');   -- 3 rows, all true
--   select tgname from pg_trigger where tgname like '%_touch'
--     and tgrelid::regclass::text in ('area_counters','wins','body_checkins');  -- 3 rows
