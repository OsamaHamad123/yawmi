-- APPLIED 2026-12-06 (Supabase MCP apply_migration); job "weekly-review" is scheduled.
-- SUPERSEDED in part by 20261211000200: the secret is now made by the
-- database and checked by it; CRON_SECRET / the manual Vault step below are
-- no longer needed.
-- Weekly review by Claude, every Friday (AI track, step 1).
--
-- pg_cron calls the `weekly-review` Edge Function on Fridays at 08:00 UTC
-- (10:00 Cairo in winter, 11:00 in summer time). The function reviews every
-- user who logged something this week and skips weeks Claude already
-- reviewed, so a manual run from the app earlier is never overwritten.
--
-- The call is authenticated with a shared secret, not a JWT:
--   * Edge Function secret CRON_SECRET (dashboard > Edge Functions > Secrets)
--   * the same value in Vault, read below:
--       select vault.create_secret('<same value>', 'weekly_review_cron_secret');
-- Until both exist the job gets a 401 and nothing happens.

create extension if not exists pg_cron;
create extension if not exists pg_net;

-- Re-runnable: drop an older schedule of the same name first.
select cron.unschedule(jobid) from cron.job where jobname = 'weekly-review';

select cron.schedule(
  'weekly-review',
  '0 8 * * 5',
  $$
  select net.http_post(
    url := 'https://ufacvxatxnxuyrzpewfr.supabase.co/functions/v1/weekly-review',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-cron-secret', (
        select decrypted_secret from vault.decrypted_secrets
        where name = 'weekly_review_cron_secret'
      )
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 150000
  );
  $$
);
