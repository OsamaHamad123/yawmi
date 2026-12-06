import 'package:get_it/get_it.dart';

import '../../core/program/program_calendar.dart';
import '../comeback/domain/comeback_repository.dart';
import '../onboarding/domain/onboarding_repository.dart';
import '../profile/domain/profile_repository.dart';
import 'domain/now_suggestion.dart';

/// Today's targets for [date]: the personal targets (onboarding / Settings
/// "أهدافي"), eased in over the first program weeks, halved while a comeback week is active. DI glue: features
/// that are not registered (tests, partial setups) fall back to defaults.
TodayTargets readTodayTargets(GetIt sl, DateTime date) {
  final base = sl.isRegistered<OnboardingPrefs>()
      ? TodayTargets.personal(sl<OnboardingPrefs>().read())
      : const TodayTargets();
  final ramped = sl.isRegistered<ProfileRepository>()
      ? base.ramped(ProgramCalendar(sl<ProfileRepository>().current().programStart).rawWeek(date))
      : base;
  final comeback = sl.isRegistered<ComebackRepository>() ? sl<ComebackRepository>().week() : null;
  return comeback != null && comeback.isActive(date) ? ramped.scaled(0.5) : ramped;
}
