import 'package:flutter/material.dart';

/// Shadows. The UI is mostly flat (tonal surfaces + hairlines); shadows are
/// reserved for things that float: [raised] (FAB, dragged item) and
/// [overlay] (sheets, dialogs, snackbars). Read with `context.ds.elevation`.
@immutable
class YawmiElevation extends ThemeExtension<YawmiElevation> {
  const YawmiElevation({
    required this.card,
    required this.raised,
    required this.overlay,
  });

  static const light = YawmiElevation(
    card: [],
    raised: [
      BoxShadow(color: Color(0x1414171F), blurRadius: 12, offset: Offset(0, 4)),
    ],
    overlay: [
      BoxShadow(color: Color(0x1F14171F), blurRadius: 24, offset: Offset(0, 8)),
    ],
  );

  static const dark = YawmiElevation(
    card: [],
    raised: [
      BoxShadow(color: Color(0x66000000), blurRadius: 12, offset: Offset(0, 4)),
    ],
    overlay: [
      BoxShadow(color: Color(0x80000000), blurRadius: 24, offset: Offset(0, 8)),
    ],
  );

  final List<BoxShadow> card, raised, overlay;

  @override
  YawmiElevation copyWith({
    List<BoxShadow>? card,
    List<BoxShadow>? raised,
    List<BoxShadow>? overlay,
  }) => YawmiElevation(
    card: card ?? this.card,
    raised: raised ?? this.raised,
    overlay: overlay ?? this.overlay,
  );

  @override
  YawmiElevation lerp(YawmiElevation? other, double t) {
    if (other == null) return this;
    return YawmiElevation(
      card: BoxShadow.lerpList(card, other.card, t)!,
      raised: BoxShadow.lerpList(raised, other.raised, t)!,
      overlay: BoxShadow.lerpList(overlay, other.overlay, t)!,
    );
  }
}
