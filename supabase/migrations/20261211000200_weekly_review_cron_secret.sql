-- APPLIED 2026-12-06 (Supabase MCP apply_migration).
-- Weekly review cron: the database makes its own shared secret.
--
-- Before: the cron secret had to be set twice by hand (Edge Function secret
-- CRON_SECRET + the same value in Vault). Now Vault holds a random value
-- created here, pg_cron sends it, and the function asks the database
-- whether it matches. Nobody ever sees or types it; only ANTHROPIC_API_KEY
-- is left for the user to set.

do $$
begin
  if not exists (select 1 from vault.secrets where name = 'weekly_review_cron_secret') then
    perform vault.create_secret(
      replace(gen_random_uuid()::text || gen_random_uuid()::text, '-', ''),
      'weekly_review_cron_secret'
    );
  end if;
end
$$;

-- True when [secret] is the cron's value. Service role only (the Edge
-- Function's admin client); signed-in users and anon can't call it.
create or replace function public.weekly_review_cron_ok(secret text)
returns boolean
language sql
stable
security definer
set search_path = ''
as $$
  select exists (
    select 1 from vault.decrypted_secrets
    where name = 'weekly_review_cron_secret' and decrypted_secret = secret
  );
$$;

revoke all on function public.weekly_review_cron_ok(text) from public, anon, authenticated;
grant execute on function public.weekly_review_cron_ok(text) to service_role;
