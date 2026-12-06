import '../../../core/utils/dates.dart';
import '../../notifications/domain/day_action.dart';
import '../../notifications/domain/prayer_action.dart';

/// URIs the Android widget sends to the Dart background callback (taps that
/// log without opening the app). The Kotlin side builds them in
/// `DaabWidgetIntents.kt`; keep both in sync.
///
/// * `daabwidget://prayer?date=2026-12-05&name=asr`
/// * `daabwidget://quran?date=2026-12-05` (+1 page)
/// * `daabwidget://gym?date=2026-12-05` (gym done)
///
/// A separate scheme from the app's `daab://` deep links on purpose: these
/// never reach the router, and a `daab://` link from outside can't log
/// anything silently.
abstract final class WidgetActions {
  static const scheme = 'daabwidget';
  static const prayerHost = 'prayer';
  static const quranHost = 'quran';
  static const gymHost = 'gym';

  static Uri prayer(PrayerMark mark) => Uri(
    scheme: scheme,
    host: prayerHost,
    queryParameters: {'date': Dates.key(mark.date), 'name': mark.prayer.name},
  );

  static Uri quran(DateTime date) =>
      Uri(scheme: scheme, host: quranHost, queryParameters: {'date': Dates.key(date)});

  static Uri gym(DateTime date) =>
      Uri(scheme: scheme, host: gymHost, queryParameters: {'date': Dates.key(date)});

  /// The prayer to mark, or null for anything else / malformed.
  static PrayerMark? parsePrayer(Uri? uri) {
    if (uri == null || uri.scheme != scheme || uri.host != prayerHost) return null;
    final q = uri.queryParameters;
    return PrayerMark.fromJson({'date': q['date'], 'prayer': q['name']});
  }

  /// Any widget button as a [DayAction], or null for anything else /
  /// malformed. The date is the widget frame's (logical) date.
  static DayAction? parse(Uri? uri) {
    if (uri == null || uri.scheme != scheme) return null;
    if (uri.host == prayerHost) {
      final mark = parsePrayer(uri);
      return mark == null ? null : PrayerDone(mark);
    }
    final date = DateTime.tryParse(uri.queryParameters['date'] ?? '');
    if (date == null) return null;
    return switch (uri.host) {
      quranHost => QuranPage(Dates.dateOnly(date)),
      gymHost => GymDone(Dates.dateOnly(date)),
      _ => null,
    };
  }
}
