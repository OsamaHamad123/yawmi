import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/program/program_calendar.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_item.dart';
import 'package:yawmi/features/week/domain/week_plan.dart';

RoadmapItem _w(int week, {String area = 'religion'}) => RoadmapItem(
  id: '$area-w$week',
  areaId: area,
  kind: RoadmapKind.week,
  period: week,
  title: 'w$week',
);

RoadmapItem _m(int month, {String area = 'religion'}) => RoadmapItem(
  id: '$area-m$month',
  areaId: area,
  kind: RoadmapKind.month,
  period: month,
  title: 'm$month',
);

/// The seed's shape: weeks 1–12 per area (+ English week 13), months 4–12,
/// and milestones without a period.
final _plan = [
  for (var w = 1; w <= 12; w++) _w(w),
  _w(13, area: 'english'),
  for (var m = 4; m <= 12; m++) _m(m),
  for (var m = 4; m <= 12; m++) _m(m, area: 'english'),
  const RoadmapItem(id: 'ms', areaId: 'religion', kind: RoadmapKind.milestone, title: 'ms'),
];

List<String> _ids(int week) => WeekPlan.itemsForWeek(_plan, week).map((i) => i.id).toList();

void main() {
  group('WeekPlan.itemsForWeek (H5: monthly items after week 12)', () {
    test('week 12 is still weekly only', () {
      expect(_ids(12), ['religion-w12']);
    });

    test('week 13 switches to month 4 (+ the English week-13 item)', () {
      expect(_ids(13), ['english-w13', 'religion-m4', 'english-m4']);
    });

    test('week 16 is the last week of month 4, week 17 starts month 5', () {
      expect(_ids(16), ['religion-m4', 'english-m4']);
      expect(_ids(17), ['religion-m5', 'english-m5']);
    });

    test('week 48 is month 12, and 49+ stays on month 12 (never empty)', () {
      expect(_ids(48), ['religion-m12', 'english-m12']);
      expect(_ids(49), ['religion-m12', 'english-m12']);
      expect(_ids(60), ['religion-m12', 'english-m12']);
    });

    test('no week from 1 to 60 is empty with the seed shape', () {
      for (var w = 1; w <= 60; w++) {
        expect(_ids(w), isNotEmpty, reason: 'week $w');
      }
    });

    test('milestones never show on the Week tab', () {
      for (var w = 1; w <= 60; w++) {
        expect(_ids(w), isNot(contains('ms')));
      }
    });
  });

  group('WeekPosition.month', () {
    WeekPosition at(int week) => WeekPosition(
      week: week,
      phase: ProgramCalendar.phaseForWeek(week),
      weekStart: DateTime(2026, 12, 6),
      hasStarted: true,
      programStart: DateTime(2026, 12, 6),
    );

    test('null up to week 12, then the plan month', () {
      expect(at(12).month, isNull);
      expect(at(13).month, 4);
      expect(at(16).month, 4);
      expect(at(17).month, 5);
      expect(at(48).month, 12);
      expect(at(52).month, 12);
    });
  });
}
