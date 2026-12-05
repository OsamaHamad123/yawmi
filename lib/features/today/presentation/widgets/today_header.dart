import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/router/app_router.dart';
import '../../../../core/widgets/yawmi_mark.dart';

/// AppBar-less header: mark + app name + settings.
class TodayHeader extends StatelessWidget {
  const TodayHeader({super.key, required this.now});

  final DateTime now;

  @override
  Widget build(BuildContext context) {
    // The sun rises with the clock: 06:00 → low, 12:00 → high, 18:00 → low.
    final minutes = now.hour * 60 + now.minute;
    final sun = 1 - ((minutes - 720).abs() / 720);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 8, 4, 4),
      child: Row(
        children: [
          YawmiMark(size: 36, sunHeight: sun),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              S.appName,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            tooltip: S.settings,
            onPressed: () => context.push(Routes.settings),
            icon: const Icon(Icons.settings_outlined),
          ),
        ],
      ),
    );
  }
}
