import 'package:flutter/material.dart';

import '../../../../core/design_system/design_system.dart';
import '../../../../core/l10n/strings_ar.dart';

/// Thursday evening → Saturday: "وقت المراجعة · ٥ دقايق" on top of Week.
class CheckinCard extends StatelessWidget {
  const CheckinCard({super.key, required this.onStart});

  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    return DsCard(
      color: ds.colors.primarySoft,
      title: WeekStrings.checkinCardTitle,
      trailing: DsIcon(DsIcons.listChecks, color: ds.colors.primary),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(WeekStrings.checkinCardBody, style: ds.type.body),
          SizedBox(height: ds.space.x3),
          DsButton(label: WeekStrings.checkinStart, expand: true, onPressed: onStart),
        ],
      ),
    );
  }
}
