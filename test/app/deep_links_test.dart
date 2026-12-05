import 'package:flutter_test/flutter_test.dart';
import 'package:yawmi/core/prayer/prayer_times_service.dart';
import 'package:yawmi/core/router/deep_links.dart';
import 'package:yawmi/core/router/quick_log.dart';
import 'package:yawmi/core/router/routes.dart';

void main() {
  DeepLink? parse(String s) => DeepLinks.parse(Uri.parse(s));

  test('tabs', () {
    expect(parse('daab://today'), const OpenLocation(Routes.today));
    expect(parse('daab://week'), const OpenLocation(Routes.week));
    expect(parse('daab://money'), const OpenLocation(Routes.money));
    expect(parse('daab://progress'), const OpenLocation(Routes.progress));
  });

  test('bare scheme and unknown targets fall back to Today', () {
    expect(parse('daab://'), const OpenLocation(Routes.today));
    expect(parse('daab://nope'), const OpenLocation(Routes.today));
    expect(parse('daab://log'), const OpenLocation(Routes.today));
    expect(parse('daab://log/unknown'), const OpenLocation(Routes.today));
  });

  test('every quick-log kind parses from its slug', () {
    for (final kind in QuickLogKind.values) {
      expect(parse('daab://log/${kind.slug}'), QuickLogLink(QuickLogRequest(kind)));
    }
  });

  test('prayer name from query or path; unknown/next = due now', () {
    expect(
      parse('daab://log/prayer?name=fajr'),
      const QuickLogLink(QuickLogRequest(QuickLogKind.prayer, prayer: Prayer.fajr)),
    );
    expect(
      parse('daab://log/prayer/Maghrib'),
      const QuickLogLink(QuickLogRequest(QuickLogKind.prayer, prayer: Prayer.maghrib)),
    );
    expect(
      parse('daab://log/prayer?name=next'),
      const QuickLogLink(QuickLogRequest(QuickLogKind.prayer)),
    );
    expect(
      parse('daab://log/prayer?name=zzz'),
      const QuickLogLink(QuickLogRequest(QuickLogKind.prayer)),
    );
  });

  test('name is ignored for non-prayer kinds', () {
    expect(
      parse('daab://log/expense?name=asr'),
      const QuickLogLink(QuickLogRequest(QuickLogKind.expense)),
    );
  });

  test('legacy yawmi:// scheme and path form', () {
    expect(parse('yawmi://log/expense'), const QuickLogLink(QuickLogRequest(QuickLogKind.expense)));
    expect(
      parse('/log/prayer?name=isha'),
      const QuickLogLink(QuickLogRequest(QuickLogKind.prayer, prayer: Prayer.isha)),
    );
  });

  test('ordinary in-app locations are not deep links', () {
    expect(parse('/today'), isNull);
    expect(parse('/progress/roadmap'), isNull);
    expect(parse('https://example.com/log/expense'), isNull);
  });
}
