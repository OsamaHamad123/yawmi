-- APPLIED 2026-12-05 via Supabase MCP (checked: owner postgres, security definer, anon cannot execute).
-- or paste it into the SQL editor. Verify afterwards (see the end of this file).
--
-- Why: Google Play requires in-app account deletion (feature N5). The app's
-- Settings → "احذف حسابي" calls `select public.delete_my_account()` through
-- PostgREST (`supabase.rpc('delete_my_account')`), then wipes the device
-- and signs out.
--
-- Why an RPC and not an Edge Function?
--   * No service-role key anywhere. An Edge Function would need the
--     service_role secret to call `auth.admin.deleteUser()`; here the
--     function runs as its owner inside Postgres and the caller is identified
--     by the JWT PostgREST already verified (`auth.uid()`), so a user can only
--     ever delete themself.
--   * One transaction: every user table AND the auth.users row go together or
--     not at all. With an Edge Function, "rows deleted, auth user not" (or the
--     reverse) is possible when the second call fails.
--   * Nothing else to deploy or monitor (no Deno function, no extra secret).
--   Trade-off: it bypasses the GoTrue admin API. That is fine for this app:
--   sessions and refresh tokens live in auth.sessions / auth.refresh_tokens,
--   which cascade from auth.users, and the app uses no Storage buckets.
--
-- Tables: every table with a user_id is deleted explicitly (not only via the
-- `on delete cascade` FKs), so a future table without a cascading FK is still
-- covered as long as it is listed here. Tables that may not exist yet
-- (added by the money workstream: receivables, recurring_expenses,
-- income_allocations) are deleted with dynamic SQL guarded by to_regclass,
-- so this function works before and after their migration.
--
-- Security: security definer + empty search_path (every name is
-- schema-qualified, so a malicious `search_path` can't redirect a table);
-- execute revoked from public/anon, granted to authenticated only.

create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  uid uuid := (select auth.uid());
  t text;
begin
  if uid is null then
    raise exception 'not signed in' using errcode = '42501';
  end if;

  -- Tables that may or may not exist (another migration adds them).
  foreach t in array array['receivables', 'recurring_expenses', 'income_allocations'] loop
    if to_regclass('public.' || t) is not null then
      execute format('delete from public.%I where user_id = $1', t) using uid;
    end if;
  end loop;

  delete from public.item_progress  where user_id = uid;
  delete from public.tasks          where user_id = uid;
  delete from public.days           where user_id = uid;
  delete from public.expenses       where user_id = uid;
  delete from public.income         where user_id = uid;
  delete from public.weekly_reviews where user_id = uid;
  delete from public.profiles       where user_id = uid;
  delete from public.app_members    where user_id = uid;

  -- Last: the login itself (sessions / refresh tokens / identities cascade).
  delete from auth.users where id = uid;
end;
$$;

revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.delete_my_account() to authenticated;

-- Verify (as the owner, in the SQL editor; does NOT delete anything):
--   select proname, prosecdef, proconfig
--     from pg_proc where proname = 'delete_my_account';
--   -- expect prosecdef = true, proconfig = {search_path=""}
--   select has_function_privilege('anon', 'public.delete_my_account()', 'execute');          -- false
--   select has_function_privilege('authenticated', 'public.delete_my_account()', 'execute'); -- true
--
-- End-to-end test with a throwaway account only (never the owner's): sign in
-- to the app with it, Settings → احذف حسابي, then
--   select count(*) from auth.users where email = '<throwaway email>';  -- 0
