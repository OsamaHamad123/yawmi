import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/di/injection.dart';
import '../../../core/l10n/strings_ar.dart';
import 'comeback_cubit.dart';

/// Today, above everything else: the "welcome back" card after 3+ quiet
/// days (D3), or during a comeback week the small "نص الكمية" hint.
/// Re-checks on app resume (Today stays mounted for days in the shell's
/// IndexedStack, so "opening the app" after a break is a resume) and when
/// the shown [date] changes (day rollover).
class ComebackCard extends StatefulWidget {
  const ComebackCard({super.key, required this.date, this.cubit});

  final DateTime date;

  /// Injectable for tests; defaults to `sl<ComebackCubit>()`.
  final ComebackCubit? cubit;

  @override
  State<ComebackCard> createState() => _ComebackCardState();
}

class _ComebackCardState extends State<ComebackCard> {
  ComebackCubit? _cubit;
  bool _owns = false;
  AppLifecycleListener? _lifecycle;

  @override
  void initState() {
    super.initState();
    _cubit = widget.cubit;
    if (_cubit == null && sl.isRegistered<ComebackCubit>()) {
      _cubit = sl<ComebackCubit>();
      _owns = true;
    }
    if (_cubit case final c?) {
      c.load();
      _lifecycle = AppLifecycleListener(onResume: c.load);
    }
  }

  @override
  void didUpdateWidget(ComebackCard old) {
    super.didUpdateWidget(old);
    if (old.date != widget.date) _cubit?.load();
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    if (_owns) unawaited(_cubit!.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cubit = _cubit;
    if (cubit == null) return const SizedBox.shrink();
    return BlocBuilder<ComebackCubit, ComebackState>(
      bloc: cubit,
      builder: (context, s) {
        final ds = context.ds;
        final Widget? card = switch (s) {
          ComebackState(:final offer?) => _Welcome(
            quietDays: offer.quietDays,
            onAccept: () async {
              await cubit.accept();
              if (context.mounted) {
                showDsUndoSnackBar(context, message: ComebackStrings.accepted);
              }
            },
            onDecline: () => unawaited(cubit.decline()),
          ),
          ComebackState(inWeek: true) => _WeekHint(
            state: s,
            onEnd: () => unawaited(cubit.endWeek()),
          ),
          _ => null,
        };
        if (card == null) return const SizedBox.shrink();
        return Padding(
          padding: EdgeInsets.only(bottom: ds.space.x3),
          child: card,
        );
      },
    );
  }
}

class _Welcome extends StatelessWidget {
  const _Welcome({required this.quietDays, required this.onAccept, required this.onDecline});

  final int quietDays;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    return DsCard(
      key: const ValueKey('comeback-welcome'),
      title: ComebackStrings.title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(ComebackStrings.body(quietDays), style: ds.type.body),
          SizedBox(height: ds.space.x2),
          Text(ComebackStrings.offer, style: ds.type.body.copyWith(color: c.inkMuted)),
          SizedBox(height: ds.space.x4),
          DsButton(
            key: const ValueKey('comeback-accept'),
            label: ComebackStrings.accept,
            size: DsButtonSize.large,
            expand: true,
            haptic: DsHaptic.success,
            onPressed: onAccept,
          ),
          SizedBox(height: ds.space.x1),
          DsButton(
            key: const ValueKey('comeback-decline'),
            label: ComebackStrings.decline,
            variant: DsButtonVariant.ghost,
            expand: true,
            onPressed: onDecline,
          ),
        ],
      ),
    );
  }
}

class _WeekHint extends StatelessWidget {
  const _WeekHint({required this.state, required this.onEnd});

  final ComebackState state;
  final VoidCallback onEnd;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final targets = [
      ComebackStrings.quranHalf(state.quranPages),
      ComebackStrings.gymHalf(state.gymDays),
    ].join(' · ');
    return DsCard(
      key: const ValueKey('comeback-week'),
      padding: EdgeInsetsDirectional.fromSTEB(ds.space.x4, ds.space.x3, ds.space.x2, ds.space.x3),
      child: Row(
        children: [
          DsIcon(DsIcons.leaf, color: c.primary),
          SizedBox(width: ds.space.x3),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${ComebackStrings.weekTitle} · ${ComebackStrings.weekLeft(state.daysLeft)}',
                  style: ds.type.label,
                ),
                Text(targets, style: ds.type.caption.copyWith(color: c.inkMuted)),
                Text(ComebackStrings.weekNote, style: ds.type.caption.copyWith(color: c.inkMuted)),
              ],
            ),
          ),
          DsButton(
            key: const ValueKey('comeback-end'),
            label: ComebackStrings.endEarly,
            variant: DsButtonVariant.ghost,
            size: DsButtonSize.small,
            onPressed: onEnd,
          ),
        ],
      ),
    );
  }
}
