-- APPLIED 2026-12-05 via Supabase MCP (seeded with the existing test account). Verified: member sees 345 items, non-member sees 0.
--
-- Why: `areas` and `roadmap_items` were readable by ANY signed-in user
-- (`using (true)`). The roadmap is a personal plan, so reads are now limited
-- to an explicit allowlist (`app_members`): the owner plus, e.g., a test
-- account. Sign-ups are also disabled in the dashboard; this is the second
-- lock, in the database itself.
--
-- !!! Apply together with the seed below, in the same session. Until a user
-- is in app_members, the app sees 0 roadmap items / areas (the client keeps
-- its cache when it gets 0 rows, but a fresh install would show nothing).
--
-- The Claude assistant that writes weekly_reviews/tasks uses the service
-- role, which bypasses RLS, so it is not affected.

create table if not exists public.app_members (
  user_id uuid primary key references auth.users(id) on delete cascade,
  note text,
  added_at timestamptz not null default now()
);

alter table public.app_members enable row level security;

-- A member may see their own membership row (handy for debugging);
-- nobody can insert/update/delete through the API: only SQL / service role.
drop policy if exists "see own membership" on public.app_members;
create policy "see own membership" on public.app_members
  for select to authenticated using ((select auth.uid()) = user_id);

-- security definer so the policies below can check membership without
-- granting read access to app_members itself; empty search_path = no
-- search-path hijacking.
create or replace function public.is_app_member()
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from public.app_members m where m.user_id = (select auth.uid())
  );
$$;

revoke all on function public.is_app_member() from public, anon;
grant execute on function public.is_app_member() to authenticated;

drop policy if exists "areas readable" on public.areas;
drop policy if exists "members read areas" on public.areas;
create policy "members read areas" on public.areas
  for select to authenticated using ((select public.is_app_member()));

drop policy if exists "roadmap readable" on public.roadmap_items;
drop policy if exists "members read roadmap" on public.roadmap_items;
create policy "members read roadmap" on public.roadmap_items
  for select to authenticated using ((select public.is_app_member()));

-- ---------------------------------------------------------------------------
-- SEED (run manually by the owner, right after applying; replace the email):
--
--   insert into public.app_members (user_id, note)
--   select id, 'owner' from auth.users where email = '<owner-email>'
--   on conflict (user_id) do nothing;
--
-- Optional test account:
--
--   insert into public.app_members (user_id, note)
--   select id, 'test' from auth.users where email = '<test-account-email>'
--   on conflict (user_id) do nothing;
--
-- Verify (as the owner, e.g. from the app or with `set role authenticated`
-- + request.jwt.claims): select count(*) from public.roadmap_items;  -- 345
-- Remove someone:  delete from public.app_members where user_id = '<uuid>';
-- ---------------------------------------------------------------------------
