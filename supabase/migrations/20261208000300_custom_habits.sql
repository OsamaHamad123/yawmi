-- APPLIED 2026-12-05 (Supabase MCP apply_migration). Before that, the app kept
-- custom habits and their checks on the device. Every write to these two
-- tables is tagged `requiresColumn` (see SupabaseCustomHabitsRepository), so
-- the SyncQueue parks it while the server answers "table not found"
-- (PGRST205) and replays it on the next app start after this is applied.
-- Applying late loses nothing.
--
-- Why: v2 "custom yes/no habits" (redesign 02-features B12; also used for
-- F8 adhkar and K6 reading days). Instead of building every small habit as
-- its own feature, the user adds 1-3 of his own yes/no habits, e.g.
-- «أذكار الصباح» or «قراءة». The app caps it at 3 active habits so Daab
-- does not turn into Notion (the cap is enforced in the app, not here:
-- archived habits keep their history and do not count).
--
-- Reading guide (for humans and the Friday Claude review):
--   * habits        one row per habit the user defined.
--       title       what the tile on Today says, <= 40 characters.
--       sort        order of the tiles (0 first).
--       archived    true = removed from Today / Settings, history kept.
--   * habit_checks  one row per habit per date it was DONE. No row = not
--                   done (there is no "false" row). Unchecking deletes it.
--     e.g. days with «قراءة» in the last week:
--       select c.date from habit_checks c join habits h on h.id = c.habit_id
--        where h.title = 'قراءة' and c.date > current_date - 7;
--
-- Why a separate habit_checks table and not a jsonb column on `days`:
--   * a check is a tiny independent write (tap a tile), it must not race
--     the other columns of the same `days` row from another device;
--   * deleting a habit cascades to its checks, no orphans to clean;
--   * the primary key (user_id, habit_id, date) makes a replayed or
--     restored upsert idempotent.
--
-- Backward compatible: two new tables, nothing existing changes; old clients
-- never touch them.
--
-- Access: user tables are "own rows only" (RLS on user_id), like
-- 20261207000300. Claude's Friday review uses the service role.

create table if not exists public.habits (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  title text not null check (length(trim(title)) > 0 and length(title) <= 40),
  sort smallint not null default 0,
  archived boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create table if not exists public.habit_checks (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  habit_id uuid not null references public.habits(id) on delete cascade,
  date date not null,
  updated_at timestamptz not null default now(),
  primary key (user_id, habit_id, date)
);

comment on table public.habits is
  'Custom yes/no habits (max 3 active, enforced by the app). archived = hidden, history kept.';
comment on table public.habit_checks is
  'One row per habit per date it was done. No row = not done.';

-- updated_at + delta-sync index (same as 20261206000200) ----------------------
drop trigger if exists habits_touch on public.habits;
create trigger habits_touch before update on public.habits
  for each row execute function public.touch_updated_at();

drop trigger if exists habit_checks_touch on public.habit_checks;
create trigger habit_checks_touch before update on public.habit_checks
  for each row execute function public.touch_updated_at();

create index if not exists habits_user_updated_idx
  on public.habits (user_id, updated_at);
create index if not exists habit_checks_user_date_idx
  on public.habit_checks (user_id, date);
-- The foreign key's own index (Postgres does not create it): makes the
-- cascade on habit delete cheap.
create index if not exists habit_checks_habit_idx
  on public.habit_checks (habit_id);

-- RLS: own rows only, for every operation ------------------------------------
alter table public.habits enable row level security;
alter table public.habit_checks enable row level security;

drop policy if exists "own habits" on public.habits;
create policy "own habits" on public.habits
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "own habit checks" on public.habit_checks;
create policy "own habit checks" on public.habit_checks
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- Verify after applying:
--   select relname, relrowsecurity from pg_class
--    where relname in ('habits','habit_checks');               -- both true
--   select count(*) from pg_policies
--    where tablename in ('habits','habit_checks');             -- 2
