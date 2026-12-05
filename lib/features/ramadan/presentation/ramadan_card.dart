import 'package:flutter/material.dart';

import '../../../core/design_system/design_system.dart';
import '../../../core/l10n/strings_ar.dart';
import '../../today/presentation/widgets/today_format.dart';
import '../domain/ramadan_day.dart';

/// Ramadan mode on Today (02-features F4): suhoor ends at Fajr, iftar at
/// Maghrib, the tarawih yes/no tile, and one line each for the Quran target
/// and the gym window (after iftar).
class RamadanCard extends StatelessWidget {
  const RamadanCard({
    super.key,
    required this.day,
    required this.quranPages,
    required this.tarawih,
    required this.gymDay,
    required this.onTarawih,
  });

  final RamadanDay day;
  final int quranPages;
  final bool tarawih;
  final bool gymDay;
  final VoidCallback onTarawih;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final muted = ds.type.caption.copyWith(color: ds.colors.inkMuted);
    final n = day.dayOfMonth;
    return DsCard(
      key: const ValueKey('ramadan-card'),
      areaId: 'religion',
      title: n == null ? RamadanStrings.cardTitle : RamadanStrings.cardTitleDay(n),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _TimeCell(
                  icon: DsIcons.moonStars,
                  label: RamadanStrings.suhoor,
                  hint: RamadanStrings.suhoorHint,
                  time: day.suhoorEnds,
                  semantics: RamadanStrings.suhoorSemantics(TodayFormat.shortTime(day.suhoorEnds)),
                ),
              ),
              SizedBox(width: ds.space.x3),
              Expanded(
                child: _TimeCell(
                  icon: DsIcons.sunHorizon,
                  label: RamadanStrings.iftar,
                  hint: RamadanStrings.iftarHint,
                  time: day.iftar,
                  semantics: RamadanStrings.iftarSemantics(TodayFormat.shortTime(day.iftar)),
                ),
              ),
            ],
          ),
          SizedBox(height: ds.space.x3),
          DsHabitTile(
            key: const ValueKey('tile-tarawih'),
            icon: DsIcons.mosque,
            activeIcon: DsIconsFill.mosque,
            title: RamadanStrings.tarawih,
            value: tarawih ? RamadanStrings.tarawihDone : RamadanStrings.tarawihNotYet,
            done: tarawih,
            onTap: onTarawih,
            haptic: DsHaptic.log,
            semanticLabel: RamadanStrings.tarawihSemantics(done: tarawih),
          ),
          if (day.quranTarget > 0) ...[
            SizedBox(height: ds.space.x2),
            Text(RamadanStrings.quranTarget(quranPages, day.quranTarget), style: muted),
          ],
          if (gymDay) ...[
            SizedBox(height: ds.space.x1),
            Text(RamadanStrings.gymAfterIftar(TodayFormat.shortTime(day.gymFrom)), style: muted),
          ],
        ],
      ),
    );
  }
}

class _TimeCell extends StatelessWidget {
  const _TimeCell({
    required this.icon,
    required this.label,
    required this.hint,
    required this.time,
    required this.semantics,
  });

  final IconData icon;
  final String label;
  final String hint;
  final DateTime time;
  final String semantics;

  @override
  Widget build(BuildContext context) {
    final ds = context.ds;
    final c = ds.colors;
    return Semantics(
      label: semantics,
      excludeSemantics: true,
      child: Row(
        children: [
          DsIcon(icon, size: 24, color: c.primary),
          SizedBox(width: ds.space.x2),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: ds.type.label),
                Text(TodayFormat.shortTime(time), style: ds.type.numeric(ds.type.headline)),
                Text(hint, style: ds.type.caption.copyWith(color: c.inkMuted)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
