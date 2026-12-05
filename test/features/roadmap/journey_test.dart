import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/program/area.dart';
import 'package:yawmi/features/roadmap/domain/item_status.dart';
import 'package:yawmi/features/roadmap/domain/journey.dart';
import 'package:yawmi/features/roadmap/domain/roadmap_item.dart';

RoadmapItem _i(String id, RoadmapKind kind, int? period, {String area = 'a', int sort = 0}) =>
    RoadmapItem(id: id, areaId: area, kind: kind, period: period, title: id, sort: sort);

final _items = [
  _i('w1', RoadmapKind.week, 1),
  _i('w2a', RoadmapKind.week, 2, sort: 2),
  _i('w2b', RoadmapKind.week, 2, sort: 1),
  _i('w12', RoadmapKind.week, 12),
  _i('w13', RoadmapKind.week, 13),
  _i('m4', RoadmapKind.month, 4),
  _i('m5', RoadmapKind.month, 5),
  _i('m12', RoadmapKind.month, 12),
  _i('ms2', RoadmapKind.milestone, null, sort: 2),
  _i('ms1', RoadmapKind.milestone, null, sort: 1),
  _i('other', RoadmapKind.week, 2, area: 'b'),
];

NextStep? _next(int week, [Set<String> done = const {}]) => Journey.nextStep(
  items: _items,
  areaId: 'a',
  week: week,
  statusOf: (id) => done.contains(id) ? ItemStatus.done : ItemStatus.todo,
);

void main() {
  group('stations', () {
    test('3 phases + months 4–12, contiguous weeks 1..48', () {
      final s = Journey.stations;
      expect(s, hasLength(12));
      expect(s.first.firstWeek, 1);
      expect(s.last.lastWeek, 48);
      for (var i = 1; i < s.length; i++) {
        expect(s[i].firstWeek, s[i - 1].lastWeek + 1);
      }
      expect(s[2].kind, StationKind.phase);
      expect(s[3].kind, StationKind.month);
      expect(s[3].number, 4);
    });

    test('current index at the edges', () {
      expect(Journey.currentIndex(0), 0); // before start
      expect(Journey.currentIndex(1), 0);
      expect(Journey.currentIndex(4), 0);
      expect(Journey.currentIndex(5), 1);
      expect(Journey.currentIndex(12), 2);
      expect(Journey.currentIndex(13), 3); // month 4
      expect(Journey.currentIndex(16), 3);
      expect(Journey.currentIndex(17), 4); // month 5
      expect(Journey.currentIndex(48), 11);
      expect(Journey.currentIndex(60), 11); // stays on month 12
    });

    test('timing', () {
      expect(Journey.timingOf(0, 6), StationTiming.past);
      expect(Journey.timingOf(1, 6), StationTiming.current);
      expect(Journey.timingOf(2, 6), StationTiming.future);
    });

    test('progress is clamped 0..1', () {
      expect(Journey.progress(1), 0);
      expect(Journey.progress(25), 0.5);
      expect(Journey.progress(100), 1);
    });
  });

  group('nextStep', () {
    test('first open item of this week, by sort', () {
      final s = _next(2)!;
      expect(s.item.id, 'w2b');
      expect(s.isNow, isTrue);
      expect(_next(2, {'w2b'})!.item.id, 'w2a');
    });

    test('this week all done → the next one, not "now"', () {
      final s = _next(2, {'w2a', 'w2b'})!;
      expect(s.item.id, 'w12');
      expect(s.isNow, isFalse);
    });

    test('older open items are not the next step', () {
      expect(_next(2)!.item.id, isNot('w1'));
    });

    test('week 13: the week-13 item first, then month 4 (both now)', () {
      expect(_next(13)!.item.id, 'w13');
      final m = _next(13, {'w13'})!;
      expect(m.item.id, 'm4');
      expect(m.isNow, isTrue);
    });

    test('week 14: week 13 is behind; month 4 is now', () {
      expect(_next(14)!.item.id, 'm4');
    });

    test('week 17 → month 5; week 60 → month 12; all done → null', () {
      expect(_next(17)!.item.id, 'm5');
      expect(_next(60)!.item.id, 'm12');
      expect(_next(60, {'m12'}), isNull);
    });

    test('before the start (week clamped to 1) shows the first step', () {
      expect(_next(1)!.item.id, 'w1');
    });
  });

  test('nextMilestone: first not-done by sort', () {
    ItemStatus Function(String) st(Set<String> done) =>
        (id) => done.contains(id) ? ItemStatus.done : ItemStatus.todo;
    expect(Journey.nextMilestone(items: _items, areaId: 'a', statusOf: st({}))!.id, 'ms1');
    expect(Journey.nextMilestone(items: _items, areaId: 'a', statusOf: st({'ms1'}))!.id, 'ms2');
    expect(Journey.nextMilestone(items: _items, areaId: 'a', statusOf: st({'ms1', 'ms2'})), isNull);
  });

  test('laterByPhase groups inactive areas by start phase', () {
    const areas = [
      Area(id: 'a', nameAr: 'a', sort: 1, phaseStart: 1),
      Area(id: 'c', nameAr: 'c', sort: 3, phaseStart: 3),
      Area(id: 'b', nameAr: 'b', sort: 2, phaseStart: 2),
      Area(id: 'd', nameAr: 'd', sort: 4, phaseStart: 2),
    ];
    final g = Journey.laterByPhase(areas, 1);
    expect(g.keys, [2, 3]);
    expect(g[2]!.map((a) => a.id), ['b', 'd']);
    expect(Journey.laterByPhase(areas, 3), isEmpty);
    expect(Journey.startingAt(areas, 2).map((a) => a.id), ['b', 'd']);
  });
}
