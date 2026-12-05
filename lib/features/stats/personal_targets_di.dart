import 'package:get_it/get_it.dart';

import '../onboarding/domain/onboarding_repository.dart';
import 'domain/sleep_target.dart';

/// The onboarding targets, or the defaults when that feature is absent.
/// DI glue shared by the monthly review, insights and the year heatmap.
PersonalTargets readPersonalTargets(GetIt sl) {
  if (!sl.isRegistered<OnboardingPrefs>()) return const PersonalTargets();
  final t = sl<OnboardingPrefs>().read();
  return PersonalTargets(
    sleep: SleepTarget(t.sleepMinutes),
    gymDaysPerWeek: t.gymDaysPerWeek,
    quranPagesPerDay: t.quranPagesPerDay,
  );
}
