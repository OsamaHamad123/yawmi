# Changelog

All notable changes to Daab (دأب). The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the app uses
[semantic versioning](https://semver.org/) (`version` in `pubspec.yaml`,
`+N` is the Android build number). Releases are tagged `vX.Y.Z`; a demo
build attached to a release is tagged `vX.Y.Z-demo`.

## [Unreleased]
### Added
- Demo data: two fictional hourly clients, three weeks of sessions and a
  running timer.
- README: demo GIF, engineering highlights, fresh screenshots, a download
  button for the demo APK.
- MIT license, changelog, security policy, issue and PR templates.

### Fixed
- Recent work sessions show Arabic-digit dates instead of an ISO key.

## [2.7.2] - 2026-12-06
### Added
- Work timer as a foreground service: full-colour ongoing notification
  with a live chronometer and break / resume / stop & log buttons that work
  with the app closed.
- Hourly "still working?" checks from the second hour, and an 8-hour cap
  for a forgotten timer.

## [2.7.1] - 2026-12-06
### Added
- Ongoing work-timer notification with a stop button.

## [2.7.0] - 2026-12-06
### Added
- Client hours: a timer per hourly client, forgotten hours added by hand,
  unbilled hours and their value, a "billed" mark.
- Daily outreach counter and the three Friday numbers on Week.
- AI prompts read client hours and outreach.

## [2.6.0] - 2026-12-06
### Added
- Income north star on Week; a "minimum day" floor for hard days.
- Tomorrow's task asks "when?" and reminds at that time.
- Targets ease in over the first weeks.

### Fixed
- A `watch()` race in `LocalStore`.

## [2.5.0] - 2026-12-06
### Added
- Claude at the core: nightly plan, nudges, insights, Ask Daab, suggested
  plan changes, voice entry. Jobs run as scheduled agents (`docs/ai/`), not
  API calls from the app.

## [2.4.0] - 2026-12-06
### Added
- AI weekly review button on Week and free-text logging.

## [2.3.1] - 2026-12-06
### Changed
- Exact prayer reminders when "Alarms & reminders" is allowed.

## [2.3.0] - 2026-12-06
### Added
- Day mode, smarter expense sheet, custom habits v2 (weekdays, numeric
  targets), prayer method and place settings, a "travelling?" prompt.
- Notification actions, editable reminder times, widget quick actions in the
  background.
- Screen sweep test: every screen at 1.0/1.3/2.0 text size, light and dark.

### Fixed
- A text overflow at 2x font size.

## [2.2.1] - 2026-12-06
### Changed
- UX wave A: calmer Today order, safer week status, contrast tokens.

## [2.2.0] - 2026-12-05
### Added
- Quran khatma and hifz, Ramadan mode with a Hijri header, custom habits,
  milestones and a comeback week, monthly review, rule-based insights, a
  year heatmap, the Journey view, Friday planning.
- Money v2.1: income split, receivables, work expenses, subscriptions.
- Encrypted Hive cache, app lock, JSON backup, account deletion.
- Demo mode for screenshots.

## [2.0.0] - 2026-12-05
### Added
- v2 redesign as **Daab**: design system, sprout icon, bundled fonts, four
  tabs with quick-log, onboarding, home-screen widget in three sizes.
- Sync queue v2: error classes, backoff, dead letters, ordered replay.
- CI: Cairo-timezone tests, generated-code check, gitleaks, Dependabot.

## [1.0.0] - 2026-12-05
### Added
- First version (Yawmi): Today, This week, Roadmap, Money, Stats, local
  notifications and prayer times, CSV export.

[Unreleased]: https://github.com/OsamaHamad123/yawmi/commits/main
