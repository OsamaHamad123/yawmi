import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';
import '../../../money/presentation/widgets/money_format.dart';
import '../../domain/work_summary.dart';
import '../work_cubit.dart';
import 'work_sheet.dart';

/// Today's work in two rows (plan v3: work comes first): the client timer
/// and the outreach count X/3. Tapping the first row opens clients, owed
/// hours and manual entry.
class WorkStrip extends StatefulWidget {
  const WorkStrip({
    super.key,
    required this.date,
    required this.live,
    required this.outreach,
    required this.outreachTarget,
    required this.onOutreachAdd,
    required this.onOutreachRemove,
    this.now = DateTime.now,
  });

  final DateTime date;
  final bool live;
  final int outreach;
  final int outreachTarget;
  final VoidCallback onOutreachAdd;
  final VoidCallback onOutreachRemove;
  final DateTime Function() now;

  @override
  State<WorkStrip> createState() => _WorkStripState();
}

class _WorkStripState extends State<WorkStrip> {
  Timer? _tick;

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  /// Redraws the elapsed time while a timer runs (minute precision).
  void _syncTick(bool running) {
    if (running && _tick == null) {
      _tick = Timer.periodic(const Duration(seconds: 20), (_) {
        if (mounted) setState(() {});
      });
    } else if (!running) {
      _tick?.cancel();
      _tick = null;
    }
  }

  Future<void> _toggleTimer(WorkCubit cubit, {bool stop = false}) async {
    final s = cubit.state;
    if (s.paused && !stop) return cubit.resume();
    if (s.running) {
      final session = await cubit.stop();
      if (session == null || !mounted) return;
      final name = s.clientById(session.clientId)?.name ?? '';
      ScaffoldMessenger.maybeOf(context)
        ?..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(WorkStrings.saved(name, session.minutes))));
      return;
    }
    final clientId = await pickClient(context, cubit);
    if (clientId != null) await cubit.start(clientId);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    return BlocBuilder<WorkCubit, WorkState>(
      builder: (context, s) {
        final cubit = context.read<WorkCubit>();
        final running = widget.live && s.running;
        final paused = running && s.paused;
        _syncTick(running && !paused);
        final minutes = s.minutesOn(widget.date);
        final String subtitle;
        if (paused) {
          final worked = WorkSummary.timerMinutes(s.timerStartedAt!, s.timerPausedAt!);
          subtitle = WorkStrings.pausedFor(s.clientById(s.timerClientId)?.name ?? '', worked);
        } else if (running) {
          final elapsed = WorkSummary.timerMinutes(s.timerStartedAt!, widget.now());
          subtitle = WorkStrings.runningFor(s.clientById(s.timerClientId)?.name ?? '', elapsed);
        } else if (s.clients.isEmpty) {
          subtitle = WorkStrings.noClient;
        } else {
          final owed = _owedText(s.balances);
          subtitle = owed == null
              ? WorkStrings.hoursToday(minutes)
              : '${WorkStrings.hoursToday(minutes)} · $owed';
        }
        final done = widget.outreach >= widget.outreachTarget;
        return DsCard(
          padding: EdgeInsets.zero,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: DsListRow(
                      key: const ValueKey('work-strip'),
                      leadingIcon: DsIcons.briefcase,
                      title: WorkStrings.today,
                      subtitle: subtitle,
                      onTap: () => showWorkSheet(context, cubit),
                    ),
                  ),
                  // On a break (from the notification): play resumes, and a
                  // separate stop saves what was worked before it.
                  if (paused)
                    DsIconButton(
                      key: const ValueKey('work-timer-stop'),
                      icon: DsIconsFill.check,
                      semanticLabel: WorkStrings.stop,
                      haptic: DsHaptic.log,
                      onPressed: () => unawaited(_toggleTimer(cubit, stop: true)),
                    ),
                  if (widget.live)
                    DsIconButton(
                      key: const ValueKey('work-timer'),
                      icon: running && !paused ? DsIconsFill.pause : DsIconsFill.play,
                      semanticLabel: paused
                          ? WorkStrings.resume
                          : (running ? WorkStrings.stop : WorkStrings.start),
                      variant: running ? DsIconButtonVariant.filled : DsIconButtonVariant.tonal,
                      haptic: DsHaptic.log,
                      onPressed: () => unawaited(_toggleTimer(cubit)),
                    ),
                  SizedBox(width: ds.space.x2),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: DsListRow(
                      key: const ValueKey('work-outreach'),
                      leadingIcon: DsIcons.chatCircleDots,
                      leadingColor: done ? c.success : null,
                      title: WorkStrings.outreach,
                      subtitle: WorkStrings.outreachHint,
                      trailingText: WorkStrings.outreachOf(widget.outreach, widget.outreachTarget),
                      onTap: widget.onOutreachAdd,
                    ),
                  ),
                  if (widget.outreach > 0)
                    DsIconButton(
                      key: const ValueKey('work-outreach-minus'),
                      icon: DsIconsBold.minus,
                      iconSize: 18,
                      semanticLabel: WorkStrings.outreachRemove,
                      onPressed: widget.onOutreachRemove,
                    ),
                  DsIconButton(
                    key: const ValueKey('work-outreach-plus'),
                    icon: DsIconsBold.plus,
                    iconSize: 20,
                    color: c.primary,
                    semanticLabel: WorkStrings.outreachAdd,
                    haptic: DsHaptic.log,
                    onPressed: widget.onOutreachAdd,
                  ),
                  SizedBox(width: ds.space.x2),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}

/// "$165 + ٢٬٠٠٠ ج.م" across clients with a rate; null when nothing owed.
String? _owedText(List<ClientBalance> balances) {
  final byCurrency = <Object, double>{};
  for (final b in balances) {
    final owed = b.owed;
    if (owed != null && owed > 0) byCurrency[b.currency] = (byCurrency[b.currency] ?? 0) + owed;
  }
  if (byCurrency.isEmpty) return null;
  return [
    for (final b in balances)
      if (byCurrency.remove(b.currency) case final v?) MoneyFormat.amount(v, b.currency),
  ].join(' + ');
}
