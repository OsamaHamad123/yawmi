import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/features/today/domain/now_suggestion.dart';
import 'package:yawmi/features/today/domain/prayer_status.dart';
import 'package:yawmi/features/wake_detect/domain/first_open_log.dart';

import '../today/domain/fixed_times.dart';

void main() {
  final fajr = DateTime(2026, 12, 10, 5);

  group('FirstOpenRule', () {
    test('records the first foreground open after Fajr', () {
      final now = DateTime(2026, 12, 10, 6, 41);
      final r = FirstOpenRule.decide(stored: null, now: now, fajr: fajr, foreground: true);
      expect(r, (answer: now, record: true));
    });

    test('keeps today\'s first open, ignores yesterday\'s', () {
      final first = DateTime(2026, 12, 10, 6, 41);
      final later = DateTime(2026, 12, 10, 9);
      expect(FirstOpenRule.decide(stored: first, now: later, fajr: fajr, foreground: true), (
        answer: first,
        record: false,
      ));
      final yesterday = DateTime(2026, 12, 9, 6);
      expect(FirstOpenRule.decide(stored: yesterday, now: later, fajr: fajr, foreground: true), (
        answer: later,
        record: true,
      ));
    });

    test('nothing before Fajr or from a background tick', () {
      expect(
        FirstOpenRule.decide(
          stored: null,
          now: DateTime(2026, 12, 10, 4),
          fajr: fajr,
          foreground: true,
        ).answer,
        isNull,
      );
      expect(
        FirstOpenRule.decide(
          stored: null,
          now: DateTime(2026, 12, 10, 6),
          fajr: fajr,
          foreground: false,
        ),
        (answer: null, record: false),
      );
    });
  });

  group('NowRules wake guess', () {
    NowSuggestion suggest(DateTime now, DateTime? firstOpen) {
      final today = times(now);
      final tomorrowFajr = times(DateTime(now.year, now.month, now.day + 1))[Prayer.fajr];
      return NowRules.suggest(
        NowInputs(
          now: now,
          current: PrayerTiming.current(
            now: now,
            yesterday: times(DateTime(now.year, now.month, now.day - 1)),
            today: today,
            tomorrowFajr: tomorrowFajr,
          ),
          currentLogged: false,
          todayTimes: today,
          tomorrowFajr: tomorrowFajr,
          wakeLogged: false,
          sleepLogged: false,
          gymLogged: false,
          liveStatuses: const {},
          firstOpenAt: firstOpen,
        ),
      );
    }

    test('offers the first open, rounded to 5 minutes', () {
      expect(
        suggest(DateTime(2026, 12, 10, 7), DateTime(2026, 12, 10, 6, 42)),
        NowWake(detectedAt: DateTime(2026, 12, 10, 6, 40)),
      );
      expect(
        suggest(DateTime(2026, 12, 10, 7), DateTime(2026, 12, 10, 6, 43)),
        NowWake(detectedAt: DateTime(2026, 12, 10, 6, 45)),
      );
    });

    test('no guess without a first open, or with one from another day', () {
      expect(suggest(DateTime(2026, 12, 10, 7), null), const NowWake());
      expect(suggest(DateTime(2026, 12, 10, 7), DateTime(2026, 12, 9, 6, 40)), const NowWake());
    });

    test('never rounds to before Fajr or after now', () {
      expect(
        NowRules.detectedWake(
          DateTime(2026, 12, 10, 5, 1),
          fajr: DateTime(2026, 12, 10, 5, 1),
          now: DateTime(2026, 12, 10, 7),
        ),
        DateTime(2026, 12, 10, 5, 5),
      );
      expect(
        NowRules.detectedWake(
          DateTime(2026, 12, 10, 6, 58),
          fajr: fajr,
          now: DateTime(2026, 12, 10, 6, 59),
        ),
        DateTime(2026, 12, 10, 6, 55),
      );
    });
  });
}
