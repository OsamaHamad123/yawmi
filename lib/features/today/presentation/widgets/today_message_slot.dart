import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection.dart';
import '../../../../core/storage/local_store.dart';
import '../../../../core/utils/dates.dart';
import '../../../comeback/presentation/comeback_card.dart';
import '../../../comeback/presentation/comeback_cubit.dart';
import '../../../milestones/presentation/milestones_cubit.dart';
import '../../../milestones/presentation/widgets/milestone_card.dart';
import '../../../notifications/presentation/anti_nag_card.dart';
import '../../../notifications/presentation/anti_nag_cubit.dart';
import '../../domain/today_message.dart';

/// The one message card of the day on Today (UX audit wave B): asks the
/// comeback, anti-nag and milestone sources whether they have something,
/// and shows at most one, by [TodayMessagePolicy] (comeback > anti-nag >
/// milestone; a date that already showed one sticks to it).
///
/// Every source is optional (a feature that isn't registered = nothing to
/// say), and injectable for tests.
class TodayMessageSlot extends StatefulWidget {
  const TodayMessageSlot({
    super.key,
    required this.date,
    required this.onMoveNag,
    this.nag,
    this.comeback,
    this.milestones,
    this.store,
  });

  final DateTime date;
  final AntiNagCubit? nag;

  /// Where the anti-nag "move it" action goes (Settings).
  final VoidCallback onMoveNag;

  /// Defaults to `sl<ComebackCubit>()` / `sl<MilestonesCubit>()` /
  /// `sl<LocalStore>()` when registered.
  final ComebackCubit? comeback;
  final MilestonesCubit? milestones;
  final LocalStore? store;

  @override
  State<TodayMessageSlot> createState() => _TodayMessageSlotState();
}

class _TodayMessageSlotState extends State<TodayMessageSlot> {
  ComebackCubit? _comeback;
  MilestonesCubit? _milestones;
  LocalStore? _store;
  final _owned = <Cubit<Object?>>[];
  AppLifecycleListener? _lifecycle;

  /// What [widget.date] showed (mirrors the store; the only memory in tests).
  TodayMessage? _shown;
  String? _shownKey;

  static T? _resolve<T extends Object>(T? given) =>
      given ?? (sl.isRegistered<T>() ? sl<T>() : null);

  @override
  void initState() {
    super.initState();
    _store = _resolve(widget.store);
    _comeback = widget.comeback;
    if (_comeback == null && sl.isRegistered<ComebackCubit>()) {
      _owned.add(_comeback = sl<ComebackCubit>());
    }
    _milestones = widget.milestones;
    if (_milestones == null && sl.isRegistered<MilestonesCubit>()) {
      _owned.add(_milestones = sl<MilestonesCubit>());
    }
    _comeback?.load();
    if (_milestones case final m?) unawaited(m.load());
    if (_comeback case final c?) _lifecycle = AppLifecycleListener(onResume: c.load);
  }

  @override
  void didUpdateWidget(TodayMessageSlot old) {
    super.didUpdateWidget(old);
    if (Dates.key(old.date) != Dates.key(widget.date)) _comeback?.load();
  }

  @override
  void dispose() {
    _lifecycle?.dispose();
    for (final c in _owned) {
      unawaited(c.close());
    }
    super.dispose();
  }

  Set<TodayMessage> _active() => {
    if (_comeback?.state case final c? when c.offer != null || c.inWeek) TodayMessage.comeback,
    if (widget.nag?.state.kind != null) TodayMessage.antiNag,
    if (_milestones?.state.card != null) TodayMessage.milestone,
  };

  TodayMessage? _shownToday() {
    final key = Dates.key(widget.date);
    if (_shownKey != key) {
      _shownKey = key;
      _shown = switch (_store) {
        final s? => TodayMessagePolicy.shownOn(s, widget.date),
        null => null,
      };
    }
    return _shown;
  }

  void _remember(TodayMessage m) {
    if (_shown == m) return;
    _shown = m;
    if (_store case final s?) unawaited(TodayMessagePolicy.remember(s, widget.date, m));
  }

  Widget _pick() {
    final m = TodayMessagePolicy.pick(_active(), shownToday: _shownToday());
    if (m == null) return const SizedBox.shrink();
    _remember(m);
    return switch (m) {
      TodayMessage.comeback => ComebackCard(date: widget.date, cubit: _comeback),
      TodayMessage.antiNag => AntiNagCard(cubit: widget.nag!, onMove: widget.onMoveNag),
      TodayMessage.milestone => MilestoneCard(cubit: _milestones),
    };
  }

  @override
  Widget build(BuildContext context) => _watch<ComebackCubit, ComebackState>(
    _comeback,
    () => _watch<AntiNagCubit, AntiNagState>(
      widget.nag,
      () => _watch<MilestonesCubit, MilestonesState>(_milestones, _pick),
    ),
  );

  static Widget _watch<C extends StateStreamable<S>, S>(C? cubit, Widget Function() child) =>
      cubit == null ? child() : BlocBuilder<C, S>(bloc: cubit, builder: (_, _) => child());
}
