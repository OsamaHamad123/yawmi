import 'dart:async';
import 'dart:math' as math;

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import '../../../core/models/day_log.dart';
import '../../../core/models/day_mode.dart';
import '../../../core/models/expense.dart';
import '../../../core/models/money_enums.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/program/area.dart';
import '../../../core/program/areas_repository.dart';
import '../../../core/program/program_calendar.dart';
import '../../../core/time/day_clock.dart';
import '../../../core/utils/dates.dart';
import '../../focus/domain/focus_ramp.dart';
import '../../notifications/domain/notification_scheduler.dart';
import '../../profile/domain/profile_repository.dart';
import '../../ramadan/domain/ramadan_day.dart';
import '../../ramadan/domain/ramadan_prefs.dart';
import '../domain/day_repository.dart';
import '../domain/day_ritual.dart';
import '../domain/english_check.dart';
import '../domain/expense_repository.dart';
import '../domain/now_suggestion.dart';
import '../domain/prayer_status.dart';
import '../domain/today_tile_prefs.dart';
import 'today_state.dart';

/// Result of logging a prayer from the NowCard / a shortcut.
typedef PrayerLogResult = ({PrayerWindow window, bool alreadyLogged});

/// Drives the Today screen: one day's log + its expenses, plus what the
/// NowCard suggests and the state of each prayer pill.
///
/// Every action is optimistic: emit the new state first, then persist
/// (cache + sync queue). The UI never waits for the network.
///
/// One instance lives for the whole session (lazy singleton): the Today
/// page and the shell's quick-log sheets share it, so a "+1 page" from the
/// (+) button shows on the page at once.
class TodayCubit extends Cubit<TodayState> {
  // Private named params (Dart 3.10+): callers still write `days:` etc.
  TodayCubit({
    required this._days,
    required this._expenses,
    required this._profile,
    required this._areas,
    required this._prayers,
    required this._notifications,
    this._targets = _defaultTargets,
    DateTime Function()? clock,
    DayClock? dayClock,
    Stream<DateTime>? dayUpdates,
    ShutdownLog? shutdown,
    this._mainTaskIdeas,
    this._onQuranPages,
    this._ramadanPrefs,
    this._firstOpenAfterFajr,
    this._tilePrefs,
    this._onTomorrowSlot,
  }) : // Injectable "now" so tests can be 02:00 or 23:00 on demand.
       _clock = clock ?? DateTime.now,
       _shutdown = shutdown ?? InMemoryShutdownLog(),
       super(TodayState.initial(Dates.dateOnly((clock ?? DateTime.now)()))) {
    // Day rollover while open / on resume (see _rollOver).
    _daySub = dayClock?.changes.listen((_) => _rollOver());
    // "صلّيت ✓" from a notification wrote the cache behind our back.
    _updatesSub = dayUpdates?.listen(_onExternalUpdate);
  }

  StreamSubscription<DayInfo>? _daySub;
  StreamSubscription<DateTime>? _updatesSub;

  /// The logical date at the last check; Today follows the day only if the
  /// user was looking at it (not at an older date they navigated to).
  DateTime? _lastLogical;

  final DayRepository _days;
  final ExpenseRepository _expenses;
  final ProfileRepository _profile;
  final AreasRepository _areas;
  final PrayerTimesService _prayers;
  final NotificationScheduler _notifications;

  /// The personal targets for a date (onboarding / Settings, halved in a
  /// comeback week), read on every derive so a Settings change shows on the
  /// next tick.
  final TodayTargets Function(DateTime date) _targets;
  static TodayTargets _defaultTargets(DateTime _) => const TodayTargets();
  final DateTime Function() _clock;
  final ShutdownLog _shutdown;
  final List<String> Function(DateTime date)? _mainTaskIdeas;

  /// Saves when tomorrow's main task gets done (the ritual's "إمتى؟"); the
  /// reschedule after the ritual turns it into a reminder.
  final Future<void> Function(DateTime day, MainTaskSlot? slot)? _onTomorrowSlot;

  /// Told how many pages a day's Quran count moved (+N / −N), so the
  /// khatma position (F5) follows the stepper. Null when not wired.
  final Future<void> Function(int delta)? _onQuranPages;

  /// Hijri offset + Ramadan mode (F3/F4), read on every derive so a
  /// Settings change shows on the next tick. Null = feature not wired
  /// (tests): no Hijri line, never Ramadan.
  final RamadanPrefs Function()? _ramadanPrefs;

  /// "Detect, then confirm" (wave C): the first app open of today at or
  /// after [fajr] (device-only; may record `now` as that open). Null = not
  /// wired: the wake card asks without a guess.
  final DateTime? Function(DateTime now, DateTime fajr)? _firstOpenAfterFajr;

  /// Per-tile visibility (device-only setting), re-read on every derive.
  /// Null = not wired (tests): every tile on auto.
  final TodayTilePrefs Function()? _tilePrefs;
  static const _uuid = Uuid();

  /// Before the areas cache is filled, assume both start in phase 2
  /// (matches the seeded plan) rather than showing them too early.
  static const _fallbackPhaseStart = 2;

  DateTime get _today => Dates.dateOnly(_clock());

  /// The cubit's clock (widgets format "أذّن من ١٢ د" against it).
  DateTime now() => _clock();

  /// The date a quick log (from the (+) sheet, a shortcut) writes on: the
  /// date on screen if it is the live day, else the logical "now" date.
  DateTime get liveDate => state.live ? state.date : Dates.logicalDate(_clock());

  /// Synchronous first paint from cache, then a network refresh.
  Future<void> load() {
    _lastLogical = Dates.logicalDate(_clock());
    _emitFromCache(_today);
    return _migrateThenRefresh();
  }

  Future<void> _migrateThenRefresh() async {
    try {
      // v2.0 device-only late marks -> the synced row (no-op once done).
      if (await _days.migrateLegacyLateMarks() > 0 && !isClosed) {
        _emitFromCache(state.date, expenses: state.expenses);
      }
    } catch (_) {
      // Never block Today on it; the keys stay and are retried next load.
    }
    return refresh();
  }

  /// Loads once; later calls only re-derive (quick logs call this).
  void ensureLoaded() {
    if (!state.loaded) unawaited(load());
  }

  /// Day rollover (app left open, or resumed the next morning).
  ///
  /// The screen moves to the new day at the 05:00 logical boundary, not at
  /// midnight: at 00:30 you are still logging last night's Isha. A cold start
  /// still opens on the calendar date (so Fajr before 05:00 lands on the
  /// right day), and `today` (how far forward you can navigate) follows the
  /// calendar. Only moves if the user was on the current day.
  /// Returns true if it emitted.
  bool _rollOver() {
    final last = _lastLogical;
    if (isClosed || !state.loaded || last == null) return false;
    final now = _clock();
    final logical = Dates.logicalDate(now);
    if (logical == last && Dates.key(state.today) == Dates.key(_today)) return false;
    _lastLogical = logical;
    final shown = state.date;
    if (!shown.isBefore(last) && shown.isBefore(logical)) {
      _emitFromCache(logical);
      unawaited(refresh());
    } else {
      _emitFromCache(shown, day: state.day, expenses: state.expenses);
    }
    return true;
  }

  void _onExternalUpdate(DateTime date) {
    if (isClosed || !state.loaded) return;
    // Re-read the shown day from cache; other dates only feed the NowCard.
    _emitFromCache(state.date, expenses: state.expenses);
  }

  @override
  Future<void> close() async {
    await _daySub?.cancel();
    await _updatesSub?.cancel();
    return super.close();
  }

  /// Pulls the selected date from Supabase. Network errors keep the cache.
  Future<void> refresh() async {
    final date = state.date;
    emit(state.copyWith(refreshing: true));
    try {
      final results = await Future.wait<Object>([
        _days.fetchDay(date),
        _expenses.fetchForDate(date),
      ]);
      // The user may have switched day while we were waiting.
      if (isClosed || Dates.key(state.date) != Dates.key(date)) return;
      // Profile/areas were likely refreshed by app warm-up meanwhile:
      // re-read them so week/phase/steppers are up to date.
      _emitFromCache(date, day: results[0] as DayLog, expenses: results[1] as List<Expense>);
    } catch (_) {
      // Keep showing the cache.
    } finally {
      if (!isClosed && state.refreshing) emit(state.copyWith(refreshing: false));
    }
  }

  PrayerCity get _city => PrayerCities.byId(_profile.current().city);

  DayPrayerTimes _timesOn(DateTime date) => _prayers.forDate(date, city: _city);

  DateTime _fajrAfter(DateTime date) => _timesOn(Dates.addDays(date, 1))[Prayer.fajr];

  void _emitFromCache(DateTime date, {DayLog? day, List<Expense>? expenses}) {
    final profile = _profile.current();
    final calendar = ProgramCalendar(profile.programStart);
    final phase = calendar.phase(date);
    final areas = _areas.cached();
    final times = _timesOn(date);
    _emitDerived(
      state.copyWith(
        loaded: true,
        date: date,
        today: _today,
        day: day ?? _days.cachedDay(date),
        expenses: expenses ?? _expenses.cachedForDate(date),
        prayerTimes: times,
        programStarted: calendar.hasStarted(date),
        week: calendar.week(date),
        phase: phase,
        showFocus: _isActive(areas, 'discipline', phase),
        showEnglish: _isActive(areas, 'english', phase),
        quranStep: usualQuranStep(date),
        focusTarget: FocusRamp.sessionsPerDay(calendar.week(date)),
      ),
    );
  }

  /// How many days back [usualQuranStep] looks.
  static const usualWindowDays = 7;

  /// "Your usual session size": the most common positive Quran count of the
  /// [usualWindowDays] cached days before [date] (ties: the smaller, so a
  /// tap never overshoots). 1 when there is no history.
  int usualQuranStep(DateTime date) {
    final counts = <int, int>{};
    for (var i = 1; i <= usualWindowDays; i++) {
      final pages = _days.cachedDay(Dates.addDays(date, -i)).quranPages;
      if (pages > 0) counts[pages] = (counts[pages] ?? 0) + 1;
    }
    if (counts.isEmpty) return 1;
    final best = counts.entries.reduce(
      (a, b) => b.value > a.value || (b.value == a.value && b.key < a.key) ? b : a,
    );
    return best.key;
  }

  /// Recomputes everything that depends on "now" (pills, NowCard, which
  /// sleep/wake tile) and emits.
  void _emitDerived(TodayState s) {
    if (isClosed) return;
    final now = _clock();
    final times = s.prayerTimes ?? _timesOn(s.date);
    final calendarDay = Dates.dateOnly(now);
    final logical = Dates.logicalDate(now);
    final key = Dates.key(s.date);
    final live = key == Dates.key(calendarDay) || key == Dates.key(logical);

    final statuses = PrayerTiming.statuses(
      times: times,
      nextFajr: _fajrAfter(s.date),
      now: now,
      logged: loggedPrayers(
        fajr: s.day.fajr,
        dhuhr: s.day.dhuhr,
        asr: s.day.asr,
        maghrib: s.day.maghrib,
        isha: s.day.isha,
      ),
      late: _lateOf(s.day),
    );

    final ramadanPrefs = _ramadanPrefs?.call();
    DayLog dayOn(DateTime d) => Dates.key(d) == key ? s.day : _days.cachedDay(d);
    TodayTargets targetsOn(DateTime d) {
      final base = _targets(d);
      final withRamadan = ramadanPrefs != null && ramadanPrefs.isOn(d)
          ? RamadanRules.targets(base)
          : base;
      // A light day is the minimum day; a sick day halves the volume
      // (same scaling as comeback).
      return switch (dayOn(d).mode) {
        DayMode.light => withRamadan.minimum(),
        DayMode.sick => withRamadan.scaled(0.5),
        _ => withRamadan,
      };
    }

    NowSuggestion? suggestion;
    var slot = SleepWakeSlot.both;
    if (live) {
      final todayTimes = _timesOn(calendarDay);
      final tomorrowFajr = _fajrAfter(calendarDay);
      final current = PrayerTiming.current(
        now: now,
        yesterday: _timesOn(Dates.addDays(calendarDay, -1)),
        today: todayTimes,
        tomorrowFajr: tomorrowFajr,
      );
      final logicalDay = dayOn(logical);
      final shutdownDone = DayRitual.shutdownDone(
        logged: _shutdown.isDone(logical),
        tomorrow: dayOn(Dates.addDays(logical, 1)),
      );
      suggestion = NowRules.suggest(
        NowInputs(
          now: now,
          current: current,
          currentLogged: _isLogged(dayOn(current.date), current.prayer),
          todayTimes: todayTimes,
          tomorrowFajr: tomorrowFajr,
          wakeLogged: dayOn(calendarDay).wakeAt != null,
          sleepLogged: logicalDay.sleepAt != null,
          gymLogged: logicalDay.gym,
          liveStatuses: statuses,
          targets: targetsOn(logical),
          shutdownDone: shutdownDone,
          mainTask: logicalDay.mainTask,
          firstOpenAt: _firstOpenAfterFajr?.call(now, todayTimes[Prayer.fajr]),
        ),
      );
      final evening =
          !now.isBefore(todayTimes[Prayer.maghrib]) || now.hour < Dates.logicalDayStartHour;
      // A wake time not logged by evening stays on screen next to sleep:
      // after Maghrib it used to vanish and could only be fixed from a
      // past-day edit (UX audit 2026-12-06).
      slot = !evening
          ? SleepWakeSlot.wake
          : (logicalDay.wakeAt == null ? SleepWakeSlot.both : SleepWakeSlot.sleep);
    }

    final ramadan = ramadanPrefs == null ? null : RamadanRules.dayOf(s.date, times, ramadanPrefs);

    emit(
      s.copyWith(
        tiles: _tiles(s, slot: slot, live: live, ramadan: ramadan != null),
        prayerTimes: times,
        nextPrayer: () => key == Dates.key(calendarDay) ? times.nextAfter(now) : null,
        statuses: statuses,
        suggestion: () => suggestion,
        live: live,
        sleepWake: slot,
        gymDay: targetsOn(s.date).isGymDay(s.date),
        quranTarget: targetsOn(s.date).quranPages,
        hijri: () => ramadanPrefs?.hijriOf(s.date),
        ramadan: () => ramadan,
      ),
    );
  }

  /// Which habit tiles show, in order (UX audit wave B "Today budget"):
  /// auto = phase (focus, English) and time of day (wake / sleep), then the
  /// per-tile setting; in Ramadan tarawih takes a tile. The live day keeps
  /// at most [TodayState.maxLiveTiles]; a past day shows all (editing).
  List<TodayTile> _tiles(
    TodayState s, {
    required SleepWakeSlot slot,
    required bool live,
    required bool ramadan,
  }) {
    final prefs = _tilePrefs?.call() ?? const TodayTilePrefs();
    final sleepWake = prefs.of(TodayTileKind.wakeSleep);
    final both = sleepWake == TileVisibility.always;
    final tiles = [
      if (prefs.shows(TodayTileKind.quran, auto: true)) TodayTile.quran,
      if (ramadan) TodayTile.tarawih,
      // Opt-in tile (settings); by default outreach lives on the work strip,
      // which keeps the daily actions above the fold on a 6" phone.
      if (prefs.shows(TodayTileKind.outreach, auto: false)) TodayTile.outreach,
      if (prefs.shows(TodayTileKind.gym, auto: true)) TodayTile.gym,
      if (sleepWake != TileVisibility.hidden) ...[
        if (both || slot != SleepWakeSlot.sleep) TodayTile.wake,
        if (both || slot != SleepWakeSlot.wake) TodayTile.sleep,
      ],
      if (prefs.shows(TodayTileKind.focus, auto: s.showFocus)) TodayTile.focus,
      if (prefs.shows(TodayTileKind.english, auto: s.showEnglish)) TodayTile.english,
    ];
    return live && tiles.length > TodayState.maxLiveTiles
        ? tiles.take(TodayState.maxLiveTiles).toList()
        : tiles;
  }

  static bool _isLogged(DayLog d, Prayer p) => switch (p) {
    Prayer.fajr => d.fajr,
    Prayer.dhuhr => d.dhuhr,
    Prayer.asr => d.asr,
    Prayer.maghrib => d.maghrib,
    Prayer.isha => d.isha,
  };

  bool _isActive(List<Area> areas, String id, int phase) {
    final start = areas.where((a) => a.id == id).map((a) => a.phaseStart).firstOrNull;
    return ProgramCalendar.isAreaActive(phase: phase, areaPhaseStart: start ?? _fallbackPhaseStart);
  }

  /// Called every minute by the page so pills and the NowCard move along
  /// with time and "today" rolls over at midnight.
  void tick() {
    if (!state.loaded || state.prayerTimes == null) return;
    if (_rollOver()) return;
    _emitDerived(state.copyWith(today: _today));
  }

  /// Moves by [delta] days; never into the future.
  Future<void> changeDate(int delta) async {
    final d = state.date;
    // DateTime(y, m, d + n) instead of add(Duration): safe across DST.
    final target = DateTime(d.year, d.month, d.day + delta);
    if (target.isAfter(_today)) return;
    _emitFromCache(target);
    await refresh();
  }

  /// Back to the live day (the "ارجع لليوم" banner).
  Future<void> goToToday() async {
    _emitFromCache(_today);
    await refresh();
  }

  // ---------------------------------------------------------------- day log

  Future<void> _update(DayLog Function(DayLog d) change) async {
    final next = change(state.day);
    _emitDerived(state.copyWith(day: next));
    await _days.saveDay(next);
    unawaited(_notifications.onDayLogged(next.date));
  }

  /// Edits [on] (default: the date on screen). Another date is edited in
  /// the cache directly; the NowCard is re-derived either way.
  Future<void> _edit(DateTime? on, DayLog Function(DayLog d) change) async {
    final target = on ?? state.date;
    if (Dates.key(target) == Dates.key(state.date)) return _update(change);
    final next = change(_days.cachedDay(target));
    await _days.saveDay(next);
    _emitDerived(state);
    unawaited(_notifications.onDayLogged(target));
  }

  static Set<Prayer> _lateOf(DayLog d) => {
    for (final p in Prayer.values)
      if (d.latePrayers.contains(p.name)) p,
  };

  /// Sets [p]'s late mark in the row (`days.late_prayers`).
  static DayLog _withLate(DayLog d, Prayer p, bool late) => d.copyWith(
    latePrayers: DayLog.normalizeLate({
      ...d.latePrayers.where((n) => n != p.name),
      if (late) p.name,
    }),
  );

  static DayLog _withPrayer(DayLog d, Prayer p, bool v) => switch (p) {
    Prayer.fajr => d.copyWith(fajr: v),
    Prayer.dhuhr => d.copyWith(dhuhr: v),
    Prayer.asr => d.copyWith(asr: v),
    Prayer.maghrib => d.copyWith(maghrib: v),
    Prayer.isha => d.copyWith(isha: v),
  };

  /// Prayer pill statuses of any [date] against the clock now (the nightly
  /// catch-up asks about the logical day, whatever is on screen).
  Map<Prayer, PrayerStatus> statusesOn(DateTime date) {
    final d = dayOn(date);
    return PrayerTiming.statuses(
      times: _timesOn(date),
      nextFajr: _fajrAfter(date),
      now: _clock(),
      logged: loggedPrayers(
        fajr: d.fajr,
        dhuhr: d.dhuhr,
        asr: d.asr,
        maghrib: d.maghrib,
        isha: d.isha,
      ),
      late: _lateOf(d),
    );
  }

  /// The targets in force on [date] (personal, comeback, Ramadan).
  TodayTargets targetsFor(DateTime date) {
    final base = _targets(date);
    final ramadan = _ramadanPrefs?.call();
    return ramadan != null && ramadan.isOn(date) ? RamadanRules.targets(base) : base;
  }

  /// Tap on a pill: logs (on time) / unlogs.
  Future<void> togglePrayer(Prayer p) => setPrayer(p, done: !state.logged(p));

  /// True when [p]'s window on [on] (default: the date on screen) has
  /// closed: a log now is a catch-up, and the UI offers "was it late?".
  bool isCatchUp(Prayer p, {DateTime? on}) {
    final date = on ?? state.date;
    return PrayerTiming.isLate(p, _timesOn(date), _fajrAfter(date), _clock());
  }

  /// Sets [p] on [on] (default: the date on screen). [late] defaults to on
  /// time: the tap time says when he *logged*, not when he prayed, so a
  /// batch of catch-up taps at night must not turn the day "late". The
  /// toast after a catch-up offers the late mark instead.
  Future<void> setPrayer(Prayer p, {required bool done, bool late = false, DateTime? on}) async {
    final date = on ?? state.date;
    final isLate = done && late;
    // One row edit: unlogging also clears the late mark.
    await _edit(date, (d) => _withLate(_withPrayer(d, p, done), p, isLate));
  }

  /// "صلّيت ✓" from the NowCard or a shortcut: [prayer] null = the prayer
  /// whose time is in now. Logs it on the date it belongs to (Isha at 00:30
  /// goes to yesterday).
  Future<PrayerLogResult> logPrayerNow([Prayer? prayer]) async {
    final window = prayerWindow(prayer);
    final current = Dates.key(window.date) == Dates.key(state.date)
        ? state.day
        : _days.cachedDay(window.date);
    if (_isLogged(current, window.prayer)) return (window: window, alreadyLogged: true);
    await setPrayer(window.prayer, done: true, on: window.date);
    return (window: window, alreadyLogged: false);
  }

  /// The window [prayer] (null = the one whose time is in now) falls in,
  /// without logging it: which prayer and which date's row.
  PrayerWindow prayerWindow([Prayer? prayer]) {
    final now = _clock();
    final day = Dates.dateOnly(now);
    final yesterday = _timesOn(Dates.addDays(day, -1));
    final today = _timesOn(day);
    final tomorrowFajr = _fajrAfter(day);
    final window = prayer == null
        ? PrayerTiming.current(
            now: now,
            yesterday: yesterday,
            today: today,
            tomorrowFajr: tomorrowFajr,
          )
        : PrayerTiming.latest(
            prayer: prayer,
            now: now,
            yesterday: yesterday,
            today: today,
            tomorrowFajr: tomorrowFajr,
          );
    return window;
  }

  Future<void> setQuran(int pages, {DateTime? on}) => _quranTo(on, (_) => pages);

  Future<void> addQuran(int delta, {DateTime? on}) => _quranTo(on, (old) => old + delta);

  Future<void> _quranTo(DateTime? on, int Function(int old) next) async {
    var moved = 0;
    await _edit(on, (d) {
      final pages = math.max(0, next(d.quranPages));
      moved = pages - d.quranPages;
      return d.copyWith(quranPages: pages);
    });
    if (moved == 0) return;
    try {
      await _onQuranPages?.call(moved);
    } catch (_) {
      // The day log is saved; the khatma position is a bonus.
    }
  }

  /// The tile tap: adds the usual session size ([TodayState.quranStep]).
  /// Returns how many pages it added.
  Future<int> incrementQuran() async {
    final step = state.quranStep;
    await addQuran(step);
    return step;
  }

  Future<void> decrementQuran() async {
    if (state.day.quranPages <= 0) return;
    await addQuran(-1);
  }

  /// The kind of day on [on] (default: the date on screen). Normal is
  /// stored as null. Targets, streaks and the 21:30 nudge follow it.
  Future<void> setDayMode(DayMode mode, {DateTime? on}) =>
      _edit(on, (d) => d.copyWith(dayMode: mode.stored));

  Future<void> toggleGym() => _update((d) => d.copyWith(gym: !d.gym));

  Future<void> setGym({required bool done, DateTime? on}) =>
      _edit(on, (d) => d.copyWith(gym: done));

  /// Ramadan (F4): tarawih yes/no on the date on screen.
  Future<void> toggleTarawih() => _update((d) => d.copyWith(tarawih: !d.tarawih));

  Future<void> setFocus(int sessions, {DateTime? on}) =>
      _edit(on, (d) => d.copyWith(focusSessions: math.max(0, sessions)));

  Future<void> addFocus(int delta, {DateTime? on}) =>
      _edit(on, (d) => d.copyWith(focusSessions: math.max(0, d.focusSessions + delta)));

  Future<void> incrementFocus() => addFocus(1);

  /// Work outreach sent today (proposals, messages, follow-ups; plan v3).
  Future<void> setOutreach(int count, {DateTime? on}) =>
      _edit(on, (d) => d.copyWith(outreach: count.clamp(0, 99)));

  Future<void> incrementOutreach() => setOutreach(state.day.outreach + 1);

  Future<void> decrementOutreach() async {
    if (state.day.outreach <= 0) return;
    await setOutreach(state.day.outreach - 1);
  }

  Future<void> decrementFocus() async {
    if (state.day.focusSessions <= 0) return;
    await addFocus(-1);
  }

  /// K2: ticks / unticks one English practice block on [on] (default: the
  /// date on screen). `english_minutes` is no longer written (kept for
  /// history only).
  Future<void> setEnglishCheck(EnglishCheck check, {required bool done, DateTime? on}) => _edit(
    on,
    (d) => d.copyWith(
      englishChecks: EnglishCheck.normalize({
        ...d.englishChecks.where((id) => id != check.id),
        if (done) check.id,
      }),
    ),
  );

  Future<void> toggleEnglishCheck(EnglishCheck check, {DateTime? on}) => setEnglishCheck(
    check,
    done: !dayOn(on ?? state.date).englishChecks.contains(check.id),
    on: on,
  );

  /// Time pickers edit the date currently on screen.
  Future<void> setSleepAt(int hour, int minute) =>
      _update((d) => d.copyWith(sleepAt: _time(hour, minute)));

  Future<void> setWakeAt(int hour, int minute) =>
      _update((d) => d.copyWith(wakeAt: _time(hour, minute)));

  /// Raw `HH:mm:ss` (or null = clear) on [on]; used by undo and "امسح".
  Future<void> setSleepRaw(String? value, {DateTime? on}) =>
      _edit(on, (d) => d.copyWith(sleepAt: value));

  Future<void> setWakeRaw(String? value, {DateTime? on}) =>
      _edit(on, (d) => d.copyWith(wakeAt: value));

  /// `sleep_at` / `wake_at` currently stored on [date].
  DayLog dayOn(DateTime date) =>
      Dates.key(date) == Dates.key(state.date) ? state.day : _days.cachedDay(date);

  /// "رايح أنام": before 05:00 it belongs to last night (CLAUDE.md →
  /// logical day), regardless of which date is on screen.
  /// Returns the date it was written on so the UI can say so.
  Future<DateTime> sleepNow() async {
    final now = _clock();
    final target = Dates.logicalDate(now);
    await _edit(target, (d) => d.copyWith(sleepAt: Dates.timeKey(now)));
    return target;
  }

  /// "صحيت هلأ": waking always starts the calendar day. (Using the logical
  /// date here would put a 04:00 wake-up for Fajr on yesterday.)
  Future<DateTime> wakeNow() async {
    final now = _clock();
    final target = Dates.dateOnly(now);
    await _edit(target, (d) => d.copyWith(wakeAt: Dates.timeKey(now)));
    return target;
  }

  String _time(int hour, int minute) => Dates.timeKey(DateTime(2000, 1, 1, hour, minute));

  // -------------------------------------------------------------- day ritual

  /// The day the evening ritual closes: the logical "now" date (at 00:30
  /// you are still closing yesterday).
  DateTime get ritualDate => Dates.logicalDate(_clock());

  /// Open roadmap items / tasks of the week [date] falls in, to pick a main
  /// task from (empty when the week feature isn't wired).
  List<String> mainTaskIdeas(DateTime date) {
    try {
      return _mainTaskIdeas?.call(date) ?? const [];
    } catch (_) {
      return const [];
    }
  }

  /// One-line main task of [on] (default: the date on screen); empty text
  /// clears it. A different task starts undone (B7).
  Future<void> setMainTask(String? text, {DateTime? on}) =>
      _edit(on, (d) => DayRitual.withMainTask(d, DayRitual.cleanTask(text)));

  Future<void> setMainTaskDone({required bool done, DateTime? on}) =>
      _edit(on, (d) => d.mainTask == null ? d : d.copyWith(mainTaskDone: done));

  /// Energy 1..5 (B10); null clears it.
  Future<void> setEnergy(int? energy, {DateTime? on}) =>
      _edit(on, (d) => d.copyWith(energy: DayRitual.clampEnergy(energy)));

  /// The day's one-line note (`days.note`, B11); empty clears it.
  Future<void> setNote(String? text, {DateTime? on}) =>
      _edit(on, (d) => d.copyWith(note: DayRitual.cleanNote(text)));

  /// Saves the evening ritual (E2): today's main task done or not + energy
  /// on the ritual date, tomorrow's main task on the next date. Then the
  /// notifications are rebuilt so 07:30 names tomorrow's task.
  Future<void> completeShutdown(ShutdownAnswers answers) async {
    final day = ritualDate;
    await _shutdown.markDone(day);
    final done = answers.todayDone;
    final energy = DayRitual.clampEnergy(answers.energy);
    final note = DayRitual.cleanNote(answers.note);
    if (done != null || energy != null || note != null) {
      await _edit(
        day,
        (d) => d.copyWith(
          mainTaskDone: done != null && d.mainTask != null ? done : d.mainTaskDone,
          energy: energy ?? d.energy,
          note: note ?? d.note,
        ),
      );
    }
    final task = DayRitual.cleanTask(answers.tomorrowTask);
    if (task != null) {
      await _edit(Dates.addDays(day, 1), (d) => DayRitual.withMainTask(d, task));
      await _onTomorrowSlot?.call(Dates.addDays(day, 1), answers.tomorrowSlot);
    } else {
      _emitDerived(state); // the card goes away even if nothing was written
    }
    unawaited(_notifications.rescheduleAll());
  }

  /// "مش الليلة": hide the card until tomorrow evening.
  Future<void> skipShutdown() async {
    final day = ritualDate;
    await _shutdown.markDone(day);
    _emitDerived(state);
    unawaited(_notifications.onDayLogged(day));
  }

  // ---------------------------------------------------------------- expenses

  /// Saves an expense on [on] (default: the date on screen). Returns the
  /// saved row (for undo), or null for a bad amount.
  Future<Expense?> addExpense({
    required double amount,
    required Currency currency,
    required ExpenseCategory category,
    String? note,
    DateTime? on,
  }) async {
    if (amount.isNaN || amount <= 0) return null;
    final trimmed = note?.trim();
    final expense = Expense(
      id: _uuid.v4(),
      userId: state.day.userId,
      date: Dates.dateOnly(on ?? state.date),
      createdAt: _clock().toUtc(), // timestamptz: send an instant, not local wall time
      amount: amount,
      currency: currency,
      category: category,
      note: (trimmed == null || trimmed.isEmpty) ? null : trimmed,
    );
    if (Dates.key(expense.date) == Dates.key(state.date)) {
      emit(state.copyWith(expenses: [expense, ...state.expenses]));
    }
    await _expenses.add(expense);
    return expense;
  }

  /// Removes it optimistically; returns the row so the UI can offer undo.
  /// Ids not on screen (a quick-log undo on another date) still delete.
  Future<Expense?> deleteExpense(String id, {Expense? known}) async {
    final removed = state.expenses.where((e) => e.id == id).firstOrNull ?? known;
    if (removed == null) return null;
    emit(state.copyWith(expenses: state.expenses.where((e) => e.id != id).toList()));
    await _expenses.delete(id);
    return removed;
  }

  /// Undo of [deleteExpense]: same id, so the server ends up unchanged.
  Future<void> restoreExpense(Expense expense) async {
    if (Dates.key(expense.date) == Dates.key(state.date) &&
        !state.expenses.any((e) => e.id == expense.id)) {
      final list = [...state.expenses, expense]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      emit(state.copyWith(expenses: list));
    }
    await _expenses.restore(expense);
  }
}
