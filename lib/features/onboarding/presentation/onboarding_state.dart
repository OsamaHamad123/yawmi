import 'package:equatable/equatable.dart';

import '../../notifications/domain/notification_permission.dart';
import '../domain/onboarding_repository.dart';
import '../domain/onboarding_targets.dart';

class OnboardingState extends Equatable {
  const OnboardingState({
    required this.step,
    required this.programStart,
    required this.cityId,
    required this.targets,
    this.permission,
    this.busy = false,
    this.saveFailed = false,
  });

  final OnboardingStep step;

  /// Always a Sunday.
  final DateTime programStart;
  final String cityId;
  final OnboardingTargets targets;

  /// Null until the notifications step checked it.
  final NotificationPermissionStatus? permission;

  /// Saving or waiting for the system permission dialog.
  final bool busy;

  /// The profile could not be written (it is still queued offline).
  final bool saveFailed;

  /// 1-based position for the dots / TalkBack ("الخطوة ٢ من ٦").
  int get position => step.index + 1;
  static int get total => OnboardingStep.values.length;

  bool get isFirst => step == OnboardingStep.values.first;
  bool get isLast => step == OnboardingStep.values.last;

  OnboardingState copyWith({
    OnboardingStep? step,
    DateTime? programStart,
    String? cityId,
    OnboardingTargets? targets,
    NotificationPermissionStatus? permission,
    bool? busy,
    bool? saveFailed,
  }) =>
      OnboardingState(
        step: step ?? this.step,
        programStart: programStart ?? this.programStart,
        cityId: cityId ?? this.cityId,
        targets: targets ?? this.targets,
        permission: permission ?? this.permission,
        busy: busy ?? this.busy,
        saveFailed: saveFailed ?? this.saveFailed,
      );

  @override
  List<Object?> get props => [step, programStart, cityId, targets, permission, busy, saveFailed];
}
