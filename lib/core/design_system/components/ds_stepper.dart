import 'dart:async';

import 'package:flutter/material.dart';

import '../../l10n/design_system_strings.dart';
import '../../l10n/digits.dart';
import '../tokens/tokens.dart';
import 'ds_haptics.dart';
import 'ds_icon.dart';
import 'ds_icons.dart';
import 'ds_motion.dart';

/// Big − value + counter (Quran pages, focus sessions, English minutes).
///
/// In RTL "+" sits at the start (right, under the thumb). "+" is primary;
/// "−" is `surface2` + ink, never the accent (brand §4). Long-press repeats
/// with acceleration. The value is Arabic-Indic with tabular figures and
/// rolls 8dp when it changes. TalkBack: one adjustable node
/// ("القرآن، ٢ صفحات", swipe up/down) plus the two buttons.
class DsStepper extends StatelessWidget {
  const DsStepper({
    super.key,
    required this.value,
    required this.onChanged,
    required this.label,
    this.unit,
    this.min = 0,
    this.max,
    this.step = 1,
    this.format,
    this.compact = false,
  });

  final int value;
  final ValueChanged<int> onChanged;

  /// What is counted, for TalkBack and the buttons ("القرآن").
  final String label;

  /// Shown under the number ("صفحات").
  final String? unit;
  final int min;
  final int? max;
  final int step;

  /// Custom display text; defaults to `arNum(value)`.
  final String Function(int value)? format;

  /// 48dp buttons instead of 56dp (inside sheets / tight rows).
  final bool compact;

  bool get _canDec => value - step >= min;
  bool get _canInc => max == null || value + step <= max!;

  void _change(int delta) {
    var next = value + delta;
    if (next < min) next = min;
    if (max != null && next > max!) next = max!;
    if (next == value) return;
    DsHaptics.selection();
    onChanged(next);
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final text = format?.call(value) ?? arNum(value);
    final unitText = unit == null ? '' : ' $unit';
    final size = compact ? ds.space.minTouch : ds.space.frequentTouch;

    return Semantics(
      container: true,
      label: label,
      value: '$text$unitText',
      increasedValue: _canInc
          ? '${format?.call(value + step) ?? arNum(value + step)}$unitText'
          : null,
      decreasedValue: _canDec
          ? '${format?.call(value - step) ?? arNum(value - step)}$unitText'
          : null,
      onIncrease: _canInc ? () => _change(step) : null,
      onDecrease: _canDec ? () => _change(-step) : null,
      child: Row(
        children: [
          _StepButton(
            icon: DsIconsBold.plus,
            semanticLabel: '${DsStrings.increase} $label',
            primary: true,
            size: size,
            onStep: _canInc ? () => _change(step) : null,
          ),
          Expanded(
            child: ExcludeSemantics(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _RollingNumber(
                    text: text,
                    style: compact ? ds.type.headline : ds.type.numeralXl,
                  ),
                  if (unit != null)
                    Text(
                      unit!,
                      textAlign: TextAlign.center,
                      style: ds.type.caption.copyWith(
                        color: ds.colors.inkMuted,
                      ),
                    ),
                ],
              ),
            ),
          ),
          _StepButton(
            icon: DsIconsBold.minus,
            semanticLabel: '${DsStrings.decrease} $label',
            primary: false,
            size: size,
            onStep: _canDec ? () => _change(-step) : null,
          ),
        ],
      ),
    );
  }
}

class _RollingNumber extends StatelessWidget {
  const _RollingNumber({required this.text, required this.style});

  final String text;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final reduce = context.reduceMotion;
    return AnimatedSwitcher(
      duration: context.motionBase,
      transitionBuilder: (child, anim) {
        final fade = FadeTransition(opacity: anim, child: child);
        if (reduce) return fade;
        return SlideTransition(
          // ~8dp at the numeral size.
          position: Tween(
            begin: const Offset(0, 0.2),
            end: Offset.zero,
          ).animate(anim),
          child: fade,
        );
      },
      child: Text(
        text,
        key: ValueKey(text),
        textAlign: TextAlign.center,
        style: YawmiType.tabular(style),
      ),
    );
  }
}

class _StepButton extends StatefulWidget {
  const _StepButton({
    required this.icon,
    required this.semanticLabel,
    required this.primary,
    required this.size,
    required this.onStep,
  });

  final IconData icon;
  final String semanticLabel;
  final bool primary;
  final double size;
  final VoidCallback? onStep;

  @override
  State<_StepButton> createState() => _StepButtonState();
}

class _StepButtonState extends State<_StepButton> {
  Timer? _timer;
  int _ticks = 0;

  void _start() {
    _ticks = 0;
    _schedule();
  }

  // Starts at 300ms per step, speeds up to 80ms.
  void _schedule() {
    final ms = (300 - _ticks * 40).clamp(80, 300);
    _timer = Timer(Duration(milliseconds: ms), () {
      final step = widget.onStep;
      if (!mounted || step == null) return _stop();
      step();
      _ticks++;
      _schedule();
    });
  }

  void _stop() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void didUpdateWidget(_StepButton old) {
    super.didUpdateWidget(old);
    if (widget.onStep == null) _stop();
  }

  @override
  void dispose() {
    _stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    final enabled = widget.onStep != null;
    final bg = widget.primary && enabled ? c.primary : c.surface2;
    final fg = !enabled
        ? c.inkMuted.withValues(alpha: 0.6)
        : widget.primary
        ? c.onPrimary
        : c.ink;
    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      onTap: widget.onStep,
      excludeSemantics: true,
      child: GestureDetector(
        onLongPressStart: enabled ? (_) => _start() : null,
        onLongPressEnd: (_) => _stop(),
        onLongPressCancel: _stop,
        child: Material(
          color: bg,
          shape: RoundedRectangleBorder(borderRadius: ds.radii.buttonBorder),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: widget.onStep,
            child: SizedBox.square(
              dimension: widget.size,
              child: Center(child: DsIcon(widget.icon, size: 24, color: fg)),
            ),
          ),
        ),
      ),
    );
  }
}
