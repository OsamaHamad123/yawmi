# TODO

The v2 plan lives in [`docs/redesign/00-master-plan.md`](docs/redesign/00-master-plan.md)
(details in `05-tech-plan.md`). This file tracks what is still open plus known
stubs and pins. Last reviewed after v2.0.0 (all v2 workstreams merged).

## Phase 0: health & security (v1.1)
- [x] Migration that restricts reading `areas` / `roadmap_items` to the owner (sign-ups already disabled).
- [x] SyncQueue: classify errors (retry 401/429/5xx, drop only permanent ones, dead-letter); don't clear the queue on sign-out while ops are pending.
- [x] Dates: day math by calendar date, not hours (Egypt DST); `createdAt` in UTC.
- [x] Today rolls over automatically after midnight / 05:00.
- [x] Ask for notification permission on first run; monochrome notification icon.
- [x] Release signing from `android/key.properties` (falls back to debug key with a warning). Owner still has to create the keystore: `docs/release.md`.
- [x] Remove unused `permission_handler`.
- [x] Local data at rest: backup disabled via `dataExtractionRules`.
- [x] Local data at rest: encrypt Hive boxes (`HiveAesCipher` + `flutter_secure_storage`), crash-safe migration of old installs (`EncryptedBoxes`).
- [x] CSV export: don't silently fall back to partial cache; escape `= + - @` (formula injection).

## Phase 1: foundation
- [x] Design tokens (ThemeExtension, light + dark) and component library in `lib/core/design_system/` with golden tests.
- [x] App icon + splash from the new identity (sprout mark).
- [x] Bundle Alexandria + IBM Plex Sans Arabic offline; then drop `google_fonts`.
- [x] Drop the now-unused `googleFonts` parameter of `AppTheme.light/dark` and the `googleFonts: false` in tests, once the parallel workstreams are merged.
- [x] Repositories expose `watch` streams so Money / Stats refresh by themselves.

## Phase 2: screens (v2.0 = P0)
- [x] Onboarding (welcome, account, program start, city, editable goals, notifications).
- [x] Today v2: time-aware NowCard, prayer strip with states (on time / late / missed / upcoming), habit tiles, no scrolling.
- [x] Quick-log sheet: expense in 3 seconds (in-app numpad, tap category = save + undo).
- [x] Week v2: items with progress computed from logs.
- [x] Weekly check-in (pre-filled from days, a few questions) replacing the spreadsheet.
- [x] Money v2: monthly limits per category, "how long will it last".
- [x] Progress tab: stats + roadmap, no wall of zeros.

## Phase 3: logging from outside the app (part of v2.0)
- [x] "Prayed ✓" action inside the prayer notification.
- [x] Launcher long-press shortcuts.
- [x] Home-screen widget (3 sizes).
- [x] `workmanager` job so notifications stay scheduled even if the app isn't opened.

## Later
- v2.1: focus timer, evening close + tomorrow's task, Ramadan mode, Quran position / khatma, memorisation, income split, debts.
- v2.2: month 4–12 items, year journey, weekly AI summary, monthly review.

## Release & CI follow-ups
- [x] **Blocks green CI:** `roadmap_item.g.dart`, `task.g.dart`, `weekly_review.g.dart` were committed hand-reformatted and differ from build_runner output, so the new "generated files are up to date" check fails until someone runs `dart run build_runner build --delete-conflicting-outputs` and commits the result.
- [x] Bump `pubspec.yaml` version to `2.0.0+2` (or higher) before the v2 release; `versionCode` must increase on every installable build. See `docs/release.md`.
- [ ] **Needs a real build check:** `flutter build apk --release` with R8 minify + resource shrinking now on. Verify by hand: scheduled notification fires (also after reboot), workmanager job runs, home widget updates. Add `-keep` rules to `android/app/proguard-rules.pro` if anything breaks.
- [ ] When a notification small icon is added and loaded by name from Dart (e.g. `ic_stat_daab`), add `android/app/src/main/res/raw/keep.xml` with `tools:keep="@drawable/ic_stat_*"`, otherwise resource shrinking removes it in release.
- [x] CI: formatting check (hand-written code, 100 columns from `analysis_options.yaml`), after one repo-wide format commit.
- [x] CI: `flutter test --coverage` + upload `coverage/lcov.info` as an artifact.
- [ ] CI: gradual coverage minimum (60% → 75%) on `lib/core/**` and `lib/features/*/domain/**`.
- [ ] CI: golden job (`--tags golden`, excluded from CI for now because Linux renders text differently) uploading failures as artifacts; tag DST tests `tz` so the Cairo job can run only those.
- [x] CI: design-system guardrail `tool/check_design_system.dart` (no `phosphor_flutter` / raw colors in `presentation/`; escape hatch `// ds-allow: <why>`).
- [ ] Guardrail v2: also flag `BorderRadius.circular(<literal>)`, `EdgeInsets.all(<literal>)`, `fontWeight:` (05-tech-plan §3.4), with a shrinking allowlist.
- [x] CI: `flutter build appbundle --release --analyze-size` on PRs (debug-signed, arm64) to catch R8 errors; size JSON uploaded as an artifact.
- [ ] CI: Supabase `db lint` + migrations on a local stack + pgTAP RLS tests.
- [ ] Release workflow on tag `v*`: sign from GitHub secrets (base64 keystore), `versionCode = run_number`, `--obfuscate --split-debug-info`, upload AAB to Play internal track.
- [ ] Nightly emulator integration test (startup budget for Today; sign-in → log → offline → online).
- [x] Play policy: in-app account deletion (Settings → احذف حسابي, RPC `delete_my_account`).
- [x] Applied `supabase/migrations/20261207000400_delete_account.sql`, then test it with a throwaway account (steps in the file).
- [ ] Play policy: account-deletion web link, privacy policy URL, Data safety form, crash reporting (declared).

## Privacy & demo (WS-Q)
- [x] N1 JSON backup (share sheet) + restore (idempotent upsert) in Settings.
- [x] Backup: add WS-P's `receivables`, `recurring_expenses`, `income_allocations` to `BackupFormat.tables` once their migration is applied (conflict key + stable order column).
- [x] A9 demo mode (`--dart-define=DEMO=true`, `docs/demo-mode.md`). README screenshots still to take with it.
- [x] A10 optional biometric app lock (cold start + 5 min in background).
- [ ] **Needs a real device:** app lock prompt on Android 9 and on 8 or lower (local_auth asks for an AppCompat `LaunchTheme` there; ours is `Theme.Light.NoTitleBar`), Hive key in the Keystore survives app update, and the plain→encrypted migration on a phone that has v2.0 data with pending writes.

## Known stubs & pins
- `hive_ce_flutter` pinned < 2.5 (2.5+ compiles C via native hooks on Windows hosts, which needs MSVC). Dependabot ignores >= 2.5.
- README screenshots (need a device/emulator session).
- XLSX export (CSV only for now; opens fine in Excel/Sheets).
- Notifications are inexact (no exact-alarm permission): may fire a few minutes late.

## Friday check-in extras (WS-U)
- [x] Applied `supabase/migrations/20261208000400_checkin_extras.sql` (K1 area counters, K5 wins, G3 body). Until then the writes stay parked on the device and replay on the next start after applying.
- [x] Demo mode: seed a few wins / counters / body rows so the archive screens and the Stats body card show up in screenshots.

## Left after v2.2 (2026-12-05)
- [ ] **On a real phone:** notifications at their times (prayers, 07:30 brief, 21:30 nudge, suhoor in Ramadan, receivables), the home widget, background jobs after reboot, app lock, and the encrypted-cache upgrade over a v2.0 install.
- [ ] I3 in-app AI weekly summary: needs a server-side LLM API key (Edge Function). Skipped; the Friday Claude review covers it for now.
- [ ] Ramadan: shift the 07:30 brief and wind-down to Ramadan times; show the tarawih card on the eve of 1 Ramadan.
- [ ] Comeback week: actually halve the targets on tiles/notifications (today it only shows a hint).
- [ ] Heatmap squares are 16dp (below the 48dp touch rule): add a larger "day details" list for accessibility.
- [ ] Demo mode: seed a monthly review.
