// Free-text logging (AI track, step 2).
//
// The (+) sheet reads short lines on the device first ("قهوة ٤٥",
// "صليت العصر"). When that parser gives up, the app sends the line here and
// Claude turns it into the same small set of log actions:
//   "صرفت ١٢٠ على غدا وشاي وقرأت ٣ صفحات" ->
//   [{kind:"expense", amount:120, category:"food"}, {kind:"quran", pages:3}]
//
// Nothing is written here: the app saves the actions through its normal
// path (cache + sync + undo), so this function needs no database access.
// It still requires a signed-in user so the endpoint isn't an open proxy.
//
// Secret: ANTHROPIC_API_KEY (dashboard > Edge Functions > Secrets).

import Anthropic from "npm:@anthropic-ai/sdk";
import { createClient } from "npm:@supabase/supabase-js@2";

// A small, fast model: this is a short extraction the user waits on.
const MODEL = "claude-haiku-5-5";
const MAX_CHARS = 300;

const PRAYERS = ["fajr", "dhuhr", "asr", "maghrib", "isha"];
const CATEGORIES = [
  "food",
  "coffee",
  "transport",
  "subs",
  "wife",
  "clothes",
  "outing",
  "tools",
  "other",
];

// Flat object per action (structured outputs keep it simple): fields that
// don't apply to a kind are null.
const ENTRY_SCHEMA = {
  type: "object",
  properties: {
    entries: {
      type: "array",
      items: {
        type: "object",
        properties: {
          kind: { type: "string", enum: ["expense", "quran", "wake", "sleep", "gym", "prayer"] },
          amount: { type: ["number", "null"] },
          currency: { anyOf: [{ type: "string", enum: ["EGP", "USD"] }, { type: "null" }] },
          category: { anyOf: [{ type: "string", enum: CATEGORIES }, { type: "null" }] },
          note: { type: ["string", "null"] },
          pages: { type: ["integer", "null"] },
          time: { type: ["string", "null"] },
          prayers: { type: "array", items: { type: "string", enum: PRAYERS } },
          late: { type: "boolean" },
        },
        required: [
          "kind",
          "amount",
          "currency",
          "category",
          "note",
          "pages",
          "time",
          "prayers",
          "late",
        ],
        additionalProperties: false,
      },
    },
  },
  required: ["entries"],
  additionalProperties: false,
};

const SYSTEM = `You turn one short line a user typed into a habit-tracking app
("دأب") into log actions. The line is usually Arabic (Egyptian/Levantine,
often informal, may mix English or use Arabic-Indic digits).

Kinds:
- expense: money spent. amount (number), currency "EGP" unless dollars are
  meant ("$", "دولار", "usd"), category from the list (coffee, food incl.
  groceries/meals, transport incl. uber/fuel, subs = subscriptions, wife =
  for the user's wife, clothes, outing, tools = work tools/software, else
  other). note: a few words of what it was, only when category is "other".
  Several items with one total = one expense; separate amounts = separate
  expenses.
- quran: pages read (pages, integer > 0). A juz is 20 pages.
- wake / sleep: woke up / went to sleep. time "HH:MM" 24h if a time is
  given, else null (= now). Read "٦" in the morning as 06:00 for wake;
  for sleep pick the likely night hour (12 -> 00:00, 11 -> 23:00).
- gym: went to the gym / worked out.
- prayer: prayed. prayers: the named prayers ([] = the one due now). late:
  true if they say it was late / qada.

Unused fields are null ([] / false for prayers / late). Return
{"entries": []} if the line is not something to log here (income, tasks,
questions, chit-chat). Never invent amounts or times.`;

Deno.serve(async (req) => {
  if (req.method !== "POST") return json({ error: "POST only" }, 405);

  const auth = req.headers.get("Authorization");
  if (!auth) return json({ error: "unauthorized" }, 401);
  const db = createClient(Deno.env.get("SUPABASE_URL")!, Deno.env.get("SUPABASE_ANON_KEY")!, {
    global: { headers: { Authorization: auth } },
  });
  const { data: user, error } = await db.auth.getUser(auth.replace(/^Bearer /, ""));
  if (error || !user.user) return json({ error: "unauthorized" }, 401);

  const body = (await req.json().catch(() => ({}))) as { text?: unknown; now?: unknown };
  const text = typeof body.text === "string" ? body.text.trim().slice(0, MAX_CHARS) : "";
  if (!text) return json({ entries: [] });
  const now = typeof body.now === "string" ? body.now.slice(0, 32) : "";

  try {
    const client = new Anthropic(); // ANTHROPIC_API_KEY from the function's secrets
    const response = await client.messages.create({
      model: MODEL,
      max_tokens: 1024,
      system: SYSTEM,
      output_config: { format: { type: "json_schema", schema: ENTRY_SCHEMA } },
      messages: [
        {
          role: "user",
          content: `Local time now: ${now || "unknown"}\nLine: ${text}`,
        },
      ],
    });
    if (response.stop_reason === "refusal" || response.stop_reason === "max_tokens") {
      return json({ entries: [] });
    }
    const out = response.content
      .filter((b) => b.type === "text")
      .map((b) => (b as { text: string }).text)
      .join("");
    return json(JSON.parse(out));
  } catch (e) {
    console.error("parse-entry failed", e);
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
