import 'package:flutter/material.dart';

import '../design_system/components/daab_mark.dart';

export '../design_system/components/daab_mark.dart';

/// Legacy shim: the v1 sun mark is replaced by the Daab sprout
/// ([DaabMark]). Kept so existing screens compile until wave 3 migrates
/// them; [sunHeight] is ignored. New code: use `DaabMark`.
class YawmiMark extends StatelessWidget {
  const YawmiMark({super.key, this.size = 40, this.sunHeight = 0.5});

  final double size;

  /// Ignored (the sprout has no moving sun).
  final double sunHeight;

  @override
  Widget build(BuildContext context) =>
      DaabMark(size: size, semanticLabel: null);
}
