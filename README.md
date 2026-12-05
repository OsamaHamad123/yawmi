# دأب · Daab

[![CI](https://github.com/OsamaHamad123/yawmi/actions/workflows/ci.yml/badge.svg)](https://github.com/OsamaHamad123/yawmi/actions/workflows/ci.yml)

**دأب** (Daab) means steady, unbroken persistence. It's a personal "life OS" for
Android, built with Flutter: log your whole day in a few taps, see only
**this week's** steps of a 12‑month plan, and get gentle reminders so nothing
slips. Arabic, RTL, offline‑first.

> The repository, Dart package and Android `applicationId` keep the original
> name `yawmi` so existing installs keep updating; only the user‑facing name
> changed in v2.

## Screenshots
<!-- TODO: add light/dark screenshots of Today, Week, Money, Progress. -->
_Coming soon._

## Features
| Area | What it does |
|---|---|
| **اليوم** Today | 5 prayer buttons with computed times (next one highlighted), Quran / gym / sleep / wake / focus / English logging, quick expense (type amount → tap category), undo |
| **الأسبوع** Week | Program week + phase, this week's plan items for active life areas with a 3‑state status, free tasks, weekly review card, progress ring |
| **الخطة** Roadmap | Life areas with progress and phase, per‑area timeline (weeks, months, milestones) |
| **الفلوس** Money | 30‑day totals per currency, spend by category, income vs spend this month, income log |
| **الإحصائيات** Stats | 7/30‑day prayers %, Quran, gym, sleep/wake chart, streaks |
| Settings | Program start, city (prayer times), notification toggles/times, exchange rate, CSV export, sign out |

Local notifications: prayer times, a morning "what's on today", an evening
"you didn't log" (cancelled once you log), wind‑down, and a weekly review.

**Coming in v2** (see [`docs/redesign/`](docs/redesign/00-master-plan.md)):
a "what now?" card on Today, a 3‑second quick‑log sheet, logging from
notifications / launcher shortcuts / a home‑screen widget, a weekly check‑in,
monthly budgets, and a forgiving "never miss twice" streak model.

## Architecture
Feature‑first Clean Architecture. Each feature owns its `domain` (entities +
repository interfaces, pure Dart), `data` (Supabase + Hive implementations)
and `presentation` (Cubits + widgets); shared code lives in `lib/core/`.

```
lib/
  core/            theme / design system, DI, router, storage (Hive), sync
                   queue, program calendar, prayer times, l10n (Arabic)
  features/<name>/
    domain/        entities + repository interfaces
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
  N[Local notifications<br/>+ background jobs] -->|read| H
```

**Offline‑first writes:** repositories update the Hive cache first
(optimistic UI), then queue the Supabase write in a persisted `SyncQueue`
that replays on app start / resume / every minute. Today renders its first
frame from the cache, so it opens instantly even with no network.

## Tech stack
| Concern | Choice |
|---|---|
| UI | Flutter (Dart 3), Material 3 + own design system, Arabic RTL |
| State / DI / routing | `flutter_bloc` (Cubit) · `get_it` · `go_router` |
| Backend | Supabase (email auth, Postgres, Row Level Security) |
| Offline cache | `hive_ce` + a persisted sync queue |
| Models | `freezed` + `json_serializable` |
| Prayer times | `adhan` (Egyptian General Authority method) |
| Notifications | `flutter_local_notifications` + `timezone`, `workmanager` |
| Charts | `fl_chart` |
| Fonts | Alexandria + IBM Plex Sans Arabic, bundled in `assets/fonts/` (work offline) |
| Tests | `flutter_test`, `bloc_test`, `mocktail` |
| CI | GitHub Actions: analyze, tests (UTC + Africa/Cairo), generated‑code check, gitleaks, Dependabot |

## Run it
Requires Flutter 3.47.2 (the version CI uses).

```bash
cp env/example.json env/dev.json   # fill in your Supabase URL + publishable key
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run --dart-define-from-file=env/dev.json
```

Tests: `flutter test`. Database schema: `supabase/migrations/`.

Release build (signing, versioning, R8): see [`docs/release.md`](docs/release.md).

```bash
flutter build apk --release --dart-define-from-file=env/dev.json
```

## Data & privacy
No secrets or personal data live in this repo: `env/*.json`, keystores and
`key.properties` are gitignored, CI scans every push with gitleaks, and the
personal plan content (roadmap seed data, planning docs) is kept out of the
public repository. Each user can only read their own rows (Supabase RLS).

## Credits (MIT‑licensed references, studied, not copied)
- [Habitonic](https://github.com/iamnijat/habitonic): layering and folder layout
- Aya (offline Islamic app): prayer‑times and RTL UI ideas
- [adhan‑dart](https://pub.dev/packages/adhan): prayer‑times calculation
- Coinsight (Flutter + Supabase finance): Money screen ideas

### Fonts
Bundled unmodified under the [SIL Open Font License 1.1](https://openfontlicense.org); the license texts sit next to the files and appear on the app's licenses page.
- [Alexandria](https://fonts.google.com/specimen/Alexandria) © 2022 The Alexandria Project Authors: `assets/fonts/alexandria/OFL.txt`
- [IBM Plex Sans Arabic](https://fonts.google.com/specimen/IBM+Plex+Sans+Arabic) © 2017 IBM Corp.: `assets/fonts/ibm_plex_sans_arabic/OFL.txt`
