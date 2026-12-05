import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/program/program_calendar.dart';
import '../../../core/time/clock.dart';
import '../../../core/utils/dates.dart';
import '../../notifications/domain/notification_permission.dart';
import '../../notifications/domain/notification_scheduler.dart';
import '../../profile/domain/profile_repository.dart';
import '../domain/onboarding_repository.dart';
import '../domain/onboarding_targets.dart';
import 'onboarding_state.dart';

/// Drives the first-run flow: welcome → program start → city → targets →
/// notifications → done.
///
/// * Every step change is persisted, so the flow resumes after the app is
///   killed half-way.
/// * Choices are written to the profile when leaving the notifications step
///   (one optimistic, offline-safe [ProfileRepository.update]), not on every
///   tap, so "back" never leaves half-applied settings on the server.
/// * Finishing or skipping only flips the device flag; the router's redirect
///   listens to it and takes the user to Today (no navigation in here).
class OnboardingCubit extends Cubit<OnboardingState> {
  OnboardingCubit({
    required this._repo,
    required this._prefs,
    required this._profiles,
    required this._scheduler,
    this._clock = const SystemClock(),
  }) : super(_initial(_repo, _prefs, _profiles));

  final OnboardingRepository _repo;
  final OnboardingPrefs _prefs;
  final ProfileRepository _profiles;
  final NotificationScheduler _scheduler;
  final Clock _clock;

  static OnboardingState _initial(
    OnboardingRepository repo,
    OnboardingPrefs prefs,
    ProfileRepository profiles,
  ) {
    final saved = repo.loadProgress();
    if (saved != null) {
      return OnboardingState(
        step: saved.step,
        programStart: saved.programStart,
        cityId: saved.cityId,
        targets: saved.targets,
      );
    }
    final profile = profiles.current();
    return OnboardingState(
      step: OnboardingStep.welcome,
      programStart: ProgramCalendar.sundayOnOrBefore(profile.programStart),
      cityId: profile.city,
      targets: prefs.read(),
    );
  }

  DateTime get today => Dates.dateOnly(_clock.now());

  /// The Sunday options offered on the program-start step: the coming
  /// Sunday (today if it is Sunday) and the one after.
  List<DateTime> get sundayChoices {
    final next = ProgramCalendar.sundayOnOrBefore(Dates.addDays(today, 6));
    return [next, Dates.addDays(next, 7)];
  }

  /// "Week N · phase M" preview for the chosen start, as seen today.
  ({int week, int phase}) get preview {
    final cal = ProgramCalendar(state.programStart);
    final week = cal.week(today);
    return (week: week, phase: ProgramCalendar.phaseForWeek(week));
  }

  // ------------------------------------------------------------- navigation

  Future<void> next() async {
    if (state.isLast || state.busy) return;
    if (state.step == OnboardingStep.notifications) {
      await _saveChoices();
    }
    await _goTo(OnboardingStep.values[state.step.index + 1]);
  }

  Future<void> back() async {
    if (state.isFirst || state.isLast || state.busy) return;
    await _goTo(OnboardingStep.values[state.step.index - 1]);
  }

  Future<void> _goTo(OnboardingStep step) async {
    emit(state.copyWith(step: step));
    if (step == OnboardingStep.notifications) unawaited(refreshPermission());
    if (step != OnboardingStep.done) await _persist();
  }

  /// Leaves the onboarding without saving anything else.
  Future<void> skip() => _repo.markDone();

  /// The final "فوت على يومك".
  Future<void> finish() => _repo.markDone();

  // ---------------------------------------------------------------- choices

  Future<void> setProgramStart(DateTime date) async {
    emit(state.copyWith(programStart: ProgramCalendar.sundayOnOrBefore(date)));
    await _persist();
  }

  Future<void> setCity(String cityId) async {
    emit(state.copyWith(cityId: cityId));
    await _persist();
  }

  Future<void> setTargets(OnboardingTargets targets) async {
    emit(state.copyWith(targets: targets));
    await _persist();
  }

  // ---------------------------------------------------------- notifications

  Future<void> refreshPermission() async {
    try {
      final status = await _scheduler.permissionStatus();
      if (!isClosed) emit(state.copyWith(permission: status));
    } catch (e) {
      debugPrint('Onboarding: permission status failed: $e');
    }
  }

  /// The user read why and tapped "فعّل": ask the OS, then move on either way.
  Future<void> enableNotifications() async {
    if (state.busy) return;
    emit(state.copyWith(busy: true));
    var granted = false;
    try {
      granted = await _scheduler.requestPermission();
    } catch (e) {
      debugPrint('Onboarding: permission request failed: $e');
    }
    emit(
      state.copyWith(
        busy: false,
        permission: granted
            ? NotificationPermissionStatus.granted
            : NotificationPermissionStatus.denied,
      ),
    );
    await next();
  }

  // ------------------------------------------------------------------ saving

  Future<void> _saveChoices() async {
    emit(state.copyWith(busy: true, saveFailed: false));
    var failed = false;
    try {
      await _prefs.save(state.targets);
      final current = _profiles.current();
      if (current.programStart != state.programStart || current.city != state.cityId) {
        await _profiles.update(
          current.copyWith(programStart: state.programStart, city: state.cityId),
        );
      }
    } catch (e) {
      debugPrint('Onboarding: saving choices failed: $e');
      failed = true;
    }
    try {
      // City / start changed → prayer and weekly reminders move too.
      await _scheduler.rescheduleAll();
    } catch (e) {
      debugPrint('Onboarding: reschedule failed: $e');
    }
    emit(state.copyWith(busy: false, saveFailed: failed));
  }

  Future<void> _persist() => _repo.saveProgress(
    OnboardingProgress(
      step: state.step,
      programStart: state.programStart,
      cityId: state.cityId,
      targets: state.targets,
    ),
  );
}
