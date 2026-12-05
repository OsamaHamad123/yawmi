import '../../../core/utils/dates.dart';
import '../../notifications/domain/prayer_action.dart';

/// URIs the Android widget sends to the Dart background callback (taps that
/// log without opening the app). The Kotlin side builds them in
/// `DaabWidgetIntents.kt`; keep both in sync.
///
/// `daabwidget://prayer?date=2026-12-05&name=asr`
///
/// A separate scheme from the app's `daab://` deep links on purpose: these
/// never reach the router, and a `daab://` link from outside can't log
/// anything silently.
abstract final class WidgetActions {
  static const scheme = 'daabwidget';
  static const prayerHost = 'prayer';

  static Uri prayer(PrayerMark mark) => Uri(
        scheme: scheme,
        host: prayerHost,
        queryParameters: {'date': Dates.key(mark.date), 'name': mark.prayer.name},
      );

  /// The prayer to mark, or null for anything else / malformed.
  static PrayerMark? parsePrayer(Uri? uri) {
    if (uri == null || uri.scheme != scheme || uri.host != prayerHost) return null;
    final q = uri.queryParameters;
    return PrayerMark.fromJson({'date': q['date'], 'prayer': q['name']});
  }
}
