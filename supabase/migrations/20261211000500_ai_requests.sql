-- APPLIED 2026-12-06 (Supabase MCP apply_migration).
-- Jobs the app asks Claude to do, run on the owner's Claude plan.
--
-- The app can't call the plan directly, so it leaves a request here and a
-- cloud scheduled task (Claude Code) picks it up every two hours: first
-- kind is 'weekly_review' (the Week screen's "خلّي Claude يراجع أسبوعك"
-- button). Instructions for each kind live in docs/ai/ in the repo.
-- One open request per user, kind and week: asking twice is a no-op.

create table public.ai_requests (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  kind text not null check (kind in ('weekly_review')),
  week_start date not null,
  status text not null default 'pending' check (status in ('pending', 'done', 'skipped')),
  created_at timestamptz not null default now(),
  done_at timestamptz
);

create unique index ai_requests_one_open
  on public.ai_requests (user_id, kind, week_start) where status = 'pending';

alter table public.ai_requests enable row level security;

create policy "own requests: read" on public.ai_requests
  for select to authenticated using (user_id = (select auth.uid()));
create policy "own requests: add" on public.ai_requests
  for insert to authenticated with check (user_id = (select auth.uid()));
