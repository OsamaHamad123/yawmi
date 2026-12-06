import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/prayer/prayer_times_service.dart';
import '../../../core/storage/local_store.dart';
import '../../notifications/domain/notification_scheduler.dart';
import '../../profile/domain/profile_repository.dart';
import '../data/device_zone.dart';
import '../domain/travel_check.dart';

/// Today's one-time "مسافر؟" prompt. State = the suggestion, or null when
/// there is nothing to ask (same zone, unknown zone, already dismissed).
class TravelPromptCubit extends Cubit<TravelSuggestion?> {
  TravelPromptCubit(
    this._profile,
    this._store,
    this._zones, {
    this._scheduler,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       super(null);

  final ProfileRepository _profile;
  final LocalStore _store;
  final ZoneInfo _zones;
  final NotificationScheduler? _scheduler;
  final DateTime Function() _now;

  PrayerPrefs get _prefs => PrayerPrefs(_store);

  /// Cheap: one platform call. Run when Today shows and on resume.
  Future<void> check() async {
    final zone = await _zones.deviceZone();
    if (isClosed) return;
    emit(
      TravelCheck.check(
        city: PrayerCities.byId(_profile.current().city),
        deviceZone: zone,
        now: _now(),
        offsetOf: _zones.offsetOf,
        dismissed: _prefs.travelDismissed,
      ),
    );
  }

  /// Moves prayer times to [city] (synced profile) and rebuilds the alarms.
  Future<void> switchTo(PrayerCity city) async {
    emit(null);
    final current = _profile.current();
    if (current.city != city.id) await _profile.update(current.copyWith(city: city.id));
    await _scheduler?.rescheduleAll();
  }

  /// "لا، خليها": never ask again for this city + zone pair.
  Future<void> dismiss() async {
    final s = state;
    emit(null);
    if (s != null) await _prefs.dismissTravel(s.key);
  }
}
