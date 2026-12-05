import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../notifications/domain/notification_permission.dart';
import '../domain/onboarding_repository.dart';
import 'onboarding_cubit.dart';
import 'onboarding_state.dart';
import 'widgets/onboarding_frame.dart';
import 'widgets/onboarding_steps.dart';

/// Full-screen first-run flow (03-ux §4.1). Route: `/onboarding`.
class OnboardingPage extends StatelessWidget {
  const OnboardingPage({super.key});

  @override
  Widget build(BuildContext context) => BlocProvider(
        create: (_) => sl<OnboardingCubit>(),
        child: const OnboardingView(),
      );
}

/// Separate from [OnboardingPage] so tests can provide their own cubit.
class OnboardingView extends StatelessWidget {
  const OnboardingView({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<OnboardingCubit, OnboardingState>(
      builder: (context, state) {
        final cubit = context.read<OnboardingCubit>();
        return PopScope(
          // System back walks the steps backwards instead of leaving the app.
          canPop: state.isFirst || state.isLast,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) cubit.back();
          },
          child: OnboardingFrame(
            state: state,
            onBack: state.isFirst || state.isLast ? null : cubit.back,
            onSkip: state.isLast ? null : cubit.skip,
            primaryLabel: _primaryLabel(state),
            onPrimary: state.busy ? null : () => _primary(cubit, state),
            secondaryLabel: state.step == OnboardingStep.notifications && !_granted(state)
                ? OnboardingStrings.notifNotNow
                : null,
            onSecondary: state.busy ? null : cubit.next,
            child: switch (state.step) {
              OnboardingStep.welcome => const WelcomeStep(),
              OnboardingStep.programStart => ProgramStartStep(state: state),
              OnboardingStep.city => CityStep(state: state),
              OnboardingStep.targets => TargetsStep(state: state),
              OnboardingStep.notifications => NotificationsStep(state: state),
              OnboardingStep.done => DoneStep(state: state),
            },
          ),
        );
      },
    );
  }

  static bool _granted(OnboardingState s) => s.permission == NotificationPermissionStatus.granted;

  static String _primaryLabel(OnboardingState state) => switch (state.step) {
        OnboardingStep.welcome => OnboardingStrings.welcomeCta,
        OnboardingStep.notifications when !_granted(state) => OnboardingStrings.notifEnable,
        OnboardingStep.done => OnboardingStrings.doneCta,
        _ => OnboardingStrings.next,
      };

  static Future<void> _primary(OnboardingCubit cubit, OnboardingState state) {
    return switch (state.step) {
      OnboardingStep.notifications when !_granted(state) => cubit.enableNotifications(),
      OnboardingStep.done => cubit.finish(),
      _ => cubit.next(),
    };
  }
}
