# UX audit and plan (2026-12-06)

Four read-only reviews of v2.2 (input friction, accessibility, flexibility, IA/visual),
merged into one plan. Paths are relative to the repo root.

## The diagnosis in one line
The building blocks are good (undo toasts, DS components with semantics, reduce-motion,
own number pad), but v2.1/v2.2 piled cards onto Today and the targets chosen in
onboarding never reach the app. "Log your day in seconds" is slipping.

## Wave A: quick wins (all S, ~1-2 days)

Correctness first:
- [x] Catch-up prayers are saved as *late* because "late" is decided at tap time
      (`today_cubit.dart:386-389`). Past prayer logged later = on time, undo toast offers "متأخرة؟".
- [x] Onboarding targets are ignored: `TodayTargets` is a const default (gym Sun/Tue/Thu,
      bed 23:00) in `now_suggestion.dart:82-87`, `today_cubit.dart:49`, `notification_plan.dart:57`.
      Build it from one targets source; Quran tile shows progress against the target.
- [x] "أهدافي" section in Settings reusing the onboarding step widgets.
- [x] Comeback week really halves targets: `TodayTargets.scaled(0.5)` (`comeback.dart:28`).

Flow:
- [x] NowCard first on Today; at most one message card per day (comeback / milestone / anti-nag)
      (`today_page.dart:127-131`).
- [x] Week item status: long-press = done, no silent wrap done → todo (`item_status.dart:8`).
- [x] Wake tile stays until filled; "usual time" chip (`today_cubit.dart:282`, `time_sheet.dart:83`).
- [x] Focus goal pre-filled with today's main task (`focus_setup_view.dart:64`).
- [x] Widget +page and gym save in the background like prayers (`DaabWidgets.kt:79-81`).
- [x] One home per destination: monthly review (`week_page.dart:87,124`, `stats_page.dart:100`),
      settings only from Today; push `/roadmap` instead of `go` (`week_page.dart:115`).
- [x] Morning/evening notification times editable; wind-down = bedtime − 1h.

Accessibility:
- [x] Tokens `accentStroke` (light ~#A86F12) and `outlineStrong` (~#8F8A80): light amber is
      2.17:1, outline 1.74:1 (`palette.dart`). Bright amber stays for fills.
- [x] `test/design_system/contrast_test.dart`: every light/dark pair, text ≥4.5, UI ≥3.
- [x] Quick-log grid overflows at ~1.5x text (`quick_log_sheet.dart:61` fixed 96dp extent).
- [x] `DsChip` long-press exposed to TalkBack (`expense_sheet.dart:136`, `ds_chip.dart:84`).
- [x] Check-in back arrow direction in RTL (`checkin_page.dart:62`), verify on device.
- [x] `DsHabitTile` `toggled: done` (not null); "now" in the label when highlighted.
- [x] `ExcludeSemantics` on the quick-log nav icon (`home_shell.dart:116`).
- [x] Gym tile text value in title style, not display numerals; number separators on Money.

## Wave B: Today rework + flexibility (M, ~1 week)
- [x] **Today budget**: NowCard → prayers → max 6 habit tiles → one-line expense row.
      Main task + reflection move to the evening ritual; Ramadan replaces a tile, not a card.
- [x] **Three-state tiles** (empty / partial ring / goal met fill) for habits, chips, prayers
      (`habit_grid.dart:82,151,174` mark "done" at > 0).
- [x] **Tile visibility**: auto (phase) / always / hidden, device-only setting.
- [x] **Day mode** on `days` (normal / light / travel / sick / off): scaled targets, streaks
      and anti-nag pause, travel hint. Needs a new migration (`day_mode` column).
- [x] **Smarter expense sheet**: 3 "usual" one-tap buttons by time of day, categories sorted
      by use, remember last currency, category labels/hide on device.
- [x] **Quran tap = your usual session size** (mode of last 7 days), "+٥ بدل؟" in the toast.
- [x] **Notification actions**: wind-down "رايح أنام", 21:30 nudge "+صفحة" / "صليت".
- [x] **Progress screen segments**: ملخّص · الجسم · السنة, period toggle pinned.
- [x] **`DsScreen` scaffold** + one primary button per screen; guardrail catches raw
      `SizedBox`/`EdgeInsets` numbers and `GestureDetector(` outside the design system.
- [x] **Heatmap a11y**: per-week semantics or list view, live-region summary, legend text.
- [x] **Screen sweep test** at text scale 1.0 / 1.3 / 2.0, light + dark, + `meetsGuideline`.
- [x] Settings regrouped: الحساب → أهدافي → اليوم → الصلاة → التنبيهات → رمضان → الفلوس → البيانات.

## Wave C: big bets (L, pick after real use)
- [x] **Nightly 30-second catch-up**: swipe-card stack of everything unlogged today
      (opened by the 21:30 nudge).
- [x] **One-line entry**: "قهوة ٤٥", "٥ صفحات", "صحيت ٦" parsed on device. *Voice: not yet (needs a speech plugin).*
- [x] **Detect, then confirm**: wake from the first app open after Fajr as a one-tap NowCard chip.
      *Sleep from last screen-off: not yet (needs native code).*
- [x] Prayer: selectable method, ~55 cities + custom coordinates, "مسافر؟" on timezone change. *GPS: not yet (needs a location plugin).*
- [x] Custom habits: weekdays bitmask (e.g. Friday al-Kahf), numeric target, cap 5.
- [x] Ramadan profile with its own brief / wind-down / bedtime; day boundary hour as a setting.

## Keep opinionated (do not make configurable)
Sunday week start and the Thursday–Saturday check-in window (Claude's Friday review depends on
`week_start`), phase rules (with the per-tile override), default times and Cairo/Egyptian method.

## Customization model
- Goals (synced, read by reviews): `profiles.targets jsonb`, new migration; onboarding and
  Settings write the same object.
- Phone settings (device-only, `settings` box): notification times, tile visibility, Ramadan,
  city/method, haptics, category labels.
- Daily state: `days.day_mode`.
- One scaling function `TodayTargets.scaled(f)` for comeback, light day and sick day.
