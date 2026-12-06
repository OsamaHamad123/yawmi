-- APPLIED 2026-12-06 (Supabase MCP apply_migration).
-- Free-text lines for Claude, processed on the owner's Claude plan.
--
-- A (+) line the on-device parser can't read is queued here instead of
-- calling the Anthropic API. A Claude Code scheduled task on the owner's
-- machine reads `pending` rows every hour, turns each line into log actions
-- and stores them in `entries` (status `done`, or `nothing` when there was
-- nothing to log). The app then applies them through its normal write path
-- (cache + sync) and sets `applied_at`. Claude never writes the log tables.
--
-- typed_at is the local (Cairo) wall-clock time of typing: "صحيت" without
-- a time means then, not when the line is processed. due_prayer/_date is
-- the prayer whose time it was ("صليت" alone), computed by the app.

create table public.entry_inbox (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users on delete cascade,
  text text not null check (char_length(text) between 1 and 300),
  typed_at timestamp not null,
  due_prayer text check (due_prayer in ('fajr', 'dhuhr', 'asr', 'maghrib', 'isha')),
  due_date date,
  status text not null default 'pending' check (status in ('pending', 'done', 'nothing')),
  entries jsonb,
  processed_at timestamptz,
  applied_at timestamptz,
  created_at timestamptz not null default now()
);

create index entry_inbox_open on public.entry_inbox (user_id, status) where applied_at is null;

alter table public.entry_inbox enable row level security;

create policy "own inbox: read" on public.entry_inbox
  for select to authenticated using (user_id = (select auth.uid()));
create policy "own inbox: add" on public.entry_inbox
  for insert to authenticated with check (user_id = (select auth.uid()));
create policy "own inbox: mark applied" on public.entry_inbox
  for update to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
