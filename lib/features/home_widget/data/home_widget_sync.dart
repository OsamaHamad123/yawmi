import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../core/models/day_log.dart';
import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/utils/dates.dart';
import '../../auth/domain/auth_repository.dart';
import '../../profile/domain/profile_repository.dart';
import '../../today/domain/day_repository.dart';
import '../../today/presentation/today_state.dart';
import '../background/home_widget_background.dart';
import '../domain/widget_snapshot.dart';
import '../domain/widget_snapshot_builder.dart';
import 'home_widget_gateway.dart';

/// Keeps the home-screen widget in step with Today.
///
/// Triggered by every Today state (a log, a day rollover, an external
/// "صلّيت ✓"), by sign-in/out, and once at start. Today's in-memory day wins
/// over the cache because Today emits before it persists (optimistic UI).
/// Writes are coalesced and skipped when the payload didn't change.
class HomeWidgetSync {
  HomeWidgetSync({
    required Stream<TodayState> todayStates,
    required TodayState Function() todayState,
    required this._days,
    required this._profile,
    required this._prayers,
    required this._auth,
    this._gateway = const HomeWidgetGateway(),
    DateTime Function()? clock,
  })  : _states = todayStates,
        _state = todayState,
        _clock = clock ?? DateTime.now;

  final Stream<TodayState> _states;
  final TodayState Function() _state;
  final DayRepository _days;
  final ProfileRepository _profile;
  final PrayerTimesService _prayers;
  final AuthRepository _auth;
  final HomeWidgetGateway _gateway;
  final DateTime Function() _clock;

  StreamSubscription<TodayState>? _todaySub;
  StreamSubscription<bool>? _authSub;
  Timer? _debounce;
  String? _lastWritten;

  /// Call once from main after DI. No-op off Android.
  Future<void> start() async {
    if (!_gateway.supported) return;
    unawaited(_todaySub?.cancel());
    unawaited(_authSub?.cancel());
    _todaySub = _states.listen((_) => _schedule());
    _authSub = _auth.signedInChanges.listen((_) => _schedule());
    try {
      await _gateway.registerInteractivity(onHomeWidgetAction);
    } catch (e) {
      debugPrint('Home widget interactivity unavailable: $e');
    }
    await sync();
  }

  /// Many Today emits come in bursts (optimistic emit, refresh, …).
  void _schedule() {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () => unawaited(sync()));
  }

  Future<void> sync() async {
    if (!_gateway.supported) return;
    try {
      final snapshot = build();
      final encoded = HomeWidgetGateway.encode(snapshot);
      if (encoded == _lastWritten) return;
      await _gateway.write(encoded);
      _lastWritten = encoded;
      await _gateway.scheduleRedraws(snapshot.changeTimes(_clock()));
    } catch (e) {
      debugPrint('Home widget sync failed: $e');
    }
  }

  @visibleForTesting
  WidgetSnapshot build() {
    if (!_auth.isSignedIn) return const WidgetSnapshot.signedOut();
    final city = PrayerCities.byId(_profile.current().city);
    final state = _state();
    return WidgetSnapshotBuilder.build(
      now: _clock(),
      timesFor: (d) => _prayers.forDate(d, city: city),
      dayFor: (d) => _dayFor(d, state),
    );
  }

  DayLog _dayFor(DateTime date, TodayState state) =>
      state.loaded && Dates.key(state.date) == Dates.key(date)
          ? state.day
          : _days.cachedDay(date);

  Future<void> dispose() async {
    _debounce?.cancel();
    await _todaySub?.cancel();
    await _authSub?.cancel();
  }
}
