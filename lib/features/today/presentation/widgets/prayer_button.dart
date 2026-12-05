import 'package:flutter/material.dart';

import '../../../../core/l10n/strings_ar.dart';
import '../../../../core/prayer/prayer_times_service.dart';
import 'today_format.dart';

/// One big prayer toggle: filled when prayed, coral outline when it is next.
class PrayerButton extends StatelessWidget {
  const PrayerButton({
    super.key,
    required this.prayer,
    required this.time,
    required this.done,
    required this.isNext,
    required this.onTap,
  });

  final Prayer prayer;
  final DateTime? time;
  final bool done;
  final bool isNext;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final fg = done
        ? scheme.onPrimary
        : isNext
            ? scheme.secondary
            : scheme.onSurface;
    final border = isNext && !done
        ? BorderSide(color: scheme.secondary, width: 2)
        : BorderSide(color: done ? scheme.primary : scheme.outline);
    final label = TodayFormat.prayer(prayer);
    return Semantics(
      button: true,
      toggled: done,
      label: isNext ? '$label، ${TodayStrings.nextPrayer}' : label,
      excludeSemantics: true,
      child: Material(
        color: done ? scheme.primary : scheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: border,
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 84),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 2),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    done ? Icons.check_circle_rounded : Icons.circle_outlined,
                    size: 20,
                    color: done ? fg : (isNext ? scheme.secondary : scheme.onSurfaceVariant),
                  ),
                  const SizedBox(height: 4),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      style: theme.textTheme.labelLarge
                          ?.copyWith(color: fg, fontWeight: FontWeight.w700),
                    ),
                  ),
                  if (time != null)
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        TodayFormat.shortTime(time!),
                        style: theme.textTheme.bodySmall?.copyWith(color: fg),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
