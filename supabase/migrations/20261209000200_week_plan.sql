-- APPLIED 2026-12-05 (Supabase MCP apply_migration). Before that, the app kept the plan on the device and the
-- SyncQueue parks every write to `week_plans` (each op is tagged
-- `requiresColumn`, and "table not found" PGRST205 / 42P01 counts as a
-- missing column). The next app start after applying replays them.
--
-- Why: the weekly planning ritual (redesign 02-features H6, context H1
-- "Week v2: focus first"). On Friday, right after the check-in, Osama picks
-- 2-3 roadmap items to focus on NEXT week; the Week screen shows them on top
-- as "تركيز الأسبوع".
--
-- Why a new table instead of weekly_reviews.next_focus: next_focus is free
-- text (item titles as bullet lines) on the row of the week being REVIEWED,
-- and the app does not write that row when Claude already reviewed the
-- week. The focus needs stable item ids, keyed by the week it is FOR, and
-- must be saved whoever wrote the review. The check-in still writes the
-- titles to next_focus as before (when it writes the review row).
--
-- Reading guide (for humans and the Friday Claude review):
--   * week_start      the Sunday of the program week the focus is FOR (the
--                     week after the Friday it was picked). Same key as
--                     tasks.week_start / weekly_reviews.week_start.
--   * focus_item_ids  roadmap_items.id values, in the order picked (0..3).
--                     Empty array = "planned, chose no focus".
--   Examples:
--     -- next week's focus, as titles
--     select p.week_start, i.area_id, i.title
--       from week_plans p
--       cross join lateral unnest(p.focus_item_ids) with ordinality as f(item_id, ord)
--       join roadmap_items i on i.id = f.item_id
--      order by p.week_start desc, f.ord;
--     -- was the focus done that week?
--     select p.week_start, i.title, coalesce(ip.status, 'todo') as status
--       from week_plans p
--       cross join lateral unnest(p.focus_item_ids) as f(item_id)
--       join roadmap_items i on i.id = f.item_id
--       left join item_progress ip on ip.item_id = f.item_id and ip.user_id = p.user_id
--      order by p.week_start desc;
--   Claude may also write a plan for the coming week (service role): the app
--   shows whatever row exists for the current week.
--
-- Free tasks carried over in the same ritual need no schema change: their
-- tasks.week_start is moved to the next Sunday (H3).
--
-- No foreign key on the array elements (Postgres has none for arrays); an
-- id that is no longer in roadmap_items is simply not shown by the app.
-- Access: own rows only (RLS on user_id), like every user table here.
-- Backward compatible: one new table, nothing existing is touched.

create table if not exists public.week_plans (
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  week_start date not null check (extract(isodow from week_start) = 7),
  focus_item_ids uuid[] not null default '{}'
    check (cardinality(focus_item_ids) <= 3),
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (user_id, week_start)
);

comment on table public.week_plans is
  'Weekly planning ritual (H6): up to 3 roadmap_items.id picked on Friday as the focus of the week starting week_start (a Sunday).';

-- updated_at + delta-sync index (same as 20261206000200) ----------------------
drop trigger if exists week_plans_touch on public.week_plans;
create trigger week_plans_touch before update on public.week_plans
  for each row execute function public.touch_updated_at();

create index if not exists week_plans_user_updated_idx
  on public.week_plans (user_id, updated_at);

-- RLS: own rows only (same policy shape as init_schema) ------------------------
alter table public.week_plans enable row level security;

drop policy if exists "own week plans" on public.week_plans;
create policy "own week plans" on public.week_plans
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- Verify after applying:
--   select relname, relrowsecurity from pg_class where relname = 'week_plans';  -- true
--   select tgname from pg_trigger where tgname = 'week_plans_touch';            -- 1 row
