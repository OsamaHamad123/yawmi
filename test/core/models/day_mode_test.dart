import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/models/day_log.dart';
import 'package:yawmi/core/models/day_mode.dart';

void main() {
  test('parse: null / unknown = normal; normal is stored as null', () {
    expect(DayMode.parse(null), DayMode.normal);
    expect(DayMode.parse('holiday'), DayMode.normal);
    expect(DayMode.parse('sick'), DayMode.sick);
    expect(DayMode.normal.stored, isNull);
    expect(DayMode.travel.stored, 'travel');
  });

  test('what each mode changes', () {
    expect([for (final m in DayMode.values) m.scalesTargets], [false, true, false, true, false]);
    expect([for (final m in DayMode.values) m.pausesStreaks], [false, false, false, true, true]);
  });

  test('day_mode is a gated column: JSON key, kept locally before the migration', () {
    final day = DayLog.empty('u', DateTime(2026, 12, 10)).copyWith(dayMode: 'light');
    expect(day.toJson()['day_mode'], 'light');
    expect(DayLog.gatedColumns, contains(DayLog.dayModeColumn));
    expect(day.mode, DayMode.light);

    // The server has no such column yet: the local value survives a pull.
    final server = {'user_id': 'u', 'date': '2026-12-10', 'fajr': true};
    final merged = DayLog.fromServer(server, cached: day.toJson());
    expect(merged.dayMode, 'light');
    expect(merged.fajr, isTrue);

    // Once the column exists, the server wins (unless our write is parked).
    final withColumn = {...server, 'day_mode': 'off'};
    expect(DayLog.fromServer(withColumn, cached: day.toJson()).dayMode, 'off');
    expect(
      DayLog.fromServer(withColumn, cached: day.toJson(), keepLocal: {'day_mode'}).dayMode,
      'light',
    );
  });
}
