-- APPLIED 2026-12-05 via Supabase MCP (checked in a rolled-back block: 2026-12-09 snaps to 2026-12-06).
--
-- Why: program weeks run Sunday -> Saturday, and Claude writes tasks and
-- weekly_reviews on week_start = Sunday. A non-Sunday program_start made
-- those never match. The app now snaps the date to its Sunday; this trigger
-- does the same on the server, for old app versions and manual edits.
-- It snaps instead of rejecting (a check constraint would make an old
-- client's write fail and land in its dead-letter box).

create or replace function public.snap_program_start_to_sunday()
returns trigger
language plpgsql
set search_path = ''
as $$
begin
  -- extract(dow): Sunday = 0 ... Saturday = 6.
  new.program_start := new.program_start - extract(dow from new.program_start)::int;
  return new;
end;
$$;

revoke all on function public.snap_program_start_to_sunday() from public, anon, authenticated;

drop trigger if exists profiles_program_start_sunday on public.profiles;
create trigger profiles_program_start_sunday
  before insert or update of program_start on public.profiles
  for each row execute function public.snap_program_start_to_sunday();

-- Fix existing rows (no-op when they are already Sundays).
update public.profiles
set program_start = program_start - extract(dow from program_start)::int
where extract(dow from program_start) <> 0;
