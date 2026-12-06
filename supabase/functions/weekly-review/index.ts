// Weekly review, written by Claude (AI track, step 1).
//
// Two callers:
//   * the app ("خلّي Claude يكتب مراجعة الأسبوع"): POST with the user's JWT.
//     Runs as that user, so RLS limits every read and write to their rows.
//   * pg_cron, Friday 10:00 Cairo: POST with header `x-cron-secret`, a
//     random value the database keeps in Vault (`weekly_review_cron_secret`)
//     and checks with `weekly_review_cron_ok`. Reviews every user that
//     logged something this week (service role).
//
// What it does for one user and one program week (Sunday start):
//   1. reads the week: days, expenses, roadmap items + status, tasks, the
//      user's own check-in if any, last week's review;
//   2. asks Claude for a short Arabic review as JSON (structured output);
//   3. upserts `weekly_reviews` (written_by 'claude') and adds up to three
//      `tasks` (source 'claude') for next week.
// The user's check-in shares the row (one row per week). Claude reads it
// and keeps the user's own wins / focus lines in the row it writes.
//
// Secrets (Supabase dashboard > Edge Functions > Secrets):
//   ANTHROPIC_API_KEY. SUPABASE_URL / _ANON_KEY / _SERVICE_ROLE_KEY are
//   provided by the platform.

import Anthropic from "npm:@anthropic-ai/sdk";
import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";

const MODEL = "claude-opus-5-5";
const PROGRAM_START_DEFAULT = "2026-12-06";

type Json = Record<string, unknown>;

interface ReviewOut {
  summary: string;
  wins: string;
  next_focus: string;
  tasks: { title: string; details: string; area_id: string }[];
}

const AREAS = [
  "religion",
  "health",
  "money",
  "discipline",
  "business",
  "english",
  "tech",
  "personality",
  "network",
  "content",
];

// Structured output: the response text is guaranteed to match this.
const REVIEW_SCHEMA = {
  type: "object",
  properties: {
    summary: { type: "string" },
    wins: { type: "string" },
    next_focus: { type: "string" },
    tasks: {
      type: "array",
      items: {
        type: "object",
        properties: {
          title: { type: "string" },
          details: { type: "string" },
          area_id: { type: "string", enum: AREAS },
        },
        required: ["title", "details", "area_id"],
        additionalProperties: false,
      },
    },
  },
  required: ["summary", "wins", "next_focus", "tasks"],
  additionalProperties: false,
};

const SYSTEM = `You are the user's weekly coach inside "دأب", a personal app for a
12-month self-development plan across 10 life areas (faith, health, money,
discipline, business, English, tech, personality, network, content). Each
Friday you review their week from the data you're given; \`name\` is how to
address them.

Write in short, warm Levantine/Egyptian Arabic, like a friend who is also a
coach. Be specific: cite their real numbers. No preaching, no generic advice,
no guilt. Celebrate effort, name one pattern you notice, and keep the bar
realistic for next week.

Fields:
- summary: 3-5 short lines. What the week looked like (prayers on time,
  Quran, gym, sleep, plan items), the clearest pattern, one honest note.
- wins: 2-4 lines, each starting with "• ". If they wrote their own wins in
  the check-in, keep them first, word for word, then add what they missed.
- next_focus: 2-3 lines, each starting with "• ". If they chose their own
  focus in the check-in, keep it first, word for word.
- tasks: 0-3 small, concrete tasks for next week that the data says would
  help most (each doable in under an hour, with "details" saying how). Use
  the area ids given. Return [] if their task list is already full.

If there is almost no data, say so kindly in one line and suggest one tiny
step; don't invent numbers.`;

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "POST only" }, 405);
  const url = Deno.env.get("SUPABASE_URL")!;
  const body = (await req.json().catch(() => ({}))) as Json;
  const force = body.force === true;

  try {
    const cronSecret = req.headers.get("x-cron-secret");
    if (cronSecret) {
      const admin = createClient(url, Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!);
      const { data: ok, error } = await admin.rpc("weekly_review_cron_ok", { secret: cronSecret });
      if (error) throw error;
      if (ok !== true) return json({ error: "unauthorized" }, 401);
      const users = await activeUsers(admin);
      const results = [];
      for (const uid of users) {
        results.push(await reviewUser(admin, uid, { force: false }));
      }
      return json({ ok: true, results });
    }

    // App call: act as the signed-in user (RLS applies).
    const auth = req.headers.get("Authorization");
    if (!auth) return json({ error: "unauthorized" }, 401);
    const db = createClient(url, Deno.env.get("SUPABASE_ANON_KEY")!, {
      global: { headers: { Authorization: auth } },
    });
    const { data: user, error } = await db.auth.getUser(auth.replace(/^Bearer /, ""));
    if (error || !user.user) return json({ error: "unauthorized" }, 401);
    return json(await reviewUser(db, user.user.id, { force }));
  } catch (e) {
    console.error("weekly-review failed", e);
    const status = e instanceof Anthropic.RateLimitError ? 429 : 500;
    return json({ error: e instanceof Error ? e.message : String(e) }, status);
  }
});

function json(data: unknown, status = 200) {
  return new Response(JSON.stringify(data), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

// --- Dates (Cairo local, Sunday weeks) ----------------------------------------

function cairoToday(): string {
  return new Intl.DateTimeFormat("en-CA", { timeZone: "Africa/Cairo" }).format(new Date());
}

function addDays(date: string, n: number): string {
  const d = new Date(`${date}T00:00:00Z`);
  d.setUTCDate(d.getUTCDate() + n);
  return d.toISOString().slice(0, 10);
}

function sundayOf(date: string): string {
  const d = new Date(`${date}T00:00:00Z`);
  return addDays(date, -d.getUTCDay());
}

function programWeek(programStart: string, weekStart: string): number {
  const ms = Date.parse(`${weekStart}T00:00:00Z`) - Date.parse(`${programStart}T00:00:00Z`);
  return Math.floor(ms / 86_400_000 / 7) + 1;
}

// --- One user -----------------------------------------------------------------

async function activeUsers(admin: SupabaseClient): Promise<string[]> {
  const weekStart = sundayOf(cairoToday());
  const { data, error } = await admin.from("days").select("user_id").gte("date", weekStart);
  if (error) throw error;
  return [...new Set((data ?? []).map((r) => r.user_id as string))];
}

async function reviewUser(db: SupabaseClient, uid: string, opts: { force: boolean }) {
  const weekStart = sundayOf(cairoToday());
  const weekEnd = addDays(weekStart, 6);
  const nextWeek = addDays(weekStart, 7);

  const existing = await one(
    db.from("weekly_reviews").select("*").eq("user_id", uid).eq("week_start", weekStart),
  );
  if (existing?.written_by === "claude" && !opts.force) {
    return { user: uid, week_start: weekStart, skipped: "already reviewed" };
  }

  const week = await gatherWeek(db, uid, weekStart, weekEnd);
  const checkIn = existing?.written_by === "user" ? existing : null;
  const out = await askClaude({ ...week, check_in: checkIn });
  if (!out) return { user: uid, week_start: weekStart, skipped: "no review returned" };

  const { error: upsertError } = await db.from("weekly_reviews").upsert(
    {
      user_id: uid,
      week_start: weekStart,
      summary: out.summary,
      wins: out.wins,
      next_focus: out.next_focus,
      written_by: "claude",
    },
    { onConflict: "user_id,week_start" },
  );
  if (upsertError) throw upsertError;

  // Next week's tasks: only once, so a forced rerun doesn't pile them up.
  let added = 0;
  const { count } = await db
    .from("tasks")
    .select("id", { count: "exact", head: true })
    .eq("user_id", uid)
    .eq("week_start", nextWeek)
    .eq("source", "claude");
  if ((count ?? 0) === 0 && out.tasks.length > 0) {
    const rows = out.tasks.slice(0, 3).map((t) => ({
      user_id: uid,
      area_id: AREAS.includes(t.area_id) ? t.area_id : null,
      week_start: nextWeek,
      title: t.title,
      details: t.details,
      source: "claude",
    }));
    const { error } = await db.from("tasks").insert(rows);
    if (error) throw error;
    added = rows.length;
  }
  return { user: uid, week_start: weekStart, reviewed: true, tasks_added: added };
}

async function one(query: PromiseLike<{ data: Json[] | null; error: unknown }>) {
  const { data, error } = await query;
  if (error) throw error;
  return data?.[0] ?? null;
}

async function rows(query: PromiseLike<{ data: Json[] | null; error: unknown }>) {
  const { data, error } = await query;
  if (error) throw error;
  return data ?? [];
}

async function gatherWeek(db: SupabaseClient, uid: string, weekStart: string, weekEnd: string) {
  const profile = await one(
    db.from("profiles").select("program_start, display_name").eq("user_id", uid),
  );
  const programStart = (profile?.program_start as string) ?? PROGRAM_START_DEFAULT;
  const week = programWeek(programStart, weekStart);

  const [days, expenses, tasks, lastReview, items] = await Promise.all([
    rows(
      db
        .from("days")
        .select(
          "date, fajr, dhuhr, asr, maghrib, isha, quran_pages, gym, sleep_at, wake_at, focus_sessions, english_minutes, note",
        )
        .eq("user_id", uid)
        .gte("date", weekStart)
        .lte("date", weekEnd)
        .order("date"),
    ),
    rows(
      db
        .from("expenses")
        .select("date, amount, currency, category")
        .eq("user_id", uid)
        .gte("date", weekStart)
        .lte("date", weekEnd),
    ),
    rows(
      db
        .from("tasks")
        .select("title, area_id, done, source")
        .eq("user_id", uid)
        .eq("week_start", weekStart),
    ),
    one(
      db
        .from("weekly_reviews")
        .select("summary, next_focus")
        .eq("user_id", uid)
        .eq("week_start", addDays(weekStart, -7)),
    ),
    weekItems(db, uid, week),
  ]);

  // Spending as totals per category: the model doesn't need every receipt.
  const spend: Record<string, number> = {};
  for (const e of expenses) {
    const key = `${e.category} (${e.currency})`;
    spend[key] = Math.round(((spend[key] ?? 0) + Number(e.amount)) * 100) / 100;
  }

  return {
    name: (profile?.display_name as string | null) ?? null,
    today: cairoToday(),
    week_start: weekStart,
    program_week: week,
    phase: week <= 4 ? 1 : week <= 8 ? 2 : 3,
    days,
    spending_by_category: spend,
    this_week_tasks: tasks,
    plan_items: items,
    last_week_review: lastReview,
  };
}

/** This program week's roadmap items with the user's status on each. */
async function weekItems(db: SupabaseClient, uid: string, week: number) {
  if (week < 1 || week > 13) return [];
  const items = await rows(
    db.from("roadmap_items").select("id, area_id, title").eq("kind", "week").eq("period", week),
  );
  if (items.length === 0) return [];
  const progress = await rows(
    db
      .from("item_progress")
      .select("item_id, status")
      .eq("user_id", uid)
      .in("item_id", items.map((i) => i.id)),
  );
  const status = new Map(progress.map((p) => [p.item_id, p.status]));
  return items.map((i) => ({
    area: i.area_id,
    title: i.title,
    status: status.get(i.id) ?? "todo",
  }));
}

// --- Claude -------------------------------------------------------------------

async function askClaude(week: Json): Promise<ReviewOut | null> {
  const client = new Anthropic(); // ANTHROPIC_API_KEY from the function's secrets
  const response = await client.beta.messages.create({
    model: MODEL,
    max_tokens: 16000,
    // On a safety decline, the API retries on a fallback model by itself.
    betas: ["server-side-fallback-2026-07-01"],
    fallbacks: "default",
    system: SYSTEM,
    output_config: {
      effort: "medium",
      format: { type: "json_schema", schema: REVIEW_SCHEMA },
    },
    messages: [
      {
        role: "user",
        content: `The user's week as JSON. Write the review.\n\n${JSON.stringify(week)}`,
      },
    ],
  });

  if (response.stop_reason === "refusal" || response.stop_reason === "max_tokens") {
    console.warn("weekly-review: no usable output", response.stop_reason);
    return null;
  }
  const text = response.content
    .filter((b) => b.type === "text")
    .map((b) => (b as { text: string }).text)
    .join("");
  return JSON.parse(text) as ReviewOut;
}
