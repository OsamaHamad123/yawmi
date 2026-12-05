# يومي · Yawmi

A personal "life OS" for Android, built with Flutter: log your day in seconds
(5 prayers, Quran, gym, sleep, focus, English, expenses), see only **this
week's** tasks from a 12‑month plan, and get gentle reminders so you never
forget to log. Arabic, RTL, offline‑first.

## Features
| Tab | What it does |
|---|---|
| **اليوم** Today | 5 prayer buttons with computed times (next one highlighted), Quran / gym / sleep / wake / focus / English logging, quick expense (type amount → tap category), undo |
| **هالأسبوع** This week | Program week + phase, this week's plan items for active areas with a 3‑state status, free tasks, AI weekly review card, progress ring |
| **الخطة** Roadmap | 10 life areas with progress and phase, per‑area timeline (weeks, months, milestones) |
| **الفلوس** Money | 30‑day totals per currency, spend by category, income vs spend this month, income log |
| **الإحصائيات** Stats | 7/30‑day prayers %, Quran, gym, sleep/wake chart, streaks |
| Settings | Program start, city (prayer times), notification toggles/times, USD rate, CSV export, sign out |

Local notifications: prayer times, 07:30 "what's on today", 21:30 "you didn't log" (cancelled once you log), wind‑down, Friday review.

> Screenshots: coming soon.

## Stack
Flutter (Dart 3) · feature‑first Clean Architecture · `flutter_bloc` (Cubit) ·
`get_it` · `go_router` · Supabase (auth + Postgres + RLS) · `hive_ce` offline
cache · `freezed` / `json_serializable` · `adhan` (prayer times, Egyptian
General Authority method) · `flutter_local_notifications` · `fl_chart`.

## Architecture
```
lib/
  core/            shared: theme, DI, router, storage (Hive), sync queue,
                   program calendar, prayer times, l10n (Arabic strings)
  features/<name>/
    domain/        entities + repository interfaces (pure Dart)
    data/          Supabase + Hive implementations
    presentation/  Cubits + widgets
```
```mermaid
flowchart LR
  UI[Page / widgets] -->|calls| C[Cubit]
  C -->|interface| R[(Repository<br/>domain)]
  R -.implemented by.-> D[Supabase repo<br/>data]
  D -->|1. write now| H[(Hive cache)]
  D -->|2. enqueue| Q[SyncQueue<br/>persisted]
  Q -->|replay: start / resume / 1 min| S[(Supabase<br/>Postgres + RLS)]
  D -->|refresh| S
  H -->|instant first frame| C
```

**Offline‑first writes:** repositories update the Hive cache first
(optimistic UI), then queue the Supabase write in a persisted `SyncQueue`
that replays on app start / resume / every minute.

## Run it
```bash
cp env/example.json env/dev.json   # fill in your Supabase URL + publishable key
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run --dart-define-from-file=env/dev.json
```
Database schema: `supabase/migrations/`.

## Data & privacy
No secrets or personal data live in this repo: `env/*.json` is gitignored,
and the personal plan content (roadmap seed data, planning docs) is kept out
of the public repository.

## Credits (MIT‑licensed references, studied, not copied)
- [Habitonic](https://github.com/iamnijat/habitonic): layering and folder layout
- Aya (offline Islamic app): prayer‑times and RTL UI ideas
- [adhan‑dart](https://pub.dev/packages/adhan): prayer‑times calculation
- Coinsight (Flutter + Supabase finance): Money screen ideas
