import 'package:flutter/material.dart';

import '../../l10n/design_system_strings.dart';
import '../tokens/tokens.dart';
import 'ds_haptics.dart';
import 'ds_icon.dart';
import 'ds_icons.dart';
import 'ds_motion.dart';

/// The five visual states of a prayer (UX §4.2).
enum DsPrayerState {
  /// Its time hasn't come: thin outline, muted text.
  upcoming,

  /// Its time is in now and it isn't logged: 2dp amber border + amber dot
  /// (`prayerNext` = accent, the "now" color).
  next,

  /// The next prayer started and this one wasn't logged: faint warning tint
  /// + "!" (never red, never guilt).
  missed,

  /// Logged on time: primary fill + ✓.
  doneOnTime,

  /// Logged after its time: soft primary fill, primary border, ✓ + clock.
  doneLate;

  bool get isDone => this == doneOnTime || this == doneLate;

  String get semanticText => switch (this) {
    upcoming => DsStrings.prayerUpcoming,
    next => DsStrings.prayerNext,
    missed => DsStrings.prayerMissed,
    doneOnTime => DsStrings.prayerDoneOnTime,
    doneLate => DsStrings.prayerDoneLate,
  };
}

/// One prayer pill: status glyph, name, time. >= 56×72dp, grows with text.
/// Tap = toggle (light impact). Long-press = details sheet. A short scale
/// pulse plays when it becomes done (skipped with reduced motion).
class DsPrayerChip extends StatefulWidget {
  const DsPrayerChip({
    super.key,
    required this.name,
    required this.time,
    required this.state,
    this.onTap,
    this.onLongPress,
    this.semanticTime,
  });

  /// "الفجر".
  final String name;

  /// Display time, already Arabic digits ("٥:٠٤").
  final String time;
  final DsPrayerState state;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  /// Spoken time if different from [time] ("٥ و ٤ دقايق الصبح").
  final String? semanticTime;

  @override
  State<DsPrayerChip> createState() => _DsPrayerChipState();
}

class _DsPrayerChipState extends State<DsPrayerChip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(vsync: this);
  late final Animation<double> _scale = TweenSequence([
    TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.08), weight: 1),
    TweenSequenceItem(tween: Tween(begin: 1.08, end: 1.0), weight: 1),
  ]).animate(CurvedAnimation(parent: _pulse, curve: Curves.easeOutCubic));

  @override
  void didUpdateWidget(DsPrayerChip old) {
    super.didUpdateWidget(old);
    if (!old.state.isDone && widget.state.isDone && !context.reduceMotion) {
      _pulse.duration = context.motionPulse;
      _pulse.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final s = widget.state;
    final (
      Color bg,
      Color border,
      double borderW,
      Color fg,
      Color timeFg,
    ) = switch (s) {
      DsPrayerState.upcoming => (
        c.surface,
        c.outline,
        1.0,
        c.inkMuted,
        c.inkMuted,
      ),
      DsPrayerState.next => (c.surface, c.prayerNext, 2.0, c.ink, c.ink),
      DsPrayerState.missed => (
        c.warning.withValues(alpha: 0.12),
        Colors.transparent,
        1.0,
        c.ink,
        c.inkMuted,
      ),
      DsPrayerState.doneOnTime => (
        c.prayerDone,
        c.prayerDone,
        1.0,
        c.onPrimary,
        c.onPrimary,
      ),
      DsPrayerState.doneLate => (
        c.primarySoft,
        c.prayerDone,
        1.0,
        c.ink,
        c.inkMuted,
      ),
    };

    final Widget glyph = switch (s) {
      DsPrayerState.upcoming => _dot(Colors.transparent, border: c.outline),
      DsPrayerState.next => _dot(c.prayerNext),
      DsPrayerState.missed => DsIcon(
        DsIconsFill.warningCircle,
        size: 18,
        color: c.warning,
      ),
      DsPrayerState.doneOnTime => DsIcon(
        DsIconsBold.check,
        size: 18,
        color: c.onPrimary,
      ),
      DsPrayerState.doneLate => DsIcon(
        DsIconsBold.clockCountdown,
        size: 18,
        color: c.primary,
      ),
    };

    final label = DsStrings.prayer(
      widget.name,
      widget.semanticTime ?? widget.time,
    );
    final VoidCallback? tap = widget.onTap == null
        ? null
        : () {
            DsHaptics.log();
            widget.onTap!();
          };
    final VoidCallback? longPress = widget.onLongPress == null
        ? null
        : () {
            DsHaptics.longPress();
            widget.onLongPress!();
          };
    return Semantics(
      button: true,
      toggled: s.isDone,
      onTap: tap,
      onLongPress: longPress,
      label: '$label، ${s.semanticText}',
      hint: widget.onTap == null
          ? null
          : (s.isDone ? DsStrings.prayerHintUnlog : DsStrings.prayerHintLog),
      onLongPressHint: widget.onLongPress == null ? null : DsStrings.details,
      excludeSemantics: true,
      child: ScaleTransition(
        scale: _scale,
        child: AnimatedContainer(
          duration: context.motionPulse,
          curve: ds.motion.enter,
          constraints: const BoxConstraints(minHeight: 72, minWidth: 56),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: ds.radii.buttonBorder,
            border: Border.all(color: border, width: borderW),
          ),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              borderRadius: ds.radii.buttonBorder,
              onTap: tap,
              onLongPress: longPress,
              child: Padding(
                padding: EdgeInsets.symmetric(
                  vertical: ds.space.x2,
                  horizontal: ds.space.x1,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    SizedBox(height: 18, child: Center(child: glyph)),
                    SizedBox(height: ds.space.x1),
                    Text(
                      widget.name,
                      textAlign: TextAlign.center,
                      style: ds.type.label.copyWith(color: fg),
                    ),
                    Text(
                      widget.time,
                      textAlign: TextAlign.center,
                      style: ds.type
                          .numeric(ds.type.caption)
                          .copyWith(color: timeFg),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _dot(Color fill, {Color? border}) => Container(
    width: 8,
    height: 8,
    decoration: BoxDecoration(
      color: fill,
      shape: BoxShape.circle,
      border: border == null ? null : Border.all(color: border, width: 1.5),
    ),
  );
}

/// Data for one pill of [DsPrayerStrip].
@immutable
class DsPrayerItem {
  const DsPrayerItem({
    required this.name,
    required this.time,
    required this.state,
    this.semanticTime,
  });

  final String name;
  final String time;
  final DsPrayerState state;
  final String? semanticTime;
}

/// The five prayers in one row (Fajr at the start = right in Arabic).
/// Above 160% text scale it wraps into 3 + 2 rows (UX §9.4).
class DsPrayerStrip extends StatelessWidget {
  const DsPrayerStrip({
    super.key,
    required this.items,
    this.onTap,
    this.onLongPress,
  });

  final List<DsPrayerItem> items;
  final ValueChanged<int>? onTap;
  final ValueChanged<int>? onLongPress;

  @override
  Widget build(BuildContext context) {
    final gap = context.ds.space.x2;
    final scale = MediaQuery.textScalerOf(context).scale(10) / 10;
    Widget chip(int i) {
      final p = items[i];
      return DsPrayerChip(
        name: p.name,
        time: p.time,
        state: p.state,
        semanticTime: p.semanticTime,
        onTap: onTap == null ? null : () => onTap!(i),
        onLongPress: onLongPress == null ? null : () => onLongPress!(i),
      );
    }

    Widget row(Iterable<int> idx) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final i in idx) ...[
            if (i != idx.first) SizedBox(width: gap),
            Expanded(child: chip(i)),
          ],
        ],
      ),
    );

    final all = List.generate(items.length, (i) => i);
    if (scale <= 1.6 || items.length <= 3) return row(all);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row(all.take(3)),
        SizedBox(height: gap),
        row(all.skip(3)),
      ],
    );
  }
}
