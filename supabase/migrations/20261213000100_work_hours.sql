-- APPLIED 2026-12-06 (Supabase MCP apply_migration).
-- Client hours + a daily outreach count (plan v3: "log the client's hours"
-- and "outreach today X/3"). Every write from the app is tagged
-- `requiresColumn`, so the SyncQueue parks it until this is applied.
--
-- Reading guide (for humans and Claude's reviews):
--   * work_clients   who pays by the hour. hourly_rate in `currency`.
--       active      false = hidden from Today, history kept.
--   * work_sessions  time worked for a client on a local `date`.
--       minutes     the length (a timer stop or a manual entry).
--       billed_at   set when the hours went into an invoice; null = not
--                   billed yet ("you are owed").
--     e.g. unbilled hours per client:
--       select c.name, sum(s.minutes) / 60.0 as hours
--         from work_sessions s join work_clients c on c.id = s.client_id
--        where s.billed_at is null group by c.name;
--   * days.outreach  proposals, messages and follow-ups sent that day.
--
-- Backward compatible: two new tables and one new column with a default.

create table if not exists public.work_clients (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null check (length(trim(name)) > 0 and length(name) <= 40),
  hourly_rate numeric(10, 2) check (hourly_rate is null or hourly_rate >= 0),
  currency text not null default 'USD' check (currency in ('USD', 'EGP')),
  active boolean not null default true,
  created_at timestamptz not null default now()
);

create table if not exists public.work_sessions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  client_id uuid not null references public.work_clients(id) on delete cascade,
  date date not null,
  minutes integer not null check (minutes between 1 and 1440),
  note text check (note is null or length(note) <= 200),
  billed_at timestamptz,
  created_at timestamptz not null default now()
);

create index if not exists work_sessions_unbilled
  on public.work_sessions (user_id, client_id) where billed_at is null;
create index if not exists work_sessions_by_date on public.work_sessions (user_id, date);

alter table public.work_clients enable row level security;
alter table public.work_sessions enable row level security;

create policy "own clients" on public.work_clients
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));
create policy "own sessions" on public.work_sessions
  for all to authenticated
  using (user_id = (select auth.uid())) with check (user_id = (select auth.uid()));

alter table public.days add column if not exists outreach smallint not null default 0
  check (outreach between 0 and 99);
