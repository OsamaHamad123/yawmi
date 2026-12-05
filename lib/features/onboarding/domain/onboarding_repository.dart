import 'package:equatable/equatable.dart';

import 'onboarding_targets.dart';

/// The onboarding screens, in order.
enum OnboardingStep { welcome, programStart, city, targets, notifications, done }

/// A half-finished onboarding, saved after every step so closing the app
/// mid-way resumes where the user left off.
class OnboardingProgress extends Equatable {
  const OnboardingProgress({
    required this.step,
    required this.programStart,
    required this.cityId,
    required this.targets,
  });

  final OnboardingStep step;
  final DateTime programStart;
  final String cityId;
  final OnboardingTargets targets;

  Map<String, dynamic> toJson() => {
        'step': step.name,
        'program_start':
            '${programStart.year.toString().padLeft(4, '0')}-'
            '${programStart.month.toString().padLeft(2, '0')}-'
            '${programStart.day.toString().padLeft(2, '0')}',
        'city': cityId,
        'targets': targets.toJson(),
      };

  /// Returns null when the saved data is unreadable (start over instead of crashing).
  static OnboardingProgress? tryFromJson(Map<String, dynamic>? json) {
    if (json == null) return null;
    final step = OnboardingStep.values.asNameMap()[json['step']];
    final start = DateTime.tryParse(json['program_start'] as String? ?? '');
    final city = json['city'] as String?;
    if (step == null || start == null || city == null) return null;
    final targets = json['targets'];
    return OnboardingProgress(
      step: step,
      programStart: DateTime(start.year, start.month, start.day),
      cityId: city,
      targets: targets is Map<String, dynamic>
          ? OnboardingTargets.fromJson(targets)
          : const OnboardingTargets(),
    );
  }

  @override
  List<Object?> get props => [step, programStart, cityId, targets];
}

/// Whether this device has been through the onboarding, plus the resumable
/// draft. Device-level on purpose ("once after the first sign-in on a
/// device"): signing out and back in does not show it again.
abstract interface class OnboardingRepository {
  bool get isDone;

  /// Emits whenever [isDone] changes (the router re-runs its redirect).
  Stream<bool> get doneChanges;

  OnboardingProgress? loadProgress();
  Future<void> saveProgress(OnboardingProgress progress);

  /// Finishes (or skips) the onboarding for good and drops the draft.
  Future<void> markDone();
}

/// Targets storage ("small OnboardingPrefs for now").
abstract interface class OnboardingPrefs {
  OnboardingTargets read();
  Future<void> save(OnboardingTargets targets);
}
