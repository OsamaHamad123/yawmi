import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/onboarding_repository.dart';
import '../../domain/onboarding_targets.dart';

/// Settings → "أهدافي": the same targets onboarding wrote, editable later.
///
/// Optimistic like the other settings: emit, save, then [_onChanged] lets
/// the app react (re-derive Today, rebuild the notification plan).
class TargetsSettingsCubit extends Cubit<OnboardingTargets> {
  TargetsSettingsCubit(this._prefs, {this._onChanged}) : super(_prefs.read());

  final OnboardingPrefs _prefs;
  final void Function()? _onChanged;

  Future<void> _save(OnboardingTargets next) async {
    if (next == state) return;
    emit(next);
    await _prefs.save(next);
    _onChanged?.call();
  }

  Future<void> setQuranPages(int pages) => _save(state.copyWith(quranPagesPerDay: pages));

  /// Adds or removes one `DateTime.weekday` from the gym days.
  Future<void> toggleGymDay(int weekday) {
    final days = {...state.gymWeekdays};
    if (!days.remove(weekday)) days.add(weekday);
    return _save(state.copyWith(gymWeekdays: days));
  }

  Future<void> setSleepMinutes(int minutes) => _save(state.copyWith(sleepMinutes: minutes));
}
