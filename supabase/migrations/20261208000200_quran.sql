-- APPLIED 2026-12-05 (Supabase MCP apply_migration). Before it was, the app keeps the
-- Quran position and the hifz weeks on the device, and the SyncQueue parks
-- their writes (tagged `requiresColumn`, "table not found" = PGRST205)
-- instead of dead-lettering them. They are replayed on the next app start
-- after this is applied, so applying late loses nothing.
--
-- Why: religion plan (docs/roadmaps/01.md) + redesign features F5 / F6.
--   F5  quran_progress   "where am I in the mushaf", not only "how many
--                        pages today". One row per user: the current
--                        khatma (Madani mushaf, 604 pages). Today's Quran
--                        stepper moves it forward; after page 604 it wraps
--                        to page 1 and khatmas_done goes up by one.
--   F6  hifz_weeks       lite memorisation log, answered in the Friday
--                        check-in: current surah, new lines this week, and
--                        whether it was a review-only week.
--
-- Reading guide (for humans and the Friday Claude review):
--   * quran_progress.current_page   the page he is on now (next to read),
--                                   1..604. Pages read in this khatma =
--                                   current_page - 1.
--   * quran_progress.khatma_started local date the current khatma began.
--   * quran_progress.khatmas_done   completed khatmas since he started
--                                   tracking in the app.
--   * hifz_weeks.week_start         the Sunday the program week starts on.
--   * hifz_weeks.surah              1..114 in mushaf order (2 = Al-Baqarah).
--   * hifz_weeks.new_lines          new lines memorised that week (0 on a
--                                   review week).
--   Example: select week_start, surah, new_lines, review_week from hifz_weeks
--            order by week_start desc limit 8;
--
-- Access: user tables are "own rows only" (RLS on user_id), same shape as
-- receivables / recurring_expenses (20261207000300). Claude's Friday review
-- uses the service role, which bypasses RLS.
-- Idempotent: if-not-exists / drop-if-exists everywhere.

-- F5 -------------------------------------------------------------------------
create table if not exists public.quran_progress (
  user_id uuid primary key default auth.uid() references auth.users(id) on delete cascade,
  khatma_started date not null default current_date,
  current_page smallint not null default 1 check (current_page between 1 and 604),
  khatmas_done int not null default 0 check (khatmas_done >= 0),
  updated_at timestamptz not null default now()
);

comment on table public.quran_progress is
  'Current Quran khatma (Madani mushaf, 604 pages): one row per user.';
comment on column public.quran_progress.current_page is
  'Page he is on now (next to read), 1..604. Pages read this khatma = current_page - 1.';

-- F6 -------------------------------------------------------------------------
create table if not exists public.hifz_weeks (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  week_start date not null,
  surah smallint not null check (surah between 1 and 114),
  new_lines int not null default 0 check (new_lines between 0 and 1000),
  review_week boolean not null default false,
  note text check (note is null or char_length(note) <= 500),
  updated_at timestamptz not null default now(),
  primary key (user_id, week_start)
);

comment on table public.hifz_weeks is
  'Weekly memorisation (hifz) log from the Friday check-in: surah, new lines, review week.';

-- updated_at + delta-sync index (same as 20261206000200) ----------------------
drop trigger if exists quran_progress_touch on public.quran_progress;
create trigger quran_progress_touch before update on public.quran_progress
  for each row execute function public.touch_updated_at();

drop trigger if exists hifz_weeks_touch on public.hifz_weeks;
create trigger hifz_weeks_touch before update on public.hifz_weeks
  for each row execute function public.touch_updated_at();

create index if not exists hifz_weeks_user_updated_idx
  on public.hifz_weeks (user_id, updated_at);

-- RLS: own rows only, select/insert/update/delete ----------------------------
alter table public.quran_progress enable row level security;
alter table public.hifz_weeks enable row level security;

drop policy if exists "own quran progress" on public.quran_progress;
create policy "own quran progress" on public.quran_progress
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "own hifz weeks" on public.hifz_weeks;
create policy "own hifz weeks" on public.hifz_weeks
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- Verify after applying:
--   select relname, relrowsecurity from pg_class
--    where relname in ('quran_progress','hifz_weeks');        -- both true
--   select tablename, policyname from pg_policies
--    where tablename in ('quran_progress','hifz_weeks');      -- 2 rows
