import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';

/// One settings section: a title and rows in a single card. Every row has
/// the same shape (UX §4.9): title at the start, the current value muted at
/// the end, a ‹ caret when it opens something.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Padding(
      padding: EdgeInsets.only(bottom: ds.space.x4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.only(start: ds.space.x2, bottom: ds.space.x2),
            child: Semantics(
              header: true,
              child: Text(title, style: ds.type.label.copyWith(color: ds.colors.inkMuted)),
            ),
          ),
          DsCard(
            padding: EdgeInsetsDirectional.symmetric(vertical: ds.space.x1),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

/// A tappable settings row with a value and a caret.
class SettingsRow extends StatelessWidget {
  const SettingsRow({
    super.key,
    required this.title,
    required this.icon,
    this.value,
    this.subtitle,
    this.onTap,
  });

  final String title;
  final IconData icon;
  final String? value;
  final String? subtitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    return DsListRow(
      title: title,
      subtitle: subtitle,
      leadingIcon: icon,
      onTap: onTap,
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (value != null)
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 140),
              child: Text(
                value!,
                textAlign: TextAlign.end,
                style: ds.type.numeric(ds.type.body).copyWith(color: c.inkMuted),
              ),
            ),
          if (onTap != null) ...[
            SizedBox(width: ds.space.x1),
            // caretRight is mirrored in RTL: it points left (‹), "go deeper".
            DsIcon(DsIcons.caretRight, size: 16, color: c.inkMuted),
          ],
        ],
      ),
    );
  }
}
