import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/features/today/domain/now_suggestion.dart';

void main() {
  const full = TodayTargets(quranPages: 5, sleepHour: 23, sleepMinute: 0);

  test('week 1 asks for one page, 01:00 bedtime and no gym days', () {
    final t = full.ramped(1);
    expect(t.quranPages, 1);
    expect((t.sleepHour, t.sleepMinute), (1, 0));
    expect(t.gymWeekdays, isEmpty);
  });

  test('steps up each week and reaches the targets after the ramp', () {
    expect(full.ramped(2).quranPages, 2);
    expect((full.ramped(2).sleepHour, full.ramped(2).sleepMinute), (0, 30));
    expect(full.ramped(2).gymWeekdays, full.gymWeekdays);
    expect(full.ramped(3).quranPages, 4);
    expect((full.ramped(4).sleepHour, full.ramped(4).sleepMinute), (23, 30));
    expect(full.ramped(4).quranPages, 5);
    expect(full.ramped(5), full);
  });

  test('before the start counts as week 1', () {
    expect(full.ramped(0), full.ramped(1));
  });

  test('a target later than 01:00 is kept as is', () {
    const owl = TodayTargets(sleepHour: 2, sleepMinute: 0);
    expect((owl.ramped(1).sleepHour, owl.ramped(1).sleepMinute), (2, 0));
  });

  test('a one-page target never goes to zero', () {
    expect(const TodayTargets(quranPages: 1).ramped(2).quranPages, 1);
  });
}
