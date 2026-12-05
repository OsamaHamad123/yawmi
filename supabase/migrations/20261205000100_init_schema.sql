-- ALREADY APPLIED to project ufacvxatxnxuyrzpewfr on 2026-12-05. Kept here for history. Do not re-run.
create table public.profiles (
  user_id uuid primary key references auth.users(id) on delete cascade,
  display_name text,
  program_start date not null default '2026-12-06',
  city text not null default 'Cairo',
  usd_egp_rate numeric,
  created_at timestamptz not null default now()
);
create table public.areas (
  id text primary key, name_ar text not null, sort int not null,
  phase_start int not null, color text
);
create table public.roadmap_items (
  id uuid primary key default gen_random_uuid(),
  area_id text not null references public.areas(id),
  kind text not null check (kind in ('week','month','milestone')),
  period int, title text not null, how text, done_criteria text, extra text,
  sort int not null default 0
);
create index on public.roadmap_items(area_id, kind, period);
create table public.item_progress (
  user_id uuid not null references auth.users(id) on delete cascade,
  item_id uuid not null references public.roadmap_items(id) on delete cascade,
  status text not null default 'todo' check (status in ('todo','doing','done')),
  updated_at timestamptz not null default now(),
  primary key (user_id, item_id)
);
create table public.tasks (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  area_id text references public.areas(id),
  week_start date not null, title text not null, details text,
  done boolean not null default false, done_at timestamptz,
  source text not null default 'user' check (source in ('user','claude')),
  created_at timestamptz not null default now()
);
create index on public.tasks(user_id, week_start);
create table public.days (
  user_id uuid not null references auth.users(id) on delete cascade,
  date date not null,
  fajr boolean not null default false, dhuhr boolean not null default false,
  asr boolean not null default false, maghrib boolean not null default false,
  isha boolean not null default false,
  quran_pages int not null default 0 check (quran_pages >= 0),
  gym boolean not null default false,
  sleep_at time, wake_at time,
  focus_sessions int not null default 0 check (focus_sessions >= 0),
  english_minutes int not null default 0 check (english_minutes >= 0),
  note text,
  updated_at timestamptz not null default now(),
  primary key (user_id, date)
);
create table public.expenses (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  date date not null, created_at timestamptz not null default now(),
  amount numeric(12,2) not null check (amount > 0),
  currency text not null default 'EGP' check (currency in ('EGP','USD')),
  category text not null check (category in ('food','coffee','transport','subs','wife','clothes','outing','tools','other')),
  note text
);
create index on public.expenses(user_id, date);
create table public.income (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  date date not null, amount numeric(12,2) not null check (amount > 0),
  currency text not null default 'USD' check (currency in ('EGP','USD')),
  source text not null check (source in ('friend','own_client','retainer','hourly','other')),
  note text, created_at timestamptz not null default now()
);
create table public.weekly_reviews (
  user_id uuid not null references auth.users(id) on delete cascade,
  week_start date not null, summary text, wins text, next_focus text,
  written_by text not null default 'claude' check (written_by in ('claude','user')),
  created_at timestamptz not null default now(),
  primary key (user_id, week_start)
);
create or replace function public.touch_updated_at() returns trigger
language plpgsql set search_path = '' as $$ begin new.updated_at = now(); return new; end; $$;
create trigger days_touch before update on public.days for each row execute function public.touch_updated_at();
create trigger progress_touch before update on public.item_progress for each row execute function public.touch_updated_at();
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = '' as $$
begin insert into public.profiles(user_id) values (new.id) on conflict do nothing; return new; end; $$;
create trigger on_auth_user_created after insert on auth.users for each row execute function public.handle_new_user();
revoke execute on function public.handle_new_user() from public, anon, authenticated;
-- RLS: every user-owned table is "own rows only"; areas + roadmap_items readable by authenticated.
alter table public.profiles enable row level security;
alter table public.areas enable row level security;
alter table public.roadmap_items enable row level security;
alter table public.item_progress enable row level security;
alter table public.tasks enable row level security;
alter table public.days enable row level security;
alter table public.expenses enable row level security;
alter table public.income enable row level security;
alter table public.weekly_reviews enable row level security;
create policy "areas readable" on public.areas for select to authenticated using (true);
create policy "roadmap readable" on public.roadmap_items for select to authenticated using (true);
create policy "own profile" on public.profiles for all to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "own progress" on public.item_progress for all to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "own tasks" on public.tasks for all to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "own days" on public.days for all to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "own expenses" on public.expenses for all to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "own income" on public.income for all to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
create policy "own reviews" on public.weekly_reviews for all to authenticated using ((select auth.uid()) = user_id) with check ((select auth.uid()) = user_id);
insert into public.areas(id,name_ar,sort,phase_start,color) values
('religion','الدين والروح',1,1,'#0F5C55'),('health','النوم والصحة',2,1,'#2E7D5B'),
('money','الفلوس',3,1,'#B7791F'),('discipline','الوقت والانضباط',4,2,'#5A4FCF'),
('business','الشغل والبزنس',5,1,'#D9502F'),('english','الإنجليزي',6,2,'#1F6FB2'),
('tech','المهارات التقنية',7,3,'#00796B'),('personality','الشخصية والقيادة',8,3,'#8E44AD'),
('network','العلاقات المهنية',9,3,'#C0392B'),('content','الهوية والمحتوى',10,1,'#E67E22');
