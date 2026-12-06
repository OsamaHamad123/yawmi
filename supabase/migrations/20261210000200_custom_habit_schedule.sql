-- APPLIED 2026-12-06 (Supabase MCP apply_migration). Before it was, the app keeps the new values on the device:
-- every write of a new column is its own op tagged `requiresColumn`
-- (`weekdays` for habits, `count` for habit_checks, see
-- SupabaseCustomHabitsRepository), so the SyncQueue parks it while the
-- server answers "column not found" (PGRST204) and replays it on the next
-- app start after this is applied. Applying late loses nothing; old rows
-- keep their meaning (every day, yes/no).
--
-- Why: custom habits v2 (docs/redesign/05-ux-audit.md, wave C). A habit can
-- be scheduled on some weekdays only (e.g. «سورة الكهف» on Fridays) and can
-- have a numeric target (e.g. «قراءة» 10 pages). The cap of active habits
-- goes from 3 to 5 (enforced in the app, as before).
--
-- Reading guide (for humans and the Friday Claude review):
--   * habits.weekdays  bitmask of the days the habit is due, bit = Postgres
--                      `extract(dow from date)`: Sunday 1, Monday 2,
--                      Tuesday 4, Wednesday 8, Thursday 16, Friday 32,
--                      Saturday 64. 127 = every day (the default). A day
--                      outside the mask is NOT a missed day.
--   * habits.target    null = a yes/no habit. A number = a count habit
--                      ("10 pages"): it is done on a day when that day's
--                      habit_checks.count >= target.
--   * habit_checks.count  null = done (yes/no habit, or a row written before
--                      this migration). For a count habit: how many were
--                      done that day; a row with count < target is progress,
--                      not done. No row = nothing logged.
--   Examples:
--     -- due today?
--     select title from habits
--      where not archived
--        and (weekdays >> extract(dow from current_date)::int) & 1 = 1;
--     -- done days of each habit in the last 7 days
--     select h.title, count(*) from habit_checks c join habits h on h.id = c.habit_id
--      where c.date > current_date - 7
--        and (h.target is null or coalesce(c.count, h.target) >= h.target)
--      group by h.title;
--
-- Backward compatible: nullable / defaulted columns only. Old clients never
-- send them, so their writes keep the defaults (every day, yes/no).

alter table public.habits
  add column if not exists weekdays smallint not null default 127,
  add column if not exists target int;

alter table public.habits drop constraint if exists habits_weekdays_check;
alter table public.habits add constraint habits_weekdays_check
  check (weekdays between 1 and 127);

alter table public.habits drop constraint if exists habits_target_check;
alter table public.habits add constraint habits_target_check
  check (target is null or target between 1 and 999);

alter table public.habit_checks
  add column if not exists count int;

alter table public.habit_checks drop constraint if exists habit_checks_count_check;
alter table public.habit_checks add constraint habit_checks_count_check
  check (count is null or count between 1 and 999);

comment on column public.habits.weekdays is
  'Days the habit is due: bit = extract(dow), Sunday 1 .. Saturday 64; 127 = every day.';
comment on column public.habits.target is
  'Null = yes/no habit; else a count habit, done when habit_checks.count >= target.';
comment on column public.habit_checks.count is
  'Null = done (yes/no). For a count habit: amount done that day (< target = progress only).';

-- PostgREST caches the schema: make the new columns visible at once.
notify pgrst, 'reload schema';

-- Verify after applying:
--   select column_name, data_type, column_default from information_schema.columns
--    where table_name in ('habits', 'habit_checks')
--      and column_name in ('weekdays', 'target', 'count');        -- 3 rows
