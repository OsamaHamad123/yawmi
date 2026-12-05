import 'package:flutter/widgets.dart';

/// Lays [children] out in rows of at most [columns], spreading them evenly
/// so there is never a lonely tile and an empty hole (UX §4.2 "ما في مكان
/// فاضي"): 4 → 2+2, 5 → 3+2, 7 → 3+2+2. Each row is as tall as its tallest
/// child (no fixed heights, so large text grows instead of clipping).
class BalancedRows extends StatelessWidget {
  const BalancedRows({
    super.key,
    required this.children,
    required this.columns,
    this.gap = 8,
  });

  final List<Widget> children;
  final int columns;
  final double gap;

  /// Row sizes for [n] items in at most [columns] per row.
  static List<int> split(int n, int columns) {
    if (n <= 0) return const [];
    final cols = columns < 1 ? 1 : columns;
    final rows = (n + cols - 1) ~/ cols;
    final base = n ~/ rows;
    final extra = n % rows;
    return [for (var r = 0; r < rows; r++) base + (r < extra ? 1 : 0)];
  }

  @override
  Widget build(BuildContext context) {
    final sizes = split(children.length, columns);
    var i = 0;
    final rows = <Widget>[];
    for (final size in sizes) {
      final items = children.sublist(i, i + size);
      i += size;
      if (rows.isNotEmpty) rows.add(SizedBox(height: gap));
      rows.add(
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (var j = 0; j < items.length; j++) ...[
                if (j > 0) SizedBox(width: gap),
                Expanded(child: items[j]),
              ],
            ],
          ),
        ),
      );
    }
    return Column(mainAxisSize: MainAxisSize.min, children: rows);
  }
}
