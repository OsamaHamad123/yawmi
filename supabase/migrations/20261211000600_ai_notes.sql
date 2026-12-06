-- APPLIED 2026-12-06 (Supabase MCP apply_migration).
-- Claude's side of the app: what it writes back, and questions asked to it.
--
-- Everything still runs on the owner's Claude plan (cloud scheduled tasks
-- with the Supabase connector, see docs/ai/). The app never calls an API:
-- it reads `ai_notes` on start/resume and caches them.
--
-- ai_notes kinds (one table, so a new idea is a new kind, not a new table):
--   tomorrow     nightly: the plan for `for_date` (data.main_task + body)
--   nudge        nightly: a short personal line after a broken streak
--   insight      a pattern Claude found in the data (Progress screen)
--   answer       the answer to an "اسأل دأب" question (request_id)
--   plan_change  1st of the month: a suggested plan adjustment, applied
--                only when the user accepts (data.tasks for this week)
-- status: new -> seen -> accepted | dismissed. Only Claude inserts (its
-- connector bypasses RLS); the user reads and updates status.
--
-- ai_requests gains the `question` kind: free text, no week.

create table public.ai_notes (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users on delete cascade,
  kind text not null check (kind in ('tomorrow', 'nudge', 'insight', 'answer', 'plan_change')),
  for_date date,
  title text check (char_length(title) <= 80),
  body text not null check (char_length(body) between 1 and 1200),
  data jsonb not null default '{}'::jsonb,
  request_id uuid references public.ai_requests on delete set null,
  status text not null default 'new' check (status in ('new', 'seen', 'accepted', 'dismissed')),
  created_at timestamptz not null default now()
);

create index ai_notes_recent on public.ai_notes (user_id, created_at desc);
-- One nightly note per kind and day: a re-run can't double it.
create unique index ai_notes_one_per_day
  on public.ai_notes (user_id, kind, for_date) where kind in ('tomorrow', 'nudge');

alter table public.ai_notes enable row level security;

create policy "own notes: read" on public.ai_notes
  for select to authenticated using (user_id = (select auth.uid()));
create policy "own notes: set status" on public.ai_notes
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

-- Questions: no week, the text itself.
alter table public.ai_requests drop constraint ai_requests_kind_check;
alter table public.ai_requests
  add constraint ai_requests_kind_check check (kind in ('weekly_review', 'question'));
alter table public.ai_requests alter column week_start drop not null;
alter table public.ai_requests add column question text
  check (question is null or char_length(question) between 1 and 300);
alter table public.ai_requests add constraint ai_requests_question_shape
  check ((kind = 'question') = (question is not null));
alter table public.ai_requests add constraint ai_requests_week_shape
  check (kind = 'question' or week_start is not null);
