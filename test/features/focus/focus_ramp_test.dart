import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/features/focus/domain/focus_ramp.dart';

void main() {
  test('session length follows the discipline plan ramp (25 → 50)', () {
    expect(
      {for (var w = 0; w <= 14; w++) w: FocusRamp.minutesForWeek(w)},
      {
        0: 25, // before the program: preview of week 1
        1: 25,
        2: 30,
        3: 30,
        4: 40,
        5: 50,
        6: 50,
        7: 50,
        8: 50,
        9: 50,
        10: 50,
        11: 50,
        12: 50,
        13: 50,
        14: 50,
      },
    );
  });

  test('sessions per day: 1, 1, 2, 2, 2, 3, 3, then 4', () {
    expect(
      [for (var w = 1; w <= 9; w++) FocusRamp.sessionsPerDay(w)],
      [1, 1, 2, 2, 2, 3, 3, 4, 4],
    );
  });

  test('editable length is clamped to 5..120', () {
    expect(FocusRamp.clampMinutes(0), 5);
    expect(FocusRamp.clampMinutes(45), 45);
    expect(FocusRamp.clampMinutes(500), 120);
  });
}
