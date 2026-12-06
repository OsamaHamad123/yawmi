import 'package:get_it/get_it.dart';

import '../comeback/domain/comeback_repository.dart';
import '../onboarding/domain/onboarding_repository.dart';
import 'domain/now_suggestion.dart';

/// Today's targets for [date]: the personal targets (onboarding / Settings
/// "أهدافي"), halved while a comeback week is active. DI glue: features
/// that are not registered (tests, partial setups) fall back to defaults.
TodayTargets readTodayTargets(GetIt sl, DateTime date) {
  final base = sl.isRegistered<OnboardingPrefs>()
      ? TodayTargets.personal(sl<OnboardingPrefs>().read())
      : const TodayTargets();
  final comeback = sl.isRegistered<ComebackRepository>() ? sl<ComebackRepository>().week() : null;
  return comeback != null && comeback.isActive(date) ? base.scaled(0.5) : base;
}
