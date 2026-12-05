# Yawmi (يومي): Osama's personal life OS

Read this whole file before writing code. It is the product spec and the rules for this repo.

## What this is
A private Flutter app (Android first, iOS later) that Osama opens many times a day to:
1. log his day in seconds (5 prayers, Quran pages, gym, sleep/wake, focus sessions, English minutes, expenses),
2. see **only this week's tasks** from his 12-month development plan (10 life areas, written by expert coaches, in `docs/roadmaps/*.md` and seeded into Supabase),
3. get notifications so he never forgets to log.

It also doubles as his public **portfolio/showcase project** ("Flutter + AI developer"), so code quality, architecture, README and screenshots matter. No personal data or secrets may ever be committed.

The user (Osama) is a Flutter dev who knows Clean Architecture + Cubit but has relied on AI a lot. When you make a non-obvious decision, explain it in 1–2 lines in the commit message or PR description so he learns from it.

Language of the UI: **Arabic, RTL** (Levantine/Egyptian-friendly wording, short). Code, comments, commits: English.

## Stack (use these unless there's a strong reason not to)
- Flutter stable (latest), Dart 3, null-safety
- Architecture: **feature-first Clean Architecture** (`lib/features/<feature>/{data,domain,presentation}`), `lib/core/` for shared stuff
- State: `flutter_bloc` (Cubit), DI: `get_it`, routing: `go_router`
- Backend: `supabase_flutter` (project below)
- Models: `freezed` + `json_serializable`
- Local cache: `hive_ce` (or `drift` if you prefer) for offline-first; optimistic UI updates, sync in background
- Notifications: `flutter_local_notifications` + `timezone` (+ `flutter_timezone`)
- Prayer times: `adhan` / `adhan_dart` package, **Egyptian General Authority** calculation method, Cairo coordinates by default (30.0444, 31.2357), setting to change city
- Fonts: bundled assets in `assets/fonts/` (Alexandria + IBM Plex Sans Arabic, OFL); no `google_fonts`, works offline
- Charts: `fl_chart`
- Home-screen widget: `home_widget` (Android, 3 sizes; native views in `android/app/src/main/kotlin/.../widget/`)

## Supabase
- Project: `yawmi` (ref `ufacvxatxnxuyrzpewfr`, region eu-central-1)
- URL: `https://ufacvxatxnxuyrzpewfr.supabase.co`
- Publishable key: stored only in `env/dev.json` (gitignored), never in git
  - Publishable keys are safe in a client app, but still keep them out of git: put them in `env/dev.json` (gitignored) and load with `--dart-define-from-file=env/dev.json`. Commit `env/example.json` with placeholders.
- Schema is **already applied** (see `supabase/migrations/20261205000100_init_schema.sql`). RLS = each user sees only their own rows; `areas` and `roadmap_items` are readable by any signed-in user.
- **Still to apply:** `supabase/migrations/20261205000300_seed_roadmap.sql` (345 roadmap items from the expert plans). Apply it with the Supabase MCP `apply_migration` tool if you have it, or `supabase db push` with the CLI linked to the project, or ask Osama to paste it into the Supabase SQL editor. Verify afterwards: `select area_id, kind, count(*) from roadmap_items group by 1,2;`
- Auth: email + password, single user. Show a minimal sign-up/sign-in screen on first run, then stay signed in. A `profiles` row is created automatically by trigger.

### Tables (summary)
- `profiles(user_id, display_name, program_start date default 2026-12-06, city, usd_egp_rate)`
- `areas(id, name_ar, sort, phase_start, color)`: 10 areas: religion, health, money, discipline, business, english, tech, personality, network, content
- `roadmap_items(id, area_id, kind week|month|milestone, period, title, how, done_criteria, extra, sort)`: `period` = week number (1..13) for kind=week, month number (4..12) for kind=month
- `item_progress(user_id, item_id, status todo|doing|done, updated_at)`
- `tasks(id, user_id, area_id, week_start, title, details, done, done_at, source user|claude)`: free tasks; Claude adds some at the Friday review
- `days(user_id, date, fajr, dhuhr, asr, maghrib, isha, quran_pages, gym, sleep_at, wake_at, focus_sessions, english_minutes, note)`: one row per day, upsert
- `expenses(id, user_id, date, amount, currency EGP|USD, category food|coffee|transport|subs|wife|clothes|outing|tools|other, note)`
- `income(id, user_id, date, amount, currency, source friend|own_client|retainer|hourly|other, note)`
- `weekly_reviews(user_id, week_start, summary, wins, next_focus, written_by)`: written by Claude on Fridays; show it on the Week screen

## Program logic
- Program week = `floor((today - program_start) / 7) + 1`. Weeks start on **Sunday** (program_start = Sunday 2026-12-06).
- Phase = week 1–4 → 1, 5–8 → 2, 9+ → 3.
- An area is **active** when `phase >= areas.phase_start`. Inactive areas are hidden from "This week" (still visible in Roadmap, greyed, "starts in phase N").
- After week 12: show the matching `kind='month'` items (month = 3 + ceil((week-12)/4)), roughly.
- **Sleep belongs to the logical day**: pressing "going to sleep" before 05:00 writes `sleep_at` on the previous date.

## Screens (bottom nav, RTL)
1. **اليوم (Today)**: the main screen, must open in < 1s from cache.
   - Date header with prev/next day arrows (can edit yesterday).
   - Prayer row: 5 large tappable buttons (الفجر الظهر العصر المغرب العشاء), each shows its computed time; highlight the next prayer; tapped = filled.
   - Habits: Quran pages stepper (−/+), Gym toggle, "صحيت هلأ" / "رايح أنام" buttons + editable time pickers, focus sessions stepper, English minutes stepper (only show the last two when their area is active).
   - Quick expense: big numeric field + EGP/USD toggle + category chips (tap chip = save), optional note, today's list with delete + undo snackbar, today's total.
2. **هالأسبوع (This week)**: program week number + phase, this week's roadmap items grouped by active area (card shows title; expand → "كيف بالضبط" + "علامة الإنجاز"), 3-state status chip; free tasks for this week (add/check); Claude's weekly review card if present; progress ring "X/Y done".
3. **الخطة (Roadmap)**: list of 10 areas with color, progress %, phase badge → area detail: 12-week timeline, months 4–12, milestones, each with status.
4. **الفلوس (Money)**: last 30 days totals (EGP, USD), bars by category, income list + add income, simple "salary" view: income this month vs spend.
5. **الإحصائيات (Stats)**: last 7/30 days: prayers on time %, Quran pages, gym count, sleep/wake times line chart, streaks.
6. **الإعدادات (Settings)** (from an icon on Today): program start, city/prayer method, notification toggles + times, exchange rate, export (CSV/XLSX of days, expenses, income via share sheet so he can save to Drive/Excel), sign out.

## Notifications (local, rescheduled daily on app start + via a daily job)
- Prayer reminders at each computed prayer time (toggle per prayer).
- 07:30 morning brief: today's main task (from last night's Tomorrow card) + gym day or not + tonight's sleep target; falls back to the count of open tasks this week.
- 21:30 nudge: names what is still missing today (prayers whose time came, Quran, the Tomorrow card); skipped when nothing is. Tapping it opens the evening ritual.
- Wind-down 1h before target sleep (22:00 by default): "ابدأ تطفي الشاشات".
- Friday 10:00 "وقت المراجعة الأسبوعية".
- Ramadan mode: suhoor reminder 45 min before Fajr (ids 8000..8099, part of the daily plan); Maghrib is titled as iftar.
- Focus timer (ids 6000/6001) and receivable reminders (7000..7099) are scheduled by their features and survive `rescheduleAll` (`NotificationIds.keepOnReschedule`).
- Anti-nag (`lib/features/notifications/domain/anti_nag.dart`): a daily reminder ignored several days in a row offers "نخففه؟" (turn off / move / keep).
Android 13+: request POST_NOTIFICATIONS; use exact alarms only where allowed, inexact is fine otherwise.

## Visual identity
v2 identity, decided 2026-12-05. Full spec: `docs/redesign/04-brand.md`; plan: `docs/redesign/00-master-plan.md`.
- Name: **دأب / Daab** (steady, unbroken persistence). The repo, package name and `applicationId` stay `yawmi` so existing installs keep working; only user-facing names change.
- Mark: **the sprout** (direction C, `docs/redesign/brand/icon-c-sprout.svg`): an amber leaf on a paper-white stem over a ground line, on indigo. The 5-prayer dial (direction B) is a UI element on Today, not the logo.
- Colors ("night to Fajr"): primary indigo `#3B3F9E` (dark `#A9ADFF`), icon background `#2C2F7E`, accent amber `#E9A23B` (dark `#F2B65A`) used only to mean "now / today" and never as text on light backgrounds, paper `#F6F4EF` (dark bg `#0F1117`), surface `#FFFFFF` (dark `#171A23`), ink `#14171F` (dark `#ECEEF3`). Semantic and life-area colors: see 04-brand.md.
- Fonts: Alexandria (headings, big numbers) + IBM Plex Sans Arabic (UI text). Arabic-Indic digits everywhere via `arNum` (`lib/core/l10n/digits.dart`).
- Icons: Phosphor (Regular; Fill when active). Haptics, no sounds. Motion 120/200/320 ms.
- Touch targets ≥ 48dp (56–64dp for frequent actions). Light + dark themes. Design tokens + components live in `lib/core/design_system/`; screens use only those.

## Milestones (build in this order, commit after each, keep the app runnable)
1. **M0 Setup**: `flutter create`, folder structure, lints (`very_good_analysis` or `flutter_lints` strict), env handling, git init, GitHub repo (public, name `yawmi`, use `gh repo create`), README skeleton, CI (GitHub Actions: analyze + test).
2. **M1 Auth + Today**: sign in, Today screen full logging (days + expenses) with optimistic updates and offline cache. Apply the seed migration.
3. **M2 Week + Roadmap**: week calc, active areas, item status, free tasks, weekly review card.
4. **M3 Notifications + prayer times**.
5. **M4 Money + Stats + Export**.
6. **M5 Polish**: identity, icon, splash, dark mode, empty/loading/error states, README with screenshots + architecture diagram, `flutter build apk --release` so Osama can install it tonight.
7. Later: home-screen widget (log prayer / expense without opening the app), weekly AI summary.

## Rules
- `flutter analyze` must be clean and the app must build after every milestone. Add Cubit tests (`bloc_test`) for Today and Week at least.
- Never commit secrets, `env/dev.json`, keystores, or personal data. Add them to `.gitignore` first.
- Keep files small and readable; no god-widgets. Repository interfaces in `domain`, Supabase implementations in `data`.
- All user-facing strings in Arabic, centralized (e.g. `lib/core/l10n/strings_ar.dart` or ARB).
- Dates: use local date (Africa/Cairo), never `toUtc()` for date keys.
- Don't over-engineer: this must ship tonight. If something is slow to build, stub it and note it in `TODO.md`.

## Reference projects (study, don't copy wholesale)
Write our own code. Learn from these (all MIT-licensed) and credit them in the README:
- **Habitonic** (github.com/iamnijat/habitonic): same stack (Clean Architecture + flutter_bloc + Hive + Freezed + get_it + GitHub Actions). Use as a reference for folder layout and layering.
- **Aya** (offline-first Islamic Flutter app, Arabic RTL, many prayer calculation methods): reference for prayer times, adhan notifications, and Arabic RTL UI.
- **adhan** Dart package: the prayer-times calculation itself.
- **Coinsight** (Flutter + Supabase personal finance): reference for the Money screen.
Do NOT use code from non-commercial/share-alike licensed projects (e.g. Adati is CC BY-NC-SA). Check a repo's LICENSE before borrowing any snippet.

## Context
- **Read `docs/CONTEXT.md` first**: who Osama is, why this app exists, and the decisions already made.
- Osama's full development plan (10 areas, written by expert agents) is in `docs/roadmaps/01.md` … `10.md`. Area order: 01 religion, 02 health, 03 money, 04 discipline, 05 business, 06 english, 07 tech, 08 personality, 09 network, 10 content.
- A Claude assistant (in claude.ai) also reads this Supabase project on Fridays to write `weekly_reviews` and add `tasks` (source='claude'). Keep the schema stable; if you must change it, add a new migration file, don't edit old ones.
