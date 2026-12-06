import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/di/injection.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../quran/presentation/widgets/hifz_checkin_card.dart';
import 'checkin_cubit.dart';
import 'checkin_state.dart';
import 'checkin_steps.dart';

/// Full-screen Friday check-in (UX §4.6): 4 core steps plus the optional
/// ones of this week (area counters, monthly body check-in). Pushed from Week with a
/// plain MaterialPageRoute. [cubit] is injectable for widget tests.
class CheckinPage extends StatelessWidget {
  const CheckinPage({super.key, this.cubit});

  final CheckinCubit? cubit;

  @override
  Widget build(BuildContext context) => BlocProvider<CheckinCubit>(
    create: (_) => (cubit ?? sl<CheckinCubit>())..load(),
    child: BlocConsumer<CheckinCubit, CheckinState>(
      listenWhen: (a, b) => a.status != b.status,
      listener: (context, state) {
        if (state.status == CheckinStatus.saved) DsHaptics.success();
        if (state.status == CheckinStatus.error) {
          showDsUndoSnackBar(context, message: WeekStrings.saveError);
        }
      },
      builder: (context, state) => _CheckinScaffold(state: state),
    ),
  );
}

class _CheckinScaffold extends StatelessWidget {
  const _CheckinScaffold({required this.state});

  final CheckinState state;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final cubit = context.read<CheckinCubit>();
    final checkin = state.checkin;
    if (state.status == CheckinStatus.saved) return _SavedView(state: state);
    return PopScope(
      // System back walks the steps back before leaving.
      canPop: state.step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) cubit.back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: state.step == 0
              ? DsIconButton(
                  icon: DsIcons.x,
                  semanticLabel: WeekStrings.close,
                  onPressed: () => Navigator.of(context).maybePop(),
                )
              : DsIconButton(
                  // Like Material's arrow_back: arrowLeft mirrors in RTL, so
                  // "back" points to the right (→). arrowRight would point ←,
                  // which reads as "forward" in Arabic.
                  icon: DsIcons.arrowLeft,
                  semanticLabel: WeekStrings.back,
                  onPressed: cubit.back,
                ),
          title: Text(WeekStrings.stepOf(state.step + 1, state.stepCount)),
          actions: [
            _StepDots(step: state.step, count: state.stepCount),
            SizedBox(width: ds.space.x4),
          ],
        ),
        body: checkin == null
            ? const DsLoading()
            : SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: ListView(
                        padding: EdgeInsetsDirectional.all(ds.space.screen),
                        children: [
                          checkinStepView(state.current, state, checkin),
                          // F6: optional hifz card next to the week's numbers.
                          if (state.current == CheckinStep.numbers &&
                              HifzCheckinCard.isAvailable) ...[
                            SizedBox(height: ds.space.x4),
                            HifzCheckinCard(weekStart: checkin.weekStart),
                          ],
                        ],
                      ),
                    ),
                    Padding(
                      padding: EdgeInsetsDirectional.fromSTEB(
                        ds.space.screen,
                        ds.space.x2,
                        ds.space.screen,
                        ds.space.x4,
                      ),
                      child: state.isLast
                          ? DsButton(
                              label: WeekStrings.finish,
                              icon: DsIcons.check,
                              expand: true,
                              loading: state.status == CheckinStatus.saving,
                              onPressed: cubit.finish,
                            )
                          : DsButton(
                              // An optional step with nothing typed: same
                              // action, but say it is fine to skip.
                              label: state.canSkip ? WeeklyLogStrings.skip : WeekStrings.next,
                              expand: true,
                              onPressed: cubit.next,
                            ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _StepDots extends StatelessWidget {
  const _StepDots({required this.step, required this.count});

  final int step;
  final int count;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            Container(
              width: 8,
              height: 8,
              margin: EdgeInsetsDirectional.only(start: ds.space.x1),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i <= step ? ds.colors.primary : ds.colors.line,
              ),
            ),
        ],
      ),
    );
  }
}

class _SavedView extends StatelessWidget {
  const _SavedView({required this.state});

  final CheckinState state;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: EdgeInsetsDirectional.all(ds.space.x6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const DsSpotIllustration(icon: DsIconsDuotone.checkCircle),
                SizedBox(height: ds.space.x6),
                Text(
                  WeekStrings.nextWeekReady(state.week + 1),
                  style: ds.type.headline,
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: ds.space.x2),
                Text(
                  state.claudeReview != null
                      ? WeekStrings.claudeAlreadyWrote
                      : WeekStrings.savedTitle,
                  style: ds.type.body.copyWith(color: ds.colors.inkMuted),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: ds.space.x8),
                DsButton(
                  label: WeekStrings.close,
                  expand: true,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
