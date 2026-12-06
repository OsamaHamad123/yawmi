import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../../core/router/routes.dart';
import '../../today/presentation/today_actions.dart';
import '../../today/presentation/today_cubit.dart';
import '../domain/catch_up_plan.dart';
import 'catch_up_card.dart';
import 'catch_up_cubit.dart';

/// The nightly 30-second catch-up (`/catch-up`): one card per thing not
/// logged today, answered by a swipe or a button, then the evening ritual.
class CatchUpPage extends StatefulWidget {
  const CatchUpPage({super.key, this.today});

  /// Defaults to the session's shared Today cubit.
  final TodayCubit? today;

  @override
  State<CatchUpPage> createState() => _CatchUpPageState();
}

class _CatchUpPageState extends State<CatchUpPage> {
  late final TodayCubit _today = widget.today ?? (sl<TodayCubit>()..ensureLoaded());
  late final CatchUpCubit _cubit = CatchUpCubit(_today);

  @override
  void dispose() {
    unawaited(_cubit.close());
    super.dispose();
  }

  void _leave() {
    if (!mounted) return;
    if (context.canPop()) {
      context.pop();
    } else {
      context.go(Routes.today);
    }
  }

  Future<void> _toRitual() async {
    await TodayActions(_today).openShutdown(context, offerCatchUp: false);
    _leave();
  }

  @override
  Widget build(BuildContext context) => BlocProvider.value(
    value: _cubit,
    child: BlocConsumer<CatchUpCubit, CatchUpState>(
      listenWhen: (a, b) => !a.done && b.done,
      listener: (_, s) {
        if (s.saved > 0) DsHaptics.success();
      },
      builder: (context, s) => Scaffold(
        backgroundColor: context.ds.colors.bg,
        appBar: AppBar(
          leading: DsIconButton(
            icon: DsIcons.x,
            semanticLabel: CatchUpStrings.close,
            onPressed: _leave,
          ),
          title: const Text(CatchUpStrings.title),
          actions: [
            if (_cubit.canGoBack)
              DsButton(
                key: const ValueKey('catch-up-back'),
                label: CatchUpStrings.back,
                icon: DsIcons.arrowCounterClockwise,
                variant: DsButtonVariant.ghost,
                size: DsButtonSize.small,
                onPressed: () => unawaited(_cubit.back()),
              ),
          ],
        ),
        body: SafeArea(
          child: s.done
              ? _DoneView(saved: s.saved, asked: s.items.length, onNext: _toRitual, onLater: _leave)
              : _CardsView(state: s, cubit: _cubit),
        ),
      ),
    ),
  );
}

class _CardsView extends StatelessWidget {
  const _CardsView({required this.state, required this.cubit});

  final CatchUpState state;
  final CatchUpCubit cubit;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final item = state.current!;
    final total = state.items.length;
    return Padding(
      padding: EdgeInsets.all(ds.space.screen),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            CatchUpStrings.progress(state.index + 1, total),
            style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
          ),
          SizedBox(height: ds.space.x2),
          DsProgressBar(
            value: state.index / total,
            semanticLabel: CatchUpStrings.title,
            semanticValue: CatchUpStrings.progress(state.index + 1, total),
          ),
          SizedBox(height: ds.space.x4),
          Expanded(
            child: AnimatedSwitcher(
              duration: context.motionBase,
              child: CatchUpCard(
                key: ValueKey(state.index),
                item: item,
                onChoice: (c) => unawaited(cubit.answer(c)),
                onOtherTime: () => unawaited(_pickTime(context, item)),
              ),
            ),
          ),
          SizedBox(height: ds.space.x3),
          Text(
            item is CatchUpPrayer ? CatchUpStrings.swipeHint : CatchUpStrings.swipeHintNoLate,
            textAlign: TextAlign.center,
            style: ds.type.caption.copyWith(color: ds.colors.inkMuted),
          ),
        ],
      ),
    );
  }

  Future<void> _pickTime(BuildContext context, CatchUpItem item) async {
    final usual = item is CatchUpWake ? item.usual : null;
    final picked = await showTimePicker(
      context: context,
      initialTime: usual == null
          ? const TimeOfDay(hour: 7, minute: 0)
          : TimeOfDay(hour: usual ~/ 60, minute: usual % 60),
    );
    if (picked == null) return;
    await cubit.answerWake(picked.hour, picked.minute);
  }
}

class _DoneView extends StatelessWidget {
  const _DoneView({
    required this.saved,
    required this.asked,
    required this.onNext,
    required this.onLater,
  });

  final int saved;
  final int asked;
  final VoidCallback onNext;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Padding(
      padding: EdgeInsets.all(ds.space.screen),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DsIcon(DsIconsFill.checkCircle, size: 64, color: ds.colors.success),
          SizedBox(height: ds.space.x4),
          Semantics(
            liveRegion: true,
            child: Text(
              CatchUpStrings.doneTitle,
              textAlign: TextAlign.center,
              style: ds.type.headline,
            ),
          ),
          SizedBox(height: ds.space.x2),
          Text(
            asked == 0 ? CatchUpStrings.doneNothing : CatchUpStrings.doneSaved(saved),
            textAlign: TextAlign.center,
            style: ds.type.body.copyWith(color: ds.colors.inkMuted),
          ),
          SizedBox(height: ds.space.x8),
          DsButton(
            key: const ValueKey('catch-up-ritual'),
            label: CatchUpStrings.doneNext,
            icon: DsIcons.moonStars,
            size: DsButtonSize.large,
            expand: true,
            onPressed: onNext,
          ),
          SizedBox(height: ds.space.x2),
          DsButton(
            label: CatchUpStrings.doneLater,
            variant: DsButtonVariant.ghost,
            expand: true,
            onPressed: onLater,
          ),
        ],
      ),
    );
  }
}
