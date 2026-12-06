import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../onboarding_state.dart';

/// Shared chrome of every onboarding step: back arrow + progress dots +
/// skip on top, the step in the middle, and the thumb-zone buttons at the
/// bottom (primary is full width, 56dp).
class OnboardingFrame extends StatelessWidget {
  const OnboardingFrame({
    super.key,
    required this.state,
    required this.child,
    required this.primaryLabel,
    required this.onPrimary,
    this.onBack,
    this.onSkip,
    this.secondaryLabel,
    this.onSecondary,
  });

  final OnboardingState state;
  final Widget child;
  final String primaryLabel;
  final VoidCallback? onPrimary;
  final VoidCallback? onBack;
  final VoidCallback? onSkip;
  final String? secondaryLabel;
  final VoidCallback? onSecondary;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              height: 56,
              child: Row(
                children: [
                  // Back arrow: Icons.arrow_back flips to → automatically in RTL.
                  SizedBox(
                    width: 56,
                    child: onBack == null
                        ? null
                        : IconButton(
                            tooltip: OnboardingStrings.back,
                            onPressed: onBack,
                            icon: const Icon(Icons.arrow_back),
                          ),
                  ),
                  Expanded(
                    child: Center(child: _Dots(state: state)),
                  ),
                  SizedBox(
                    width: 72,
                    child: onSkip == null
                        ? null
                        : TextButton(onPressed: onSkip, child: const Text(OnboardingStrings.skip)),
                  ),
                ],
              ),
            ),
            Expanded(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: KeyedSubtree(
                  key: ValueKey(state.step),
                  child: SingleChildScrollView(
                    padding: EdgeInsetsDirectional.symmetric(
                      horizontal: context.ds.space.x6,
                      vertical: context.ds.space.x4,
                    ),
                    child: child,
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsetsDirectional.fromSTEB(
                context.ds.space.x6,
                context.ds.space.x2,
                context.ds.space.x6,
                context.ds.space.x4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  FilledButton(
                    onPressed: onPrimary,
                    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                    child: state.busy
                        ? const SizedBox.square(
                            dimension: 22,
                            child: CircularProgressIndicator(strokeWidth: 2.5),
                          )
                        : Text(primaryLabel),
                  ),
                  if (secondaryLabel != null)
                    TextButton(
                      onPressed: onSecondary,
                      style: TextButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                      child: Text(secondaryLabel!),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dots fill from the start side (right in RTL).
class _Dots extends StatelessWidget {
  const _Dots({required this.state});

  final OnboardingState state;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      label: OnboardingStrings.stepOf(state.position, OnboardingState.total),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < OnboardingState.total; i++)
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: EdgeInsetsDirectional.symmetric(horizontal: context.ds.space.x1),
              width: i == state.step.index ? 18 : 8,
              height: 8,
              decoration: BoxDecoration(
                color: i <= state.step.index ? scheme.primary : scheme.outlineVariant,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
        ],
      ),
    );
  }
}
