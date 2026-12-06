import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';

/// The weekly check-in ("وقت المراجعة · ٥ دقايق").
///
/// Thursday evening → Saturday ([early] false) it is the screen's one
/// primary action, on top of Week. Earlier in the week ([early] true) it
/// waits quietly in the "المراجعات" section with a tonal button, so it is
/// reachable without competing with this week's work.
class CheckinCard extends StatelessWidget {
  const CheckinCard({super.key, required this.onStart, this.early = false});

  final VoidCallback onStart;
  final bool early;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return DsCard(
      color: early ? null : ds.colors.primarySoft,
      title: WeekStrings.checkinCardTitle,
      trailing: DsIcon(DsIcons.listChecks, color: ds.colors.primary),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            early ? WeekStrings.checkinEarlyHint : WeekStrings.checkinCardBody,
            style: early ? ds.type.body.copyWith(color: ds.colors.inkMuted) : ds.type.body,
          ),
          const DsGap(DsSpace.x3),
          DsButton(
            key: const ValueKey('checkin-start'),
            label: WeekStrings.checkinStart,
            expand: true,
            variant: early ? DsButtonVariant.secondary : DsButtonVariant.primary,
            onPressed: onStart,
          ),
        ],
      ),
    );
  }
}
