import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import 'focus_cubit.dart';
import 'focus_state.dart';
import 'widgets/focus_done_view.dart';
import 'widgets/focus_running_view.dart';
import 'widgets/focus_setup_view.dart';

/// Opens the timer as a full-screen page (plain MaterialPageRoute on the
/// root navigator, like the check-in: no router entry needed).
Future<void> openFocusPage(BuildContext context, {FocusCubit? cubit}) =>
    Navigator.of(
      context,
      rootNavigator: true,
    ).push(MaterialPageRoute<void>(builder: (_) => FocusPage(cubit: cubit)));

/// جلسة تركيز: setup (length from the plan + goal) → countdown with the
/// distraction button → done (counted on Today) + the distraction list.
///
/// The cubit is the app-wide session one; this page never closes it, so a
/// session keeps running (and gets counted) after the page is left.
class FocusPage extends StatefulWidget {
  const FocusPage({super.key, this.cubit});

  /// Injectable for widget tests; defaults to the session cubit.
  final FocusCubit? cubit;

  @override
  State<FocusPage> createState() => _FocusPageState();
}

class _FocusPageState extends State<FocusPage> {
  late final FocusCubit _cubit = widget.cubit ?? sl<FocusCubit>();

  @override
  void initState() {
    super.initState();
    unawaited(_cubit.load());
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: _cubit,
    child: BlocConsumer<FocusCubit, FocusState>(
      listenWhen: (a, b) => a.phase != b.phase,
      listener: (context, s) {
        if (s.phase == FocusPhase.done) DsHaptics.success();
      },
      builder: (context, s) => Scaffold(
        backgroundColor: context.ds.colors.bg,
        appBar: AppBar(
          leading: DsIconButton(
            icon: DsIcons.x,
            semanticLabel: FocusStrings.close,
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: const Text(FocusStrings.title),
        ),
        body: SafeArea(
          child: !s.loaded
              ? const DsLoading()
              : switch (s.phase) {
                  FocusPhase.setup => FocusSetupView(state: s),
                  FocusPhase.running ||
                  FocusPhase.paused => FocusRunningView(state: s),
                  FocusPhase.done => FocusDoneView(state: s),
                },
        ),
      ),
    ),
  );
}
