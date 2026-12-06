import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../today/presentation/widgets/today_format.dart';
import '../domain/catch_up_plan.dart';
import 'catch_up_cubit.dart';

/// One labelled answer of a card: a visible button, a TalkBack custom
/// action and (for yes / no / late) a swipe direction.
typedef _Option = ({String label, IconData? icon, VoidCallback onTap, bool primary});

/// The top card of the stack. Swipe right = yes, left = no, up = late
/// (prayers only). Every swipe also has a button below the question and a
/// Semantics custom action, so nothing needs a gesture.
class CatchUpCard extends StatefulWidget {
  const CatchUpCard({
    super.key,
    required this.item,
    required this.onChoice,
    required this.onOtherTime,
  });

  final CatchUpItem item;
  final ValueChanged<CatchUpChoice> onChoice;

  /// "وقت تاني" on the wake card (opens a time picker).
  final VoidCallback onOtherTime;

  @override
  State<CatchUpCard> createState() => _CatchUpCardState();
}

class _CatchUpCardState extends State<CatchUpCard> {
  /// Past this many logical pixels a release counts as a swipe.
  static const _threshold = 96.0;

  Offset _drag = Offset.zero;

  bool get _allowsLate => widget.item is CatchUpPrayer;

  void _end(DragEndDetails _) {
    final d = _drag;
    CatchUpChoice? choice;
    // Physical directions on purpose: "right = yes" in RTL too, like
    // every card-swipe app the user knows.
    if (d.dx.abs() >= d.dy.abs()) {
      if (d.dx > _threshold) choice = CatchUpChoice.yes;
      if (d.dx < -_threshold) choice = CatchUpChoice.no;
    } else if (_allowsLate && d.dy < -_threshold) {
      choice = CatchUpChoice.late;
    }
    setState(() => _drag = Offset.zero);
    if (choice != null) {
      DsHaptics.log();
      widget.onChoice(choice);
    }
  }

  List<_Option> _options() {
    void choose(CatchUpChoice c) => widget.onChoice(c);
    return switch (widget.item) {
      CatchUpPrayer() => [
        (
          label: CatchUpStrings.prayerOnTime,
          icon: DsIconsBold.check,
          onTap: () => choose(CatchUpChoice.yes),
          primary: true,
        ),
        (
          label: CatchUpStrings.prayerLate,
          icon: DsIcons.clock,
          onTap: () => choose(CatchUpChoice.late),
          primary: false,
        ),
        (
          label: CatchUpStrings.prayerMissed,
          icon: null,
          onTap: () => choose(CatchUpChoice.no),
          primary: false,
        ),
      ],
      CatchUpQuran(:final usualPages) => [
        (
          label: CatchUpStrings.quranUsual(usualPages),
          icon: DsIconsBold.check,
          onTap: () => choose(CatchUpChoice.yes),
          primary: true,
        ),
        (
          label: CatchUpStrings.quranNone,
          icon: null,
          onTap: () => choose(CatchUpChoice.no),
          primary: false,
        ),
      ],
      CatchUpGym() => [
        (
          label: CatchUpStrings.gymYes,
          icon: DsIconsBold.check,
          onTap: () => choose(CatchUpChoice.yes),
          primary: true,
        ),
        (
          label: CatchUpStrings.gymNo,
          icon: null,
          onTap: () => choose(CatchUpChoice.no),
          primary: false,
        ),
      ],
      CatchUpWake(:final usual) => [
        if (usual != null)
          (
            label: CatchUpStrings.wakeUsual(QuickEntryStrings.clock(usual ~/ 60, usual % 60)),
            icon: DsIconsBold.check,
            onTap: () => choose(CatchUpChoice.yes),
            primary: true,
          ),
        (
          label: CatchUpStrings.wakeOther,
          icon: DsIcons.clock,
          onTap: widget.onOtherTime,
          primary: usual == null,
        ),
        (
          label: CatchUpStrings.wakeSkip,
          icon: null,
          onTap: () => choose(CatchUpChoice.no),
          primary: false,
        ),
      ],
      CatchUpMainTask() => [
        (
          label: CatchUpStrings.taskYes,
          icon: DsIconsBold.check,
          onTap: () => choose(CatchUpChoice.yes),
          primary: true,
        ),
        (
          label: CatchUpStrings.taskNo,
          icon: null,
          onTap: () => choose(CatchUpChoice.no),
          primary: false,
        ),
      ],
    };
  }

  (IconData, String, String?) _content() => switch (widget.item) {
    CatchUpPrayer(:final prayer) => (
      DsIcons.mosque,
      CatchUpStrings.prayerQuestion(TodayFormat.prayer(prayer)),
      null,
    ),
    CatchUpQuran() => (DsIcons.bookOpen, CatchUpStrings.quranQuestion, null),
    CatchUpGym() => (DsIcons.barbell, CatchUpStrings.gymQuestion, null),
    CatchUpWake() => (DsIcons.sun, CatchUpStrings.wakeQuestion, null),
    CatchUpMainTask(:final task) => (DsIcons.target, CatchUpStrings.taskQuestion, task),
  };

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final options = _options();
    final (icon, question, detail) = _content();
    final reduce = context.reduceMotion;
    // A slight tilt while dragging; none when the OS asks for less motion.
    final angle = reduce ? 0.0 : (_drag.dx / 1200).clamp(-0.12, 0.12);
    final offset = reduce ? Offset.zero : _drag;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: Semantics(
            container: true,
            label: question,
            customSemanticsActions: {
              for (final o in options) CustomSemanticsAction(label: o.label): o.onTap,
            },
            child: GestureDetector(
              onPanUpdate: (d) => setState(() => _drag += d.delta),
              onPanEnd: _end,
              onPanCancel: () => setState(() => _drag = Offset.zero),
              child: Transform.translate(
                offset: offset,
                child: Transform.rotate(
                  angle: angle,
                  child: DsCard(
                    padding: EdgeInsets.all(ds.space.x6),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        DsIcon(icon, size: 48, color: ds.colors.primary),
                        SizedBox(height: ds.space.x4),
                        ExcludeSemantics(
                          child: Text(
                            question,
                            textAlign: TextAlign.center,
                            style: ds.type.headline,
                          ),
                        ),
                        if (detail != null) ...[
                          SizedBox(height: ds.space.x2),
                          Text(
                            detail,
                            textAlign: TextAlign.center,
                            style: ds.type.body.copyWith(color: ds.colors.inkMuted),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        SizedBox(height: ds.space.x4),
        for (final o in options) ...[
          DsButton(
            label: o.label,
            icon: o.icon,
            size: o.primary ? DsButtonSize.large : DsButtonSize.medium,
            variant: o.primary ? DsButtonVariant.primary : DsButtonVariant.secondary,
            haptic: o.primary ? DsHaptic.log : DsHaptic.none,
            expand: true,
            onPressed: o.onTap,
          ),
          SizedBox(height: ds.space.x2),
        ],
      ],
    );
  }
}
