import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/prayer/prayer_method.dart';
import '../../../core/storage/local_store.dart';
import '../../../core/time/day_boundary_prefs.dart';
import '../../notifications/domain/notification_scheduler.dart';

class PrayerPrefsState extends Equatable {
  const PrayerPrefsState({required this.method, required this.boundaryHour});

  final PrayerMethod method;

  /// Hour (3..6) the logical day starts at.
  final int boundaryHour;

  @override
  List<Object?> get props => [method, boundaryHour];
}

/// Settings → الصلاة: the calculation method and the day-boundary hour.
/// Both are device-only (`settings` box); both move notification times, so
/// each change rebuilds the schedule.
class PrayerPrefsCubit extends Cubit<PrayerPrefsState> {
  PrayerPrefsCubit(this._store, this._scheduler)
    : super(
        PrayerPrefsState(
          method: PrayerPrefs(_store).method,
          boundaryHour: DayBoundaryPrefs.read(_store),
        ),
      );

  final LocalStore _store;
  final NotificationScheduler? _scheduler;

  Future<void> setMethod(PrayerMethod method) async {
    if (method == state.method) return;
    emit(PrayerPrefsState(method: method, boundaryHour: state.boundaryHour));
    await PrayerPrefs(_store).setMethod(method);
    await _scheduler?.rescheduleAll();
  }

  Future<void> setBoundaryHour(int hour) async {
    if (hour == state.boundaryHour) return;
    await DayBoundaryPrefs.save(_store, hour);
    emit(PrayerPrefsState(method: state.method, boundaryHour: DayBoundaryPrefs.read(_store)));
    await _scheduler?.rescheduleAll();
  }
}
