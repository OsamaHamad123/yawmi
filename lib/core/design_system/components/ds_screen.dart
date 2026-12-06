import 'package:flutter/material.dart';

import '../tokens/tokens.dart';

/// The one screen pattern (Week, Money, Progress, Roadmap...). Today keeps
/// its own top bar.
///
/// * Header: the large [title] at the start (`ds.type.headline`, exposed as
///   a TalkBack header) with optional [actions] (use [DsIconButton]s). A
///   pushed screen gets the back arrow automatically.
/// * [pinned]: optional content fixed under the header (a period toggle,
///   segments). It does not scroll away.
/// * [body]: usually a [DsScreenList] (standard paddings and gaps).
///
/// Guidance: at most ONE primary [DsButton] per screen. Everything else is
/// secondary / tonal / a row, so the eye knows where to go.
class DsScreen extends StatelessWidget {
  const DsScreen({
    super.key,
    required this.title,
    required this.body,
    this.actions = const [],
    this.pinned,
  });

  final String title;
  final List<Widget> actions;
  final Widget? pinned;
  final Widget body;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Scaffold(
      appBar: AppBar(
        title: Semantics(
          header: true,
          child: Text(title, style: ds.type.headline, maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
        actions: [
          ...actions,
          if (actions.isNotEmpty) SizedBox(width: ds.space.x1),
        ],
      ),
      body: pinned == null
          ? body
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: EdgeInsetsDirectional.fromSTEB(
                    ds.space.screen,
                    0,
                    ds.space.screen,
                    ds.space.x2,
                  ),
                  child: pinned,
                ),
                Expanded(child: body),
              ],
            ),
    );
  }
}

/// The scrolling body of a [DsScreen]: screen side padding, a small top
/// gap, room at the bottom for the shell's (+) button, pull-to-refresh
/// when [onRefresh] is set. Put `DsGap(DsSpace.x3)` (items) or
/// `DsGap(DsSpace.x4)` (sections) between children.
class DsScreenList extends StatelessWidget {
  const DsScreenList({super.key, required this.children, this.onRefresh});

  final List<Widget> children;
  final Future<void> Function()? onRefresh;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final list = ListView(
      padding: EdgeInsetsDirectional.fromSTEB(
        ds.space.screen,
        ds.space.x2,
        ds.space.screen,
        ds.space.x12 * 2,
      ),
      children: children,
    );
    final refresh = onRefresh;
    return refresh == null ? list : RefreshIndicator(onRefresh: refresh, child: list);
  }
}
