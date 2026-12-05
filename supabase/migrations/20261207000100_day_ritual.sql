-- NOT APPLIED YET. Apply with the Supabase MCP `apply_migration` tool (or
-- paste it into the SQL editor), then change this first line to
-- "APPLIED <date>". Until then the app keeps these three values on the
-- device: each column is sent in its own upsert tagged `requiresColumn`,
-- and the SyncQueue parks it (instead of dead-lettering it) while the
-- server says the column is unknown. Applying late loses nothing.
--
-- Why: v2.1 evening ritual ("Shutdown + Tomorrow card", 02-features E2,
-- B7, B10). Every evening the user answers:
--   1. did today's main task get done?        -> main_task_done (today's row)
--   2. what is tomorrow's ONE main task?      -> main_task (TOMORROW's row)
--   3. optional: energy today, 1..5           -> energy (today's row)
-- The main task is also shown and checked off on Today, and the 07:30
-- notification reads it ("morning brief", L6).
--
-- Reading guide (for humans and the Friday Claude review):
--   * main_task       text, one line, null = no main task set for that day.
--                     Usually written the evening BEFORE the date it
--                     belongs to, so tomorrow's row may exist with only
--                     this column filled.
--   * main_task_done  true once the main task of that date was done. Only
--                     meaningful when main_task is not null.
--   * energy          1 (drained) .. 5 (great), null = not answered.
--   Example: select date, main_task, main_task_done, energy from days
--            where date >= current_date - 7 order by date;
--
-- Backward compatible and idempotent: nullable / constant-default columns
-- are metadata-only changes (no table rewrite); old clients never send
-- them and PostgREST upserts only touch the columns in the payload.
-- RLS: `days` already has per-user policies on the whole row
-- (user_id = auth.uid()); new columns inherit them. No grants needed.
-- The updated_at touch trigger (20261206000200) covers these columns too.

alter table public.days
  add column if not exists main_task text,
  add column if not exists main_task_done boolean not null default false,
  add column if not exists energy smallint;

alter table public.days drop constraint if exists days_energy_range;
alter table public.days
  add constraint days_energy_range check (energy between 1 and 5);

-- One line, not an essay (the UI caps it too).
alter table public.days drop constraint if exists days_main_task_length;
alter table public.days
  add constraint days_main_task_length check (char_length(main_task) <= 200);

comment on column public.days.main_task is
  'The one main task of this date (one line). Usually written the evening before in the Tomorrow card.';
comment on column public.days.main_task_done is
  'True once main_task of this date was done. Only meaningful when main_task is not null.';
comment on column public.days.energy is
  'Self-rated energy of this day, 1 (drained) .. 5 (great). Null = not answered.';
