import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/features/onboarding/domain/onboarding_repository.dart';
import 'package:yawmi/features/onboarding/domain/onboarding_targets.dart';
import 'package:yawmi/features/onboarding/presentation/settings/targets_settings_cubit.dart';
import 'package:yawmi/features/today/domain/now_suggestion.dart';

class _MemoryPrefs implements OnboardingPrefs {
  OnboardingTargets saved = const OnboardingTargets();

  @override
  OnboardingTargets read() => saved;

  @override
  Future<void> save(OnboardingTargets targets) async => saved = targets;
}

void main() {
  group('OnboardingTargets gym weekdays', () {
    test('derived from the count until picked', () {
      const t = OnboardingTargets();
      expect(t.gymWeekdays, {DateTime.sunday, DateTime.tuesday, DateTime.thursday});
      expect(t.copyWith(gymDaysPerWeek: 2).gymWeekdays, {DateTime.sunday, DateTime.wednesday});
      expect(t.copyWith(gymDaysPerWeek: 0).gymWeekdays, isEmpty);
    });

    test('picking days sets the count; a new count drops picked days that no longer fit', () {
      final picked = const OnboardingTargets().copyWith(
        gymWeekdays: {DateTime.saturday, DateTime.monday},
      );
      expect(picked.gymDaysPerWeek, 2);
      expect(picked.gymWeekdays, {DateTime.saturday, DateTime.monday});
      expect(picked.copyWith(quranPagesPerDay: 9).gymWeekdays, picked.gymWeekdays);
      expect(picked.copyWith(gymDaysPerWeek: 3).gymWeekdays, OnboardingTargets.spreadFor(3));
    });

    test('json round trip keeps picked days; old json without them still reads', () {
      final t = const OnboardingTargets().copyWith(gymWeekdays: {DateTime.friday});
      expect(OnboardingTargets.fromJson(t.toJson()), t);
      final old = OnboardingTargets.fromJson(const {'gym_days_per_week': 4});
      expect(old.gymWeekdays, OnboardingTargets.spreadFor(4));
      expect(old.toJson().containsKey('gym_weekdays'), isFalse);
    });
  });

  group('TodayTargets', () {
    test('personal maps quran, gym days and bedtime', () {
      final t = TodayTargets.personal(
        const OnboardingTargets(quranPagesPerDay: 10, sleepMinutes: 22 * 60 + 30),
      );
      expect(t.quranPages, 10);
      expect((t.sleepHour, t.sleepMinute), (22, 30));
      expect(t.isGymDay(DateTime(2026, 12, 6)), isTrue); // Sunday
    });

    test('scaled halves Quran (rounded up, at least 1), keeps gym days and bedtime', () {
      const t = TodayTargets();
      expect(t.scaled(0.5).quranPages, 3);
      expect(const TodayTargets(quranPages: 1).scaled(0.5).quranPages, 1);
      expect(t.scaled(0.5).gymWeekdays, t.gymWeekdays);
      expect(t.scaled(0.5).sleepHour, t.sleepHour);
    });
  });

  group('TargetsSettingsCubit', () {
    test('saves each change and tells the app', () async {
      final prefs = _MemoryPrefs();
      var changed = 0;
      final cubit = TargetsSettingsCubit(prefs, onChanged: () => changed++);
      await cubit.setQuranPages(8);
      await cubit.toggleGymDay(DateTime.tuesday); // off
      await cubit.toggleGymDay(DateTime.saturday); // on
      await cubit.setSleepMinutes(22 * 60);
      expect(prefs.saved.quranPagesPerDay, 8);
      expect(prefs.saved.gymWeekdays, {DateTime.sunday, DateTime.thursday, DateTime.saturday});
      expect(prefs.saved.sleepMinutes, 22 * 60);
      expect(changed, 4);
      await cubit.setQuranPages(8); // no-op
      expect(changed, 4);
      await cubit.close();
    });
  });
}
