import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/models/money_enums.dart';

import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/storage/local_store.dart';
import '../../auth/domain/auth_repository.dart';
import '../../export/domain/export_service.dart';
import '../../money/data/budget_limits_store.dart';
import '../../notifications/domain/exact_alarm_access.dart';
import '../../notifications/domain/notification_prefs.dart';
import '../../notifications/domain/notification_scheduler.dart';
import '../../profile/domain/profile.dart';
import '../../profile/domain/profile_repository.dart';
import 'settings_state.dart';

class SettingsCubit extends Cubit<SettingsState> {
  /// Initial state comes straight from cache (sync), so the page paints
  /// instantly; [load] then refreshes the profile from Supabase.
  SettingsCubit(
    this._profiles,
    this._scheduler,
    this._store,
    this._auth, {
    // Private named parameter: callers still write `exporter:`.
    this._exporter,
    this._limits,
  }) : super(
         SettingsState(
           profile: _profiles.current(),
           prefs: NotificationPrefs.fromStore(_store),
           haptics: readHaptics(_store),
           limits: _limits?.read() ?? const {},
         ),
       );

  /// LocalStore `settings` key of the vibration toggle.
  static const hapticsKey = 'ui.haptics';

  /// Saved haptics choice (on by default). Also read at startup by
  /// `registerSettingsFeature` to set `DsHaptics.enabled`.
  static bool readHaptics(LocalStore store) => store.getBool(hapticsKey) ?? true;

  final ProfileRepository _profiles;
  final NotificationScheduler _scheduler;
  final LocalStore _store;
  final AuthRepository _auth;
  final ExportService? _exporter;
  final BudgetLimitsStore? _limits;

  Future<void> load() async {
    unawaited(refreshExactPrayers());
    final fresh = await _profiles.refresh();
    if (!isClosed) emit(state.copyWith(profile: fresh));
  }

  /// The real scheduler also controls exact alarms; fakes and the demo don't.
  ExactAlarmAccess? get _exact => switch (_scheduler) {
    final ExactAlarmAccess a => a,
    _ => null,
  };

  Future<void> refreshExactPrayers() async {
    final access = _exact;
    if (access == null) return;
    final allowed = await access.canScheduleExact();
    if (!isClosed) emit(state.copyWith(exactPrayers: allowed));
  }

  /// Opens Android's "Alarms & reminders" screen; reschedules if allowed.
  Future<void> requestExactPrayers() async {
    final access = _exact;
    if (access == null) return;
    final allowed = await access.requestExact();
    if (!isClosed) emit(state.copyWith(exactPrayers: allowed));
  }

  // --- Profile ---------------------------------------------------------------

  Future<void> setProgramStart(DateTime date) =>
      _saveProfile(state.profile.copyWith(programStart: date));

  /// City changes prayer times, so notifications are rebuilt too.
  Future<void> setCity(PrayerCity city) async {
    if (city.id == state.profile.city) return;
    await _saveProfile(state.profile.copyWith(city: city.id));
    await _scheduler.rescheduleAll();
  }

  Future<void> setUsdRate(double rate) => _saveProfile(state.profile.copyWith(usdEgpRate: rate));

  Future<void> _saveProfile(Profile profile) async {
    // Optimistic: show the new value now; the repo caches + queues the sync.
    emit(state.copyWith(profile: profile));
    await _profiles.update(profile);
  }

  /// Same store as the Money tab's limits sheet.
  Future<void> setLimits(Map<ExpenseCategory, double> limits) async {
    final clean = {
      for (final e in limits.entries)
        if (e.value > 0) e.key: e.value,
    };
    emit(state.copyWith(limits: clean));
    await _limits?.write(clean);
  }

  // --- Appearance ------------------------------------------------------------

  /// Applies at once (the design system reads [DsHaptics.enabled] on every
  /// tap) and persists for the next start.
  Future<void> setHaptics({required bool on}) async {
    DsHaptics.enabled = on;
    emit(state.copyWith(haptics: on));
    await _store.setBool(hapticsKey, value: on);
  }

  // --- Notifications ---------------------------------------------------------

  Future<void> setPrayer(Prayer p, {required bool on}) =>
      _savePrefs(state.prefs.withPrayer(p, on: on));
  Future<void> setMorning({required bool on}) => _savePrefs(state.prefs.copyWith(morning: on));
  Future<void> setLogReminder({required bool on}) =>
      _savePrefs(state.prefs.copyWith(logReminder: on));
  Future<void> setMorningTime(int hour, int minute) =>
      _savePrefs(state.prefs.copyWith(morningHour: hour, morningMinute: minute));
  Future<void> setLogReminderTime(int hour, int minute) =>
      _savePrefs(state.prefs.copyWith(logHour: hour, logMinute: minute));
  Future<void> setWindDown({required bool on}) => _savePrefs(state.prefs.copyWith(windDown: on));
  Future<void> setWindDownTime(int hour, int minute) =>
      _savePrefs(state.prefs.copyWith(windDownHour: hour, windDownMinute: minute));
  Future<void> setWeeklyReview({required bool on}) =>
      _savePrefs(state.prefs.copyWith(weeklyReview: on));

  Future<void> _savePrefs(NotificationPrefs prefs) async {
    emit(state.copyWith(prefs: prefs));
    await prefs.saveTo(_store);
    await _scheduler.rescheduleAll();
  }

  Future<void> requestPermission() async {
    final granted = await _scheduler.requestPermission();
    if (granted) await _scheduler.rescheduleAll();
    emit(
      state.copyWith(
        message: granted ? SettingsMessage.permissionGranted : SettingsMessage.permissionDenied,
      ),
    );
  }

  // --- Data ------------------------------------------------------------------

  Future<void> export() async {
    final exporter = _exporter;
    if (exporter == null) {
      emit(state.copyWith(message: SettingsMessage.exportUnavailable));
      return;
    }
    emit(state.copyWith(exporting: true));
    try {
      await exporter.exportAll();
      emit(state.copyWith(exporting: false));
    } on ExportOfflineException {
      emit(state.copyWith(exporting: false, message: SettingsMessage.exportOffline));
    } catch (_) {
      emit(state.copyWith(exporting: false, message: SettingsMessage.exportFailed));
    }
  }

  /// Sign out first, then wipe the cache: if sign-out throws we keep the data.
  /// The router listens to auth and redirects to sign-in on its own.
  ///
  /// Writes not yet on the server are NOT wiped (they used to be: offline
  /// logs were silently lost). The sync boxes survive; every queued op
  /// remembers its user, so it is sent when the same account signs in again
  /// and never under another account. Returns how many writes are still
  /// waiting (pending + rejected), or -1 if sign-out failed. To warn BEFORE
  /// signing out, the UI can `await sl<SyncQueue>().flush(force: true)` and
  /// read `SyncQueue.status`.
  Future<int> signOut() async {
    emit(state.copyWith(signingOut: true));
    try {
      await _auth.signOut();
      // Reminders like "log your day" make no sense for a signed-out user.
      await _scheduler.cancelAll();
      await _store.clearAll(keep: LocalStore.syncBoxes);
      return _store.keys('sync_queue').length + _store.keys('sync_dead_letters').length;
    } catch (_) {
      if (!isClosed) {
        emit(state.copyWith(signingOut: false, message: SettingsMessage.signOutFailed));
      }
      return -1;
    }
  }

  void clearMessage() => emit(state.copyWith(clearMessage: true));
}
