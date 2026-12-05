-- NOT APPLIED YET. Apply with the Supabase MCP `apply_migration` (or paste it
-- into the SQL editor). Safe to apply at any time: the app parks writes to
-- these columns/tables locally until they exist (SyncQueue requiresColumn),
-- and replays them on the next app start after this is applied.
--
-- Why: Money v2.1 (redesign features J4–J7, roadmap 03 "money plan").
--   J6  expenses.is_work      work expenses (Claude, a domain...) are paid
--                             from the work envelope and left out of the
--                             personal totals / limits / runway.
--   J4  income.allocation     how an income was split into envelopes, e.g.
--                             {"savings": 75, "debt": 50, "work": 15,
--                              "vault": 360} in the income's own currency.
--   J5  receivables           money owed to Osama, with follow-up dates.
--   J7  recurring_expenses    fixed monthly expenses / subscriptions; the app
--                             asks on/after their day, never logs silently.
--
-- Why a jsonb column on income instead of an income_allocations table:
--   * a split always belongs to exactly one income row: same lifetime, same
--     RLS, deleting / undoing the income removes its split, no orphans;
--   * no foreign key between two queued writes (an allocation row reaching
--     the server before its income would fail with 23503 and dead-letter);
--   * still readable in SQL without a legend, e.g. for the Friday review:
--       select date, amount, currency, allocation->>'savings' from income;
--   Envelope names are fixed by the app: savings | debt | work | vault.
--
-- Backward compatible: NOT NULL columns with a constant default and a
-- nullable jsonb are metadata-only changes; old clients never send them and
-- PostgREST upserts only the columns in the payload.
--
-- Access: user tables in this project are "own rows only" (RLS on user_id),
-- not the app_members allowlist (20261206000100 applies that only to the
-- shared reference tables areas/roadmap_items). The new tables follow the
-- user-table pattern. Claude's Friday review uses the service role, which
-- bypasses RLS, so it can read them too.

-- J6 -------------------------------------------------------------------------
alter table public.expenses
  add column if not exists is_work boolean not null default false;

comment on column public.expenses.is_work is
  'Work expense (tools, Claude, ...): excluded from personal spend, limits and runway.';

-- J4 -------------------------------------------------------------------------
alter table public.income
  add column if not exists allocation jsonb;

alter table public.income drop constraint if exists income_allocation_object;
alter table public.income
  add constraint income_allocation_object
  check (allocation is null or jsonb_typeof(allocation) = 'object');

comment on column public.income.allocation is
  'Envelope split of this income in its own currency: {"savings","debt","work","vault"} -> amount. Bookkeeping only.';

-- J5 -------------------------------------------------------------------------
create table if not exists public.receivables (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  amount numeric(12,2) not null check (amount > 0),
  currency text not null default 'USD' check (currency in ('EGP','USD')),
  from_whom text not null check (length(trim(from_whom)) > 0),
  expected_on date,
  last_follow_up_on date,
  note text,
  status text not null default 'open' check (status in ('open','paid')),
  paid_on date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- J7 -------------------------------------------------------------------------
create table if not exists public.recurring_expenses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null default auth.uid() references auth.users(id) on delete cascade,
  name text not null check (length(trim(name)) > 0),
  amount numeric(12,2) not null check (amount > 0),
  currency text not null default 'EGP' check (currency in ('EGP','USD')),
  category text not null default 'subs'
    check (category in ('food','coffee','transport','subs','wife','clothes','outing','tools','other')),
  day_of_month smallint not null check (day_of_month between 1 and 31),
  is_work boolean not null default false,
  -- First day of the last month it was logged (or skipped) for.
  last_logged_month date,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

-- updated_at + delta-sync index (same as 20261206000200) ----------------------
drop trigger if exists receivables_touch on public.receivables;
create trigger receivables_touch before update on public.receivables
  for each row execute function public.touch_updated_at();

drop trigger if exists recurring_expenses_touch on public.recurring_expenses;
create trigger recurring_expenses_touch before update on public.recurring_expenses
  for each row execute function public.touch_updated_at();

create index if not exists receivables_user_updated_idx
  on public.receivables (user_id, updated_at);
create index if not exists recurring_expenses_user_updated_idx
  on public.recurring_expenses (user_id, updated_at);

-- RLS: own rows only (same policy shape as init_schema) ------------------------
alter table public.receivables enable row level security;
alter table public.recurring_expenses enable row level security;

drop policy if exists "own receivables" on public.receivables;
create policy "own receivables" on public.receivables
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

drop policy if exists "own recurring expenses" on public.recurring_expenses;
create policy "own recurring expenses" on public.recurring_expenses
  for all to authenticated
  using ((select auth.uid()) = user_id)
  with check ((select auth.uid()) = user_id);

-- Verify after applying:
--   select column_name from information_schema.columns
--    where table_schema = 'public' and table_name in ('expenses','income')
--      and column_name in ('is_work','allocation');           -- 2 rows
--   select relname, relrowsecurity from pg_class
--    where relname in ('receivables','recurring_expenses');   -- both true
