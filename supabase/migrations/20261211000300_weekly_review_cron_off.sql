-- APPLIED 2026-12-06 (Supabase MCP apply_migration).
-- Friday review moves off the API: stop the pg_cron job.
--
-- The weekly review is now written by a Claude Code scheduled task on the
-- owner's computer (Claude plan, Supabase MCP), not by pg_cron calling the
-- `weekly-review` Edge Function (Anthropic API, billed per token). The Edge
-- Function stays deployed for the app's on-demand button; the Vault secret
-- and `weekly_review_cron_ok` stay too, so re-scheduling is one statement
-- (see 20261211000100_weekly_review_cron.sql).

select cron.unschedule(jobid) from cron.job where jobname = 'weekly-review';
