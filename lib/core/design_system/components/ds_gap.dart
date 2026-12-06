import 'package:flutter/widgets.dart';

import '../tokens/tokens.dart';

/// A step of the 4dp spacing scale ([YawmiSpacing]).
enum DsSpace { x1, x2, x3, x4, x5, x6, x8, x10, x12 }

extension DsSpaceValue on YawmiSpacing {
  /// The dp value of [s] in this theme's scale.
  double of(DsSpace s) => switch (s) {
    DsSpace.x1 => x1,
    DsSpace.x2 => x2,
    DsSpace.x3 => x3,
    DsSpace.x4 => x4,
    DsSpace.x5 => x5,
    DsSpace.x6 => x6,
    DsSpace.x8 => x8,
    DsSpace.x10 => x10,
    DsSpace.x12 => x12,
  };
}

/// Empty space from the spacing scale, `const`-friendly:
/// `const DsGap(DsSpace.x4)` in a Column, `const DsGap.h(DsSpace.x2)` in a Row.
/// Replaces `SizedBox(height: 16)` (the guardrail flags raw numbers).
class DsGap extends StatelessWidget {
  /// Vertical gap (in a Column / ListView).
  const DsGap(this.space, {super.key}) : horizontal = false;

  /// Horizontal gap (in a Row).
  const DsGap.h(this.space, {super.key}) : horizontal = true;

  final DsSpace space;
  final bool horizontal;

  @override
  Widget build(BuildContext context) {
    final v = context.ds.space.of(space);
    return horizontal ? SizedBox(width: v) : SizedBox(height: v);
  }
}
