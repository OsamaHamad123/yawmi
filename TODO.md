# TODO

The v2 plan lives in [`docs/redesign/00-master-plan.md`](docs/redesign/00-master-plan.md)
(details in `05-tech-plan.md`). This file tracks what is still open plus known
stubs and pins.

## Phase 0: health & security (v1.1)
- [ ] Migration that restricts reading `areas` / `roadmap_items` to the owner (sign-ups already disabled).
- [ ] SyncQueue: classify errors (retry 401/429/5xx, drop only permanent ones, dead-letter); don't clear the queue on sign-out while ops are pending.
- [ ] Dates: day math by calendar date, not hours (Egypt DST); `createdAt` in UTC.
- [ ] Today rolls over automatically after midnight / 05:00.
- [ ] Ask for notification permission on first run; monochrome notification icon.
- [x] Release signing from `android/key.properties` (falls back to debug key with a warning). Owner still has to create the keystore: `docs/release.md`.
- [ ] Remove unused `permission_handler`.
- [ ] Local data at rest: encrypt Hive boxes (`HiveAesCipher` + `flutter_secure_storage`) or at least disable backup / add `dataExtractionRules`.
- [ ] CSV export: don't silently fall back to partial cache; escape `= + - @` (formula injection).

## Phase 1: foundation
- [ ] Design tokens (ThemeExtension, light + dark) and component library in `lib/core/design_system/` with golden tests.
- [ ] App icon + splash from the new identity (sprout mark).
- [ ] Bundle Alexandria + IBM Plex Sans Arabic offline; then drop `google_fonts`.
- [ ] Repositories expose `watch` streams so Money / Stats refresh by themselves.

## Phase 2: screens (v2.0 = P0)
- [ ] Onboarding (welcome, account, program start, city, editable goals, notifications).
- [ ] Today v2: time-aware NowCard, prayer strip with states (on time / late / missed / upcoming), habit tiles, no scrolling.
- [ ] Quick-log sheet: expense in 3 seconds (in-app numpad, tap category = save + undo).
- [ ] Week v2: items with progress computed from logs.
- [ ] Weekly check-in (pre-filled from days, a few questions) replacing the spreadsheet.
- [ ] Money v2: monthly limits per category, "how long will it last".
- [ ] Progress tab: stats + roadmap, no wall of zeros.

## Phase 3: logging from outside the app (part of v2.0)
- [ ] "Prayed ✓" action inside the prayer notification.
- [ ] Launcher long-press shortcuts.
- [ ] Home-screen widget (3 sizes).
- [ ] `workmanager` job so notifications stay scheduled even if the app isn't opened.

## Later
- v2.1: focus timer, evening close + tomorrow's task, Ramadan mode, Quran position / khatma, memorisation, income split, debts.
- v2.2: month 4–12 items, year journey, weekly AI summary, monthly review.

## Release & CI follow-ups
- [ ] **Blocks green CI:** `roadmap_item.g.dart`, `task.g.dart`, `weekly_review.g.dart` were committed hand-reformatted and differ from build_runner output, so the new "generated files are up to date" check fails until someone runs `dart run build_runner build --delete-conflicting-outputs` and commits the result.
- [ ] Bump `pubspec.yaml` version to `2.0.0+2` (or higher) before the v2 release; `versionCode` must increase on every installable build. See `docs/release.md`.
- [ ] **Needs a real build check:** `flutter build apk --release` with R8 minify + resource shrinking now on. Verify by hand: scheduled notification fires (also after reboot), workmanager job runs, home widget updates. Add `-keep` rules to `android/app/proguard-rules.pro` if anything breaks.
- [ ] When a notification small icon is added and loaded by name from Dart (e.g. `ic_stat_daab`), add `android/app/src/main/res/raw/keep.xml` with `tools:keep="@drawable/ic_stat_*"`, otherwise resource shrinking removes it in release.
- [ ] CI: `dart format --output=none --set-exit-if-changed lib test`. Deferred on purpose: the first run reformats the whole repo and would conflict with the parallel v2 workstreams. Do it once, in a single commit, after they merge.
- [ ] CI: `flutter test --coverage` + upload lcov + gradual minimum (60% → 75%) on `lib/core/**` and `lib/features/*/domain/**`.
- [ ] CI: golden job (`--tags golden`) uploading failures as artifacts; tag DST tests `tz` so the Cairo job can run only those.
- [ ] CI: design-system guardrail script (screens use only `lib/core/design_system/`).
- [ ] CI: `flutter build appbundle --release --analyze-size` on PRs (unsigned) to catch R8 errors and track size.
- [ ] CI: Supabase `db lint` + migrations on a local stack + pgTAP RLS tests.
- [ ] Release workflow on tag `v*`: sign from GitHub secrets (base64 keystore), `versionCode = run_number`, `--obfuscate --split-debug-info`, upload AAB to Play internal track.
- [ ] Nightly emulator integration test (startup budget for Today; sign-in → log → offline → online).
- [ ] Play policy: in-app account deletion, privacy policy URL, Data safety form, crash reporting (declared).

## Known stubs & pins
- `google_fonts` pinned to ^8 (v9 depends on the new `material_ui` package, whose TextTheme is incompatible with Flutter 3.47). Dependabot ignores its majors.
- `hive_ce_flutter` pinned < 2.5 (2.5+ compiles C via native hooks on Windows hosts, which needs MSVC). Dependabot ignores >= 2.5.
- README screenshots (need a device/emulator session).
- XLSX export (CSV only for now; opens fine in Excel/Sheets).
- Notifications are inexact (no exact-alarm permission): may fire a few minutes late.
