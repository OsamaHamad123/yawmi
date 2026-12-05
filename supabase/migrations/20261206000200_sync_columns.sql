-- APPLIED 2026-12-05 via Supabase MCP (checked: touch_updated_at() exists; days/item_progress already had updated_at).
--
-- Why: groundwork for delta sync ("give me rows changed since my last pull",
-- 05-tech-plan.md §5.2). Every user-owned table gets `updated_at`, kept
-- fresh by the existing touch_updated_at() trigger, plus an index on
-- (user_id, updated_at) for the delta query.
--
-- Safe with the current app: the client ignores unknown columns when it
-- reads, and never sends updated_at (the default / trigger fills it).
--
-- Deliberately NOT added yet: `deleted_at` (soft delete). Until every client
-- filters `deleted_at is null`, a soft-deleted row would still show in
-- today's app. Deletes from other devices already reach the cache: the
-- client now removes cached rows that are missing from a server pull.

alter table public.expenses       add column if not exists updated_at timestamptz not null default now();
alter table public.income         add column if not exists updated_at timestamptz not null default now();
alter table public.tasks          add column if not exists updated_at timestamptz not null default now();
alter table public.profiles       add column if not exists updated_at timestamptz not null default now();
alter table public.weekly_reviews add column if not exists updated_at timestamptz not null default now();

drop trigger if exists expenses_touch on public.expenses;
create trigger expenses_touch before update on public.expenses
  for each row execute function public.touch_updated_at();

drop trigger if exists income_touch on public.income;
create trigger income_touch before update on public.income
  for each row execute function public.touch_updated_at();

drop trigger if exists tasks_touch on public.tasks;
create trigger tasks_touch before update on public.tasks
  for each row execute function public.touch_updated_at();

drop trigger if exists profiles_touch on public.profiles;
create trigger profiles_touch before update on public.profiles
  for each row execute function public.touch_updated_at();

drop trigger if exists weekly_reviews_touch on public.weekly_reviews;
create trigger weekly_reviews_touch before update on public.weekly_reviews
  for each row execute function public.touch_updated_at();

create index if not exists days_user_updated_idx           on public.days (user_id, updated_at);
create index if not exists item_progress_user_updated_idx  on public.item_progress (user_id, updated_at);
create index if not exists expenses_user_updated_idx       on public.expenses (user_id, updated_at);
create index if not exists income_user_updated_idx         on public.income (user_id, updated_at);
create index if not exists tasks_user_updated_idx          on public.tasks (user_id, updated_at);
create index if not exists weekly_reviews_user_updated_idx on public.weekly_reviews (user_id, updated_at);

-- Money screen filters income by (user_id, date); expenses already has this.
create index if not exists income_user_date_idx on public.income (user_id, date);
