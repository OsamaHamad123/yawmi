import 'package:flutter/material.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/strings_ar.dart';

/// A small "تجريبي" pill over every screen of the demo build, so a
/// screenshot can never be mistaken for real data. Centred in the status
/// bar (page titles sit in the top corners); ignores touches so it never
/// blocks a button.
class DemoBadge extends StatelessWidget {
  const DemoBadge({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return Stack(
      children: [
        child,
        Positioned(
          top: MediaQuery.paddingOf(context).top / 2 - ds.space.x3,
          left: 0,
          right: 0,
          child: Center(
            child: IgnorePointer(
              child: Semantics(
                label: SettingsStrings.demoBadgeSemantics,
                excludeSemantics: true,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: ds.colors.primarySoft,
                    borderRadius: BorderRadius.circular(ds.radii.pill),
                    border: Border.all(color: ds.colors.primary),
                  ),
                  // Above the app's Material: give the text a plain style (no
                  // yellow "missing Material" underline).
                  child: Padding(
                    padding: EdgeInsetsDirectional.symmetric(
                      horizontal: ds.space.x2,
                      vertical: ds.space.x1 / 2,
                    ),
                    child: Text(
                      SettingsStrings.demoBadge,
                      style: ds.type.caption.copyWith(
                        color: ds.colors.primary,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
